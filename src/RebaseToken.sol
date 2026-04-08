// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title Rebase Token
 * @author Ebin Yesudas
 * @notice This is a cross-chain rebase token that incentivizes users to deposit into a vault and
 * gain interest in rewards.
 * @notice The interest rate in the smart contract can only decrease.
 * @notice Each user will have their own interest rate that is the global interest rate at the
 * time of deposit.
 */
contract RebaseToken is ERC20, Ownable, AccessControl {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error RebaseToken__InterestRateCanOnlyDecrease(uint256 oldInterestRate, uint256 newInterestRate);

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    uint256 private constant PRECISION_FACTOR = 1e18;
    bytes32 private constant MINT_AND_BURN_ROLE = keccak256("MINT_AND_BURN_ROLE");
    uint256 private s_interestRate = 5e10;
    mapping(address => uint256) private s_userInterestRate;
    mapping(address => uint256) private s_userLastUpdatedTimestamp;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event InterestRateSet(uint256 newInterestRate);

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    constructor() ERC20("Rebase Token", "RBT") Ownable(msg.sender) {}

    /**
     * @notice Set the global interest rate for the contract.
     * @param _newInterestRate : The new interest rate to set.
     * @dev The interest rate can only decrease.
     */
    function setInterestRate(uint256 _newInterestRate) external onlyOwner {
        if (_newInterestRate > s_interestRate) {
            revert RebaseToken__InterestRateCanOnlyDecrease(s_interestRate, _newInterestRate);
        }
        s_interestRate = _newInterestRate;
        emit InterestRateSet(_newInterestRate);
    }

    /**
     * @notice Mints tokens to a user, typically upon deposit.
     * @dev Also mints accrued interest and locks in the current global rate for the user.
     * @param _to : The address to mint tokens to
     * @param _amount : The amount of tokens to mint.
     */
    function mint(address _to, uint256 _amount) external onlyRole(MINT_AND_BURN_ROLE) {
        _mintAccruedInterest(_to);
        s_userInterestRate[_to] = s_interestRate;
        _mint(_to, _amount);
    }

    /**
     * @notice Burns the user tokens.
     * Handles burning the entire balance if _amount is type(uint256).max
     * @param _from : The user address.
     * @param _amount : The amount of tokens to burn.
     */
    function burn(address _from, uint256 _amount) external onlyRole(MINT_AND_BURN_ROLE) {
        uint256 currentBalance = balanceOf(_from);

        if (_amount == type(uint256).max) {
            _amount = currentBalance;
        }

        _mintAccruedInterest(_from);
        _burn(_from, _amount);
    }

    /**
     * @notice Grants MINT_AND_BURN_ROLE to accounts.
     * Only owner can call this function.
     * @param _account : Address of the account.
     */
    function grantMintAndBurnRole(address _account) external onlyOwner {
        _grantRole(MINT_AND_BURN_ROLE, _account);
    }

    /**
     * @notice Transfers tokens from sender to recipient.
     * Accrued interest for both sender and recipient is minted before the ransfer.
     * If the recipient is new, they inherit the sender's interest rate.
     * @param _recipient : The address of the recipient.
     * @param _amount : The amount of tokens to transfer.
     * @return A boolean indicating whether the operation is succeeded
     */
    function transfer(address _recipient, uint256 _amount) public override returns (bool) {
        address owner = msg.sender;
        _mintAccruedInterest(owner);
        _mintAccruedInterest(_recipient);

        if (_amount == type(uint256).max) {
            _amount = balanceOf(owner);
        }

        if (balanceOf(_recipient) == 0 && _amount > 0) {
            s_userInterestRate[_recipient] = s_userInterestRate[owner];
        }

        return super.transfer(_recipient, _amount);
    }

    /**
     * @notice Transfer tokens from one address to another, on behalf of the sender.
     * Accrued interest for both sender and recipient is minted before the ransfer.
     * If the recipient is new, they inherit the sender's interest rate.
     * @param _sender : The address to transfer tokens from.
     * @param _recipient : The address to transfer tokens to.
     * @param _amount : The amount of the tokens to transfer.
     * @return A boolean indicating whether the operation is succeeded.
     */
    function transferFrom(address _sender, address _recipient, uint256 _amount) public override returns (bool) {
        _mintAccruedInterest(_sender);
        _mintAccruedInterest(_recipient);

        if (_amount == type(uint256).max) {
            _amount = balanceOf(_sender);
        }

        if (balanceOf(_recipient) == 0 && _amount > 0) {
            s_userInterestRate[_recipient] = s_userInterestRate[_sender];
        }

        return super.transferFrom(_sender, _recipient, _amount);
    }

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Internal function to calculate and mint accrued interest for a user.
     * @dev updates the user's last updated time stamp.
     * @param _user : The address of the user.
     */
    function _mintAccruedInterest(address _user) internal {
        uint256 previousPrincipalBalance = super.balanceOf(_user);
        uint256 currentBalance = balanceOf(_user);
        uint256 balanceIncrease = currentBalance - previousPrincipalBalance;

        s_userLastUpdatedTimestamp[_user] = block.timestamp;

        if (balanceIncrease > 0) {
            _mint(_user, balanceIncrease);
        }
    }

    /*//////////////////////////////////////////////////////////////
                            GETTER FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Gets the principle balance of the user.
     * @param _user : The address of the user.
     * @return The principle balance of the user.
     */
    function principleBalanceOf(address _user) external view returns (uint256) {
        return super.balanceOf(_user);
    }

    /**
     * @notice Gets the current global interest rate for the token.
     * @return The current global interest rate.
     */
    function getInterestRate() external view returns (uint256) {
        return s_interestRate;
    }

    /**
     * @notice Gets the locked-in interest rate for a specific user.
     * @param _user : The address of the user.
     * @return The user's specific interest rate.
     */
    function getUserInterestRate(address _user) external view returns (uint256) {
        return s_userInterestRate[_user];
    }

    /**
     * @notice Returns the current balance of an account, including accrued interest.
     * @param _user : The address of the account.
     * @return The total balance including interest.
     */
    function balanceOf(address _user) public view override returns (uint256) {
        uint256 principalAmount = super.balanceOf(_user);

        uint256 growthFactor = _calculateUserAccumulatedInterestSinceLastUpdate(_user);

        return principalAmount * growthFactor / PRECISION_FACTOR;
    }

    /**
     * @notice Calculates the growth factor due to accumulated interest since the user's last update.
     * @param _user : The address of the user.
     * @return The growth factor scaled by PRECISION_FACTOR (eg : 1.05x growth is 1.05*1e18).
     */
    function _calculateUserAccumulatedInterestSinceLastUpdate(address _user) internal view returns (uint256) {
        uint256 timeElapsed = block.timestamp - s_userLastUpdatedTimestamp[_user];

        if (timeElapsed == 0 || s_userLastUpdatedTimestamp[_user] == 0) {
            return PRECISION_FACTOR;
        }

        uint256 fractionalInterest = s_userInterestRate[_user] * timeElapsed;
        // the growthFactor is (1+fractionalInterest)
        // fractionalInterest is already scaled.
        uint256 linearInterest = PRECISION_FACTOR + fractionalInterest;
        return linearInterest;
    }
}
