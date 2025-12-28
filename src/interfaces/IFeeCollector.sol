// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

interface IFeeCollector {
    function addSupportedToken(address token) external;
    function addFees(address token, uint256 amount) external;
    function getTreasuryBalance(address token) external view returns (uint256);
    function getWithdrawableBalance(address token) external view returns (uint256);
    function getTotalFeesCollected(address token) external view returns (uint256);
    function isTokenSupported(address token) external view returns (bool);
    function getSupportedTokens() external view returns (address[] memory);
    function collectFees(address token) external;
    function collectAllFees() external;
    function collectTreasury(address token) external;
    function collectAllTreasury() external;
}
