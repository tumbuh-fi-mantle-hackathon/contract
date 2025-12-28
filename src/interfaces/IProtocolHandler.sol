// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

interface IProtocolHandler {
    function handleDeposit(address vault, address token, uint256 amount) external returns (uint256);
    function handleWithdraw(address vault, address token, uint256 amount) external returns (uint256);
    function handleWithdrawAll(address vault, address token) external returns (uint256);
    function handleClaim(address to, address vault, address token) external returns (uint256);
    function handleClaimExtraReward(address urd, address rewardToken, uint256 claimableAmount, bytes32[] calldata proof)
        external
        returns (uint256);
    function previewWithdraw(address vault, uint256 amount) external view returns (uint256);
    function maxWithdraw(address vault) external view returns (uint256);
    function earned(address vault) external view returns (uint256);
}
