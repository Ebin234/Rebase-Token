// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IRebaseToken} from "./interfaces/IRebaseToken.sol";

/**
 * @title Vault Contract
 * @author Ebin Yesudas
 * @notice Receiving ETH Deposits: Users will send Ether (ETH) to the Vault.
 * Issuing RebaseTokens : In exchange for deposited ETH, The vault will mint and distribute a 
 * corresponding amount of our custom RebaseToken to the user.
 * Handling Redemptions : User will be able to redeem their RebaseTokens through the vault to reclaim their ETH.
 */
contract Vault{

    error Vault__DepositAmountIsZero();
    error Vault__RedeemFailed();

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    IRebaseToken private immutable i_rebaseToken;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event Deposit(address indexed user,uint256 amount);
    event Redeem(address indexed user,uint256 amount);

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    constructor(IRebaseToken _rebaseToken){
        i_rebaseToken = _rebaseToken;
    }

    /**
     * @notice Allows a user to send ETH and recieve an equivalent amount of rebase token.
     * The amount of ETH sent with the transaction (msg.value) detemines the amount of tokens minted.
     * Assumes a 1:1 peg for ETH to RebaseToken for simplicity in this version.
     */

    function deposit() external payable{
        uint256 amountToMint = msg.value;

        if(amountToMint == 0){
            revert Vault__DepositAmountIsZero();
        }

        i_rebaseToken.mint(msg.sender,amountToMint);

        emit Deposit(msg.sender,amountToMint);
    }

    function redeem(uint256 _amount) external {
        i_rebaseToken.burn(msg.sender,_amount);

        (bool success,) = payable(msg.sender).call{value:_amount}("");

        if(!success){
            revert Vault__RedeemFailed();
        }

        emit Redeem(msg.sender,_amount);
    }

/**
 * @notice Fallback function to accept ETH rewards sent directly to the contract.
 * @notice Any ETH sent to this contract's address without data will be accepted.
 */
    receive() external payable {}

    /*//////////////////////////////////////////////////////////////
                            GETTER FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Gets the address of the rebase token contract associated with this vault.
     * @return The address of the rebase token.
     */
    function getRebaseTokenAddress() public view returns(address){
        return address(i_rebaseToken);
    }
} 