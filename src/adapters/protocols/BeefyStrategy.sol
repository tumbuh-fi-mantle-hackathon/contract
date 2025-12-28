// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/console.sol";
import {IProtocolHandler} from "../../interfaces/IProtocolHandler.sol";
import {IProtocol} from "../../protocols/interfaces/IProtocol.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract BeefyStrategy is IProtocolHandler {
    address public coreContract;
    uint256 public totalDeposits;
    uint256 public totalRewardsClaimed;

    event Deposit(uint256 amount, uint256 shares);
    event Withdraw(uint256 amount, uint256 shares);
    event ClaimReward(uint256 rewardAmount);

    error InsufficientBalance();
    error NoRewardsAvailable();
    error InvalidAmount();
    error NotAuthorized();

    constructor(address _coreContract) {
        coreContract = _coreContract;
        totalDeposits = 0;
        totalRewardsClaimed = 0;
    }
    
    modifier onlyCoreContract() {
        if (msg.sender != coreContract) revert NotAuthorized();
        _;
    }

    function handleDeposit(address vault, address token, uint256 amount)
        external
        override
        onlyCoreContract
        returns (uint256 amountDeposited)
    {
        if (amount == 0) revert InvalidAmount();
        IERC20(token).transferFrom(msg.sender, address(this), amount);
        IERC20(token).approve(vault, amount);

        uint256 sharesReceived = IProtocol(vault).deposit(amount, msg.sender);
        amountDeposited = IProtocol(vault).convertToAssets(sharesReceived);

        totalDeposits += amountDeposited;
        emit Deposit(amountDeposited, sharesReceived);
    }

    function balanceOf(address vault, address user) external view returns (uint256) {
        return IProtocol(vault).balanceOf(user);
    }

    function handleWithdraw(address vault, address token, uint256 amount)
        external
        override
        onlyCoreContract
        returns (uint256 assetsRedeemed)
    {
        if (amount == 0) revert InvalidAmount();
        if (amount > totalDeposits) revert InsufficientBalance();

        uint256 sharesNeeded = IProtocol(vault).previewWithdraw(amount);

        // Transfer shares from Core contract to strategy, then redeem
        IERC20(vault).transferFrom(msg.sender, address(this), sharesNeeded);
        assetsRedeemed = IProtocol(vault).redeem(sharesNeeded, msg.sender, address(this));

        totalDeposits -= assetsRedeemed;
        emit Withdraw(assetsRedeemed, sharesNeeded);
    }

    function handleWithdrawAll(address vault, address token) external override onlyCoreContract returns (uint256 assetsWithdrawn) {
        uint256 shares = IProtocol(vault).balanceOf(address(this));
        if (shares == 0) revert InsufficientBalance();

        assetsWithdrawn = IProtocol(vault).redeem(shares, coreContract, address(this));
        totalDeposits -= assetsWithdrawn;

        emit Withdraw(assetsWithdrawn, shares);
    }

    function handleClaim(address to, address vault, address token) external override onlyCoreContract returns (uint256 claimedAmount) {
        uint256 earnedAmount = earned(vault);
        if (earnedAmount == 0) revert NoRewardsAvailable();

        uint256 sharesToRedeemForReward = IProtocol(vault).previewWithdraw(earnedAmount);
        IERC20(vault).transferFrom(msg.sender, address(this), sharesToRedeemForReward);
        // To claim the rewards, we redeem the equivalent shares from the vault
        uint256 assetsClaimed = IProtocol(vault).redeem(sharesToRedeemForReward, msg.sender, address(this));

        totalRewardsClaimed += assetsClaimed;
        claimedAmount = assetsClaimed;

        emit ClaimReward(claimedAmount);
    }

    function handleClaimExtraReward(address urd, address rewardToken, uint256 claimableAmount, bytes32[] calldata proof)
        external
        override
        pure
        returns (uint256 claimedAmount)
    {
        revert("Not implemented");
    }

    function previewWithdraw(address vault, uint256 amount) external view override returns (uint256 shares) {
        return IProtocol(vault).previewWithdraw(amount);
    }

    function maxWithdraw(address vault) external view override returns (uint256) {
        return totalDeposits;
    }

    function earned(address vault) public view returns (uint256) {
        uint256 currentTotalAssets = IProtocol(vault).maxWithdraw(coreContract);
        if (currentTotalAssets <= totalDeposits) {
            return 0;
        }
        return currentTotalAssets - totalDeposits;
    }
}
