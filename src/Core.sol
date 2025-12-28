// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import "forge-std/console.sol";

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ERC20Upgradeable} from "@openzeppelin-upgradeable/contracts/token/ERC20/ERC20Upgradeable.sol";
import {OwnableUpgradeable} from "@openzeppelin-upgradeable/contracts/access/OwnableUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin-upgradeable/contracts/utils/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin-upgradeable/contracts/utils/ReentrancyGuardUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin-upgradeable/contracts/proxy/utils/UUPSUpgradeable.sol";

import {IProtocolHandler} from "./interfaces/IProtocolHandler.sol";
import {IFeeCollector} from "./interfaces/IFeeCollector.sol";

contract Core is ERC20Upgradeable, OwnableUpgradeable, PausableUpgradeable, ReentrancyGuardUpgradeable, UUPSUpgradeable {
    using SafeERC20 for IERC20;

    IERC20 public rewardToken;
    IProtocolHandler public protocolHandler;

    address public asset;
    address public factory;
    address public feeCollector;

    uint16 public constant PERFORMANCE_FEE = 500;
    uint256 private constant PRECISION = 1e18;
    uint256 private constant MIN_HARVEST_INTERVAL = 1 hours;

    struct Strategy {
        address adapter;
        address vault;
        address asset;
    }

    struct UserReward {
        uint256 rewardDebt;
        uint256 pendingRewards;
        uint256 lastClaimTime;
    }

    Strategy public currentStrategy;
    Strategy public previousStrategy;

    mapping(address => uint256) public userIdleBalances;
    mapping(address => uint256) public userProtocolDeposits;
    uint256 public totalProtocolDeposits;

    mapping(address => UserReward) public userRewards;

    uint256 public totalRewardsDistributed;
    uint256 public rewardPerShare;
    uint256 public lastHarvestTime;

    event Swap(address indexed tokenIn, address indexed tokenOut, uint256 amountIn, uint256 amountOut);
    event Deposit(uint256 assets, address indexed receiver, address indexed owner);
    event DepositOtherToken(address indexed token, uint256 amount, address indexed user);
    event Withdraw(uint256 assets, address indexed receiver, address indexed owner);
    event ProtocolExecuted(address indexed adapter, address indexed vault, address indexed asset, uint256 amount);
    event UpdateStrategy(address indexed adapter, address indexed vault, address indexed asset);

    event RewardHarvested(address indexed token, uint256 amount, uint256 timestamp);
    event RewardDistributed(address indexed user, address indexed token, uint256 amount);

    error UnsupportedAsset();
    error InvalidAsset();
    error InvalidAmount();
    error InsufficientBalance();
    error ZeroAsset();
    error InvalidNameOrSymbol();
    error NotImplemented();
    error InvalidAddress();
    error NotAuthorized();
    error HarvestTooSoon();
    error NoRewardsAvailable();

    constructor() {
        _disableInitializers();
    }

    function initialize(
        address owner,
        address _asset,
        string memory name,
        string memory symbol,
        address _rewardToken
    ) public initializer {
        if (_asset == address(0)) revert ZeroAsset();
        if (bytes(name).length == 0 || bytes(symbol).length == 0) revert InvalidNameOrSymbol();

        __Ownable_init(owner);
        __Pausable_init();
        __ReentrancyGuard_init();
        __ERC20_init(name, symbol);

        rewardToken = IERC20(_rewardToken);
        asset = _asset;
    }

    function setFeeCollector(address _feeCollector) external onlyOwner {
        if (_feeCollector == address(0)) revert InvalidAddress();

        feeCollector = _feeCollector;
    }

    function update(address adapter, address vault, address _asset) external onlyOwner {
        previousStrategy = currentStrategy;

        if (totalProtocolDeposits > 0) {
            uint256 earnedAmount = IProtocolHandler(currentStrategy.adapter).earned(currentStrategy.vault);
            if (earnedAmount > 0 && block.timestamp >= lastHarvestTime + MIN_HARVEST_INTERVAL) {
                try this.harvestRewards() returns (uint256) {
                } catch {
                }
            }

            uint256 assetBalanceBefore = IERC20(currentStrategy.asset).balanceOf(address(this));
            _redeemProtocol(totalProtocolDeposits);
            uint256 assetBalanceAfter = IERC20(currentStrategy.asset).balanceOf(address(this));

            uint256 actualAssetsRedeemed = assetBalanceAfter - assetBalanceBefore;

            currentStrategy = Strategy({adapter: adapter, vault: vault, asset: _asset});

            if (actualAssetsRedeemed > 0) {
                _depositProtocol(actualAssetsRedeemed);
                emit UpdateStrategy(adapter, vault, _asset);
                return;
            }
        }

        currentStrategy = Strategy({adapter: adapter, vault: vault, asset: _asset});

        emit UpdateStrategy(adapter, vault, _asset);
    }

    function deposit(uint256 assets, address receiver) public whenNotPaused nonReentrant returns (uint256) {
        if (assets == 0) revert InvalidAmount();
        if (receiver == address(0)) revert InvalidAddress();
        if (IERC20(asset).balanceOf(msg.sender) < assets) revert InsufficientBalance();

        IERC20(asset).safeTransferFrom(msg.sender, address(this), assets);

        uint256 amountDeposited = _depositProtocol(assets);

        userProtocolDeposits[receiver] += amountDeposited;
        totalProtocolDeposits += amountDeposited;

        uint256 shares = assets;
        _mint(receiver, shares);

        _updateUserReward(receiver);

        emit Deposit(assets, receiver, msg.sender);
        return shares;
    }

    function exitMarket(address receiver, address owner) public whenNotPaused nonReentrant returns (uint256) {
        if (receiver == address(0) && owner == address(0)) revert InvalidAddress();
        if (balanceOf(owner) == 0) revert InsufficientBalance();

        uint256 assetsWithdrawn = _redeemProtocol(userProtocolDeposits[owner]);
        uint256 totalWithdrawn = userIdleBalances[owner] + assetsWithdrawn;
        uint256 userSharesExit = balanceOf(owner);

        userProtocolDeposits[owner] = 0;
        userIdleBalances[owner] = 0;
        totalProtocolDeposits -= assetsWithdrawn;

        IERC20(asset).transfer(receiver, totalWithdrawn);
        _burn(owner, userSharesExit);

        _updateUserReward(owner);

        emit Withdraw(assetsWithdrawn, receiver, owner);
        return totalWithdrawn;
    }

    function claimReward(address user) external nonReentrant whenNotPaused returns (uint256 amount) {
        if (user != msg.sender) revert NotAuthorized();
        return _claimReward(user);
    }

    function getUserPendingRewards(address user) external view returns (uint256) {
        UserReward memory userReward = userRewards[user];
        uint256 shares = balanceOf(user);

        if (shares == 0 || totalSupply() == 0) return userReward.pendingRewards;
        uint256 totalPending = (shares * rewardPerShare) / PRECISION;

        if (totalPending > userReward.rewardDebt) {
            return userReward.pendingRewards + totalPending - userReward.rewardDebt;
        }

        return userReward.pendingRewards;
    }

    function getVaultHarvestAmount() external view returns (uint256) {
        return IProtocolHandler(currentStrategy.adapter).earned(currentStrategy.vault);
    }

    function harvestRewards() public onlyOwner nonReentrant whenNotPaused returns (uint256 amount) {
        if (block.timestamp < lastHarvestTime + MIN_HARVEST_INTERVAL) revert HarvestTooSoon();

        uint256 balanceBefore = rewardToken.balanceOf(address(this));
        IERC20(currentStrategy.vault).approve(currentStrategy.adapter, type(uint256).max);
        uint256 amountHarvested = IProtocolHandler(currentStrategy.adapter).handleClaim(
            address(this), currentStrategy.vault, address(rewardToken)
        );

        uint256 balanceAfter = rewardToken.balanceOf(address(this));
        amount = balanceAfter - balanceBefore;

        uint256 amountAfterFee = (amount * (10000 - PERFORMANCE_FEE)) / 10000;
        uint256 feeAmount = amount - amountAfterFee;
        if (feeAmount > 0) {
            IERC20(address(rewardToken)).approve(feeCollector, feeAmount);
            IFeeCollector(feeCollector).addFees(address(rewardToken), feeAmount);
        }

        if (amountAfterFee > 0) {
            _distributeReward(amountAfterFee);
            emit RewardHarvested(address(rewardToken), amountAfterFee, block.timestamp);
        } else {
            revert NoRewardsAvailable();
        }

        lastHarvestTime = block.timestamp;

        return amountAfterFee;
    }

    function _updateUserReward(address user) internal {
        UserReward storage userReward = userRewards[user];
        uint256 shares = balanceOf(user);

        if (shares > 0) {
            uint256 totalPending = (shares * rewardPerShare) / PRECISION;
            if (totalPending > userReward.rewardDebt) {
                uint256 pending = totalPending - userReward.rewardDebt;
                userReward.pendingRewards += pending;
            }
        }

        userReward.rewardDebt = (shares * rewardPerShare) / PRECISION;
    }

    function _claimReward(address user) internal returns (uint256 amount) {
        _updateUserReward(user);

        UserReward storage userReward = userRewards[user];
        amount = userReward.pendingRewards;

        if (amount > 0) {
            uint256 balance = rewardToken.balanceOf(address(this));
            if (balance < amount) {
                amount = balance;
            }

            if (amount > 0) {
                userReward.pendingRewards = 0;
                userReward.lastClaimTime = block.timestamp;

                rewardToken.safeTransfer(user, amount);
                emit RewardDistributed(user, address(rewardToken), amount);
            }
        }
    }

    function _distributeReward(uint256 amount) internal {
        totalRewardsDistributed += amount;

        if (totalSupply() > 0) {
            rewardPerShare += (amount * PRECISION) / totalSupply();
        }
    }

    function _depositProtocol(uint256 assets) internal returns (uint256) {
        if (currentStrategy.adapter == address(0) || currentStrategy.asset == address(0)) {
            revert ZeroAsset();
        }

        IERC20(currentStrategy.asset).approve(currentStrategy.adapter, assets);
        uint256 actualAmountDeposited = IProtocolHandler(currentStrategy.adapter).handleDeposit(
            currentStrategy.vault, currentStrategy.asset, assets
        );
        return actualAmountDeposited;
    }

    function _redeemProtocol(uint256 assets) internal returns (uint256 assetsWithdrawn) {
        if (assets == 0) revert InvalidAmount();

        IERC20(currentStrategy.vault).approve(currentStrategy.adapter, type(uint256).max);
        assetsWithdrawn = IProtocolHandler(currentStrategy.adapter).handleWithdraw(
            currentStrategy.vault, currentStrategy.asset, assets
        );
    }

    function _redeemAllProtocol() internal returns (uint256 assetsWithdrawn) {
        if (currentStrategy.adapter == address(0) || currentStrategy.vault == address(0)) {
            revert ZeroAsset();
        }
        if (IERC20(asset).balanceOf(address(this)) == 0) {
            revert InvalidAmount();
        }
        assetsWithdrawn =
            IProtocolHandler(currentStrategy.adapter).handleWithdrawAll(currentStrategy.vault, currentStrategy.asset);
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}
