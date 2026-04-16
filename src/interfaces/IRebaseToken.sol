// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IRebaseToken {

    /**
     * @notice mints new tokens to a specified address
     * @param _to : The address to mint tokens to.
     * @param _amount :The amount of the tokens to mint.
     */
    function mint(address _to, uint256 _amount) external;

    /**
     * @notice Burns tokens from a specified address.
     * @param _from : The address to burn tokens from.
     * @param _amount : The amount of the tokens to burn.
     */
    function burn(address _from,uint256 _amount) external;
}
