// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Test, console} from "forge-std/Test.sol";

// Mock Token
import {MockCMETH} from "../src/mocks/MockCMETH.sol";
import {MockMETH} from "../src/mocks/MockMETH.sol";
import {MockUSDC} from "../src/mocks/MockUSDC.sol";
import {MockUSDT} from "../src/mocks/MockUSDT.sol";

// Contract
import {FeeCollector} from "../src/FeeCollector.sol";
import {Core} from "../src/Core.sol";
import {VaultFactory} from "../src/VaultFactory.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

// Interfaces
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IProtocolHandler} from "../src/interfaces/IProtocolHandler.sol";

// Protocols
import {MockBeefy} from "../src/protocols/Beefy.sol";
import {MockCompound} from "../src/protocols/Compound.sol";
import {MockDolomite} from "../src/protocols/Dolomite.sol";
import {MockInitCapital} from "../src/protocols/INITCapital.sol";

// Strategy
import {BeefyStrategy} from "../src/adapters/protocols/BeefyStrategy.sol";
import {CompoundStrategy} from "../src/adapters/protocols/CompoundStrategy.sol";
import {DolomiteStrategy} from "../src/adapters/protocols/DolomiteStrategy.sol";
import {InitCapitalStrategy} from "../src/adapters/protocols/InitCapitalStrategy.sol";

/**
 * @title CoreTest
 * @notice Comprehensive test suite for multi-asset Tumbuh Protocol
 * @dev Tests all 4 assets (cmETH, mETH, USDT, USDC) with all 4 protocols
 */
contract CoreTest is Test {
    // ========================================
    // Mock Tokens
    // ========================================
    MockCMETH public cmeth;
    MockMETH public meth;
    MockUSDC public usdc;
    MockUSDT public usdt;
    
    // ========================================
    // Factory
    // ========================================
    VaultFactory public factory;
    
    // ========================================
    // Vaults (Core Markets)
    // ========================================
    Core public cmethVault;
    Core public methVault;
    Core public usdcVault;
    Core public usdtVault;
    
    // ========================================
    // Unified Fee Collector
    // ========================================
    FeeCollector public feeCollector;

    // ========================================
    // Protocols for cmETH
    // ========================================
    MockBeefy public cmethBeefy;
    MockCompound public cmethCompound;
    MockDolomite public cmethDolomite;
    MockInitCapital public cmethInitCapital;
    
    // ========================================
    // Protocols for mETH
    // ========================================
    MockBeefy public methBeefy;
    MockCompound public methCompound;
    MockDolomite public methDolomite;
    MockInitCapital public methInitCapital;
    
    // ========================================
    // Protocols for USDC
    // ========================================
    MockBeefy public usdcBeefy;
    MockCompound public usdcCompound;
    MockDolomite public usdcDolomite;
    MockInitCapital public usdcInitCapital;
    
    // ========================================
    // Protocols for USDT
    // ========================================
    MockBeefy public usdtBeefy;
    MockCompound public usdtCompound;
    MockDolomite public usdtDolomite;
    MockInitCapital public usdtInitCapital;

    // ========================================
    // Strategies for cmETH
    // ========================================
    BeefyStrategy public cmethBeefyStrategy;
    CompoundStrategy public cmethCompoundStrategy;
    DolomiteStrategy public cmethDolomiteStrategy;
    InitCapitalStrategy public cmethInitCapitalStrategy;
    
    // ========================================
    // Strategies for mETH
    // ========================================
    BeefyStrategy public methBeefyStrategy;
    CompoundStrategy public methCompoundStrategy;
    DolomiteStrategy public methDolomiteStrategy;
    InitCapitalStrategy public methInitCapitalStrategy;
    
    // ========================================
    // Strategies for USDC
    // ========================================
    BeefyStrategy public usdcBeefyStrategy;
    CompoundStrategy public usdcCompoundStrategy;
    DolomiteStrategy public usdcDolomiteStrategy;
    InitCapitalStrategy public usdcInitCapitalStrategy;
    
    // ========================================
    // Strategies for USDT
    // ========================================
    BeefyStrategy public usdtBeefyStrategy;
    CompoundStrategy public usdtCompoundStrategy;
    DolomiteStrategy public usdtDolomiteStrategy;
    InitCapitalStrategy public usdtInitCapitalStrategy;

    // ========================================
    // Test Accounts
    // ========================================
    address public constant owner = address(0x123);
    address public constant user1 = address(0x456);
    address public constant user2 = address(0x789);
    address public constant user3 = address(0xABC);

    // ========================================
    // Test Constants
    // ========================================
    uint256 constant INITIAL_MINT = 1_000_000e18;
    uint256 constant DEPOSIT_AMOUNT = 100_000e18;
    uint256 constant SMALL_DEPOSIT = 1_000e18;

    function setUp() public {
        vm.startPrank(owner);

        // ========================================
        // 1. Deploy Mock Tokens
        // ========================================
        cmeth = new MockCMETH();
        meth = new MockMETH();
        usdc = new MockUSDC();
        usdt = new MockUSDT();

        // Mint tokens to owner for distribution
        cmeth.mint(owner, INITIAL_MINT);
        meth.mint(owner, INITIAL_MINT);
        usdc.mint(owner, INITIAL_MINT);
        usdt.mint(owner, INITIAL_MINT);
        
        // ========================================
        // 2. Deploy Protocols for Each Asset
        // ========================================
        
        // cmETH protocols
        cmethBeefy = new MockBeefy(address(cmeth));
        cmethCompound = new MockCompound(address(cmeth));
        cmethDolomite = new MockDolomite(address(cmeth));
        cmethInitCapital = new MockInitCapital(address(cmeth));
        
        // mETH protocols
        methBeefy = new MockBeefy(address(meth));
        methCompound = new MockCompound(address(meth));
        methDolomite = new MockDolomite(address(meth));
        methInitCapital = new MockInitCapital(address(meth));
        
        // USDC protocols
        usdcBeefy = new MockBeefy(address(usdc));
        usdcCompound = new MockCompound(address(usdc));
        usdcDolomite = new MockDolomite(address(usdc));
        usdcInitCapital = new MockInitCapital(address(usdc));
        
        // USDT protocols
        usdtBeefy = new MockBeefy(address(usdt));
        usdtCompound = new MockCompound(address(usdt));
        usdtDolomite = new MockDolomite(address(usdt));
        usdtInitCapital = new MockInitCapital(address(usdt));

        // ========================================
        // 3. Deploy VaultFactory and Create Vaults
        // ========================================
        factory = new VaultFactory();
        
        // Create vaults - each vault uses same token for asset and rewards
        cmethVault = Core(factory.createVault(address(cmeth), address(cmeth), "Tumbuh cmETH", "tcmETH"));
        methVault = Core(factory.createVault(address(meth), address(meth), "Tumbuh mETH", "tmETH"));
        usdcVault = Core(factory.createVault(address(usdc), address(usdc), "Tumbuh USDC", "tUSDC"));
        usdtVault = Core(factory.createVault(address(usdt), address(usdt), "Tumbuh USDT", "tUSDT"));
        
        // ========================================
        // 4. Deploy Unified Fee Collector with Proxy
        // ========================================
        FeeCollector feeCollectorImpl = new FeeCollector();
        ERC1967Proxy feeCollectorProxy = new ERC1967Proxy(
            address(feeCollectorImpl),
            abi.encodeWithSelector(FeeCollector.initialize.selector, owner)
        );
        feeCollector = FeeCollector(address(feeCollectorProxy));
        
        // Add all supported tokens
        feeCollector.addSupportedToken(address(cmeth));
        feeCollector.addSupportedToken(address(meth));
        feeCollector.addSupportedToken(address(usdc));
        feeCollector.addSupportedToken(address(usdt));
        
        // Set fee collector for each vault
        cmethVault.setFeeCollector(address(feeCollector));
        methVault.setFeeCollector(address(feeCollector));
        usdcVault.setFeeCollector(address(feeCollector));
        usdtVault.setFeeCollector(address(feeCollector));
        
        // ========================================
        // 5. Deploy Strategies for Each Asset
        // ========================================
        
        // cmETH strategies
        cmethBeefyStrategy = new BeefyStrategy(address(cmethVault));
        cmethCompoundStrategy = new CompoundStrategy(address(cmethVault));
        cmethDolomiteStrategy = new DolomiteStrategy(address(cmethVault));
        cmethInitCapitalStrategy = new InitCapitalStrategy(address(cmethVault));
        
        // mETH strategies
        methBeefyStrategy = new BeefyStrategy(address(methVault));
        methCompoundStrategy = new CompoundStrategy(address(methVault));
        methDolomiteStrategy = new DolomiteStrategy(address(methVault));
        methInitCapitalStrategy = new InitCapitalStrategy(address(methVault));
        
        // USDC strategies
        usdcBeefyStrategy = new BeefyStrategy(address(usdcVault));
        usdcCompoundStrategy = new CompoundStrategy(address(usdcVault));
        usdcDolomiteStrategy = new DolomiteStrategy(address(usdcVault));
        usdcInitCapitalStrategy = new InitCapitalStrategy(address(usdcVault));
        
        // USDT strategies
        usdtBeefyStrategy = new BeefyStrategy(address(usdtVault));
        usdtCompoundStrategy = new CompoundStrategy(address(usdtVault));
        usdtDolomiteStrategy = new DolomiteStrategy(address(usdtVault));
        usdtInitCapitalStrategy = new InitCapitalStrategy(address(usdtVault));
        
        // ========================================
        // 6. Initialize Vaults with Default Strategies (Beefy)
        // ========================================
        cmethVault.update(address(cmethBeefyStrategy), address(cmethBeefy), address(cmeth));
        methVault.update(address(methBeefyStrategy), address(methBeefy), address(meth));
        usdcVault.update(address(usdcBeefyStrategy), address(usdcBeefy), address(usdc));
        usdtVault.update(address(usdtBeefyStrategy), address(usdtBeefy), address(usdt));

        vm.stopPrank();
    }

    // ========================================
    // Factory Tests
    // ========================================

    function testFactoryDeployment() public view {
        assertEq(factory.getVaultCount(), 4, "Should have 4 vaults");
        assertEq(factory.getVault(address(cmeth)), address(cmethVault), "cmETH vault mismatch");
        assertEq(factory.getVault(address(meth)), address(methVault), "mETH vault mismatch");
        assertEq(factory.getVault(address(usdc)), address(usdcVault), "USDC vault mismatch");
        assertEq(factory.getVault(address(usdt)), address(usdtVault), "USDT vault mismatch");
    }

    // ========================================
    // Vault Initialization Tests
    // ========================================

    function testVaultInitializationCMETH() public view {
        assertEq(cmethVault.owner(), owner, "Owner mismatch");
        assertEq(cmethVault.name(), "Tumbuh cmETH", "Name mismatch");
        assertEq(cmethVault.symbol(), "tcmETH", "Symbol mismatch");
        assertEq(cmethVault.asset(), address(cmeth), "Asset mismatch");
    }

    function testVaultInitializationMETH() public view {
        assertEq(methVault.owner(), owner, "Owner mismatch");
        assertEq(methVault.name(), "Tumbuh mETH", "Name mismatch");
        assertEq(methVault.symbol(), "tmETH", "Symbol mismatch");
        assertEq(methVault.asset(), address(meth), "Asset mismatch");
    }

    function testVaultInitializationUSDC() public view {
        assertEq(usdcVault.owner(), owner, "Owner mismatch");
        assertEq(usdcVault.name(), "Tumbuh USDC", "Name mismatch");
        assertEq(usdcVault.symbol(), "tUSDC", "Symbol mismatch");
        assertEq(usdcVault.asset(), address(usdc), "Asset mismatch");
    }

    function testVaultInitializationUSDT() public view {
        assertEq(usdtVault.owner(), owner, "Owner mismatch");
        assertEq(usdtVault.name(), "Tumbuh USDT", "Name mismatch");
        assertEq(usdtVault.symbol(), "tUSDT", "Symbol mismatch");
        assertEq(usdtVault.asset(), address(usdt), "Asset mismatch");
    }

    // ========================================
    // Single Asset Deposit Tests
    // ========================================

    function testDepositCMETH() public {
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testDeposit(cmeth, cmethVault, cmethBeefyStrategy, cmethBeefy);
    }

    function testDepositMETH() public {
        vm.startPrank(owner);
        meth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testDeposit(meth, methVault, methBeefyStrategy, methBeefy);
    }

    function testDepositUSDC() public {
        vm.startPrank(owner);
        usdc.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testDeposit(usdc, usdcVault, usdcBeefyStrategy, usdcBeefy);
    }

    function testDepositUSDT() public {
        vm.startPrank(owner);
        usdt.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testDeposit(usdt, usdtVault, usdtBeefyStrategy, usdtBeefy);
    }

    function _testDeposit(
        IERC20 token,
        Core vault,
        BeefyStrategy strategy,
        MockBeefy protocol
    ) internal {
        vm.startPrank(user1);
        token.approve(address(vault), DEPOSIT_AMOUNT);
        uint256 shares = vault.deposit(DEPOSIT_AMOUNT, user1);

        assertEq(shares, DEPOSIT_AMOUNT, "Shares mismatch");
        assertEq(vault.balanceOf(user1), DEPOSIT_AMOUNT, "Balance mismatch");
        assertEq(vault.totalSupply(), DEPOSIT_AMOUNT, "Total supply mismatch");
        assertEq(token.balanceOf(user1), 0, "User should have 0 tokens");
        assertGt(strategy.totalDeposits(), 0, "Strategy should have deposits");
        assertGt(strategy.balanceOf(address(protocol), address(vault)), 0, "Protocol should have balance");
        vm.stopPrank();
    }

    // ========================================
    // Multiple Users Deposit Tests
    // ========================================

    function testMultipleUsersDepositCMETH() public {
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        cmeth.mint(user2, DEPOSIT_AMOUNT);
        cmeth.mint(user3, SMALL_DEPOSIT);
        vm.stopPrank();
        _testMultipleUsersDeposit(cmeth, cmethVault);
    }

    function testMultipleUsersDepositUSDC() public {
        vm.startPrank(owner);
        usdc.mint(user1, DEPOSIT_AMOUNT);
        usdc.mint(user2, DEPOSIT_AMOUNT);
        usdc.mint(user3, SMALL_DEPOSIT);
        vm.stopPrank();
        _testMultipleUsersDeposit(usdc, usdcVault);
    }

    function _testMultipleUsersDeposit(IERC20 token, Core vault) internal {
        // User1 deposits
        vm.startPrank(user1);
        token.approve(address(vault), DEPOSIT_AMOUNT);
        vault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // User2 deposits
        vm.startPrank(user2);
        token.approve(address(vault), DEPOSIT_AMOUNT);
        vault.deposit(DEPOSIT_AMOUNT, user2);
        vm.stopPrank();

        // User3 deposits
        vm.startPrank(user3);
        token.approve(address(vault), SMALL_DEPOSIT);
        vault.deposit(SMALL_DEPOSIT, user3);
        vm.stopPrank();

        assertEq(vault.balanceOf(user1), DEPOSIT_AMOUNT, "User1 balance mismatch");
        assertEq(vault.balanceOf(user2), DEPOSIT_AMOUNT, "User2 balance mismatch");
        assertEq(vault.balanceOf(user3), SMALL_DEPOSIT, "User3 balance mismatch");
        assertEq(vault.totalSupply(), DEPOSIT_AMOUNT * 2 + SMALL_DEPOSIT, "Total supply mismatch");
    }

    // ========================================
    // Exit Market Tests
    // ========================================

    function testExitMarketCMETH() public {
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testExitMarket(cmeth, cmethVault, cmethBeefyStrategy);
    }

    function testExitMarketMETH() public {
        vm.startPrank(owner);
        meth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testExitMarket(meth, methVault, methBeefyStrategy);
    }

    function testExitMarketUSDC() public {
        vm.startPrank(owner);
        usdc.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testExitMarket(usdc, usdcVault, usdcBeefyStrategy);
    }

    function testExitMarketUSDT() public {
        vm.startPrank(owner);
        usdt.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testExitMarket(usdt, usdtVault, usdtBeefyStrategy);
    }

    function _testExitMarket(
        IERC20 token,
        Core vault,
        BeefyStrategy strategy
    ) internal {
        vm.startPrank(user1);
        token.approve(address(vault), DEPOSIT_AMOUNT);
        vault.deposit(DEPOSIT_AMOUNT, user1);

        uint256 assetsWithdrawn = vault.exitMarket(user1, user1);

        assertGt(assetsWithdrawn, 0, "Should withdraw assets");
        assertEq(token.balanceOf(user1), assetsWithdrawn, "Balance mismatch");
        assertEq(vault.balanceOf(user1), 0, "Should have 0 shares");
        assertEq(vault.totalSupply(), 0, "Total supply should be 0");
        assertEq(strategy.totalDeposits(), 0, "Strategy deposits should be 0");
        vm.stopPrank();
    }

    // ========================================
    // Strategy Update Tests
    // ========================================

    function testUpdateStrategyToCompoundCMETH() public {
        vm.startPrank(owner);
        cmethVault.update(address(cmethCompoundStrategy), address(cmethCompound), address(cmeth));
        vm.stopPrank();

        (address adapter, address vaultAddr, address asset) = cmethVault.currentStrategy();
        assertEq(adapter, address(cmethCompoundStrategy), "Adapter mismatch");
        assertEq(vaultAddr, address(cmethCompound), "Vault mismatch");
        assertEq(asset, address(cmeth), "Asset mismatch");
    }

    function testUpdateStrategyToDolomiteUSDC() public {
        vm.startPrank(owner);
        usdcVault.update(address(usdcDolomiteStrategy), address(usdcDolomite), address(usdc));
        vm.stopPrank();

        (address adapter, address vaultAddr, address asset) = usdcVault.currentStrategy();
        assertEq(adapter, address(usdcDolomiteStrategy), "Adapter mismatch");
        assertEq(vaultAddr, address(usdcDolomite), "Vault mismatch");
        assertEq(asset, address(usdc), "Asset mismatch");
    }

    // ========================================
    // Strategy Migration Tests
    // ========================================

    function testStrategyMigrationWithDepositsCMETH() public {
        // Deposit to Beefy
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        cmeth.approve(address(cmethVault), DEPOSIT_AMOUNT);
        cmethVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Wait for some time
        vm.warp(block.timestamp + 7 days);

        // Migrate to Compound
        vm.startPrank(owner);
        cmethVault.update(address(cmethCompoundStrategy), address(cmethCompound), address(cmeth));
        vm.stopPrank();

        // Verify migration
        assertEq(cmethVault.balanceOf(user1), DEPOSIT_AMOUNT, "User shares should remain");
        assertGt(cmethCompoundStrategy.balanceOf(address(cmethCompound), address(cmethVault)), 0, "Should have balance in Compound");
    }

    function testStrategyMigrationWithDepositsUSDC() public {
        // Deposit to Beefy
        vm.startPrank(owner);
        usdc.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        usdc.approve(address(usdcVault), DEPOSIT_AMOUNT);
        usdcVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Wait for some time
        vm.warp(block.timestamp + 7 days);

        // Migrate to InitCapital
        vm.startPrank(owner);
        usdcVault.update(address(usdcInitCapitalStrategy), address(usdcInitCapital), address(usdc));
        vm.stopPrank();

        // Verify migration
        assertEq(usdcVault.balanceOf(user1), DEPOSIT_AMOUNT, "User shares should remain");
        assertGt(usdcInitCapitalStrategy.balanceOf(address(usdcInitCapital), address(usdcVault)), 0, "Should have balance in InitCapital");
    }

    // ========================================
    // Multi-Asset Concurrent Operations
    // ========================================

    function testMultiAssetConcurrentDeposits() public {
        // Deposit cmETH
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        cmeth.approve(address(cmethVault), DEPOSIT_AMOUNT);
        uint256 cmethShares = cmethVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Deposit mETH
        vm.startPrank(owner);
        meth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        meth.approve(address(methVault), DEPOSIT_AMOUNT);
        uint256 methShares = methVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Deposit USDC
        vm.startPrank(owner);
        usdc.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        usdc.approve(address(usdcVault), DEPOSIT_AMOUNT);
        uint256 usdcShares = usdcVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Deposit USDT
        vm.startPrank(owner);
        usdt.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        usdt.approve(address(usdtVault), DEPOSIT_AMOUNT);
        uint256 usdtShares = usdtVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Verify all deposits
        assertEq(cmethShares, DEPOSIT_AMOUNT, "cmETH shares mismatch");
        assertEq(methShares, DEPOSIT_AMOUNT, "mETH shares mismatch");
        assertEq(usdcShares, DEPOSIT_AMOUNT, "USDC shares mismatch");
        assertEq(usdtShares, DEPOSIT_AMOUNT, "USDT shares mismatch");

        assertEq(cmethVault.balanceOf(user1), DEPOSIT_AMOUNT, "cmETH balance mismatch");
        assertEq(methVault.balanceOf(user1), DEPOSIT_AMOUNT, "mETH balance mismatch");
        assertEq(usdcVault.balanceOf(user1), DEPOSIT_AMOUNT, "USDC balance mismatch");
        assertEq(usdtVault.balanceOf(user1), DEPOSIT_AMOUNT, "USDT balance mismatch");
    }

    function testMultiAssetConcurrentWithdrawals() public {
        // Setup: Deposit all assets
        testMultiAssetConcurrentDeposits();

        // Withdraw cmETH
        vm.startPrank(user1);
        uint256 cmethWithdrawn = cmethVault.exitMarket(user1, user1);
        assertGt(cmethWithdrawn, 0, "cmETH withdrawal failed");
        assertEq(cmethVault.balanceOf(user1), 0, "cmETH shares should be 0");

        // Withdraw mETH
        uint256 methWithdrawn = methVault.exitMarket(user1, user1);
        assertGt(methWithdrawn, 0, "mETH withdrawal failed");
        assertEq(methVault.balanceOf(user1), 0, "mETH shares should be 0");

        // Withdraw USDC
        uint256 usdcWithdrawn = usdcVault.exitMarket(user1, user1);
        assertGt(usdcWithdrawn, 0, "USDC withdrawal failed");
        assertEq(usdcVault.balanceOf(user1), 0, "USDC shares should be 0");

        // Withdraw USDT
        uint256 usdtWithdrawn = usdtVault.exitMarket(user1, user1);
        assertGt(usdtWithdrawn, 0, "USDT withdrawal failed");
        assertEq(usdtVault.balanceOf(user1), 0, "USDT shares should be 0");
        vm.stopPrank();
    }

    // ========================================
    // Reward Distribution Tests
    // ========================================

    function testRewardDistributionCMETH() public {
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testRewardDistribution(cmeth, cmethVault);
    }

    function testRewardDistributionUSDC() public {
        vm.startPrank(owner);
        usdc.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();
        _testRewardDistribution(usdc, usdcVault);
    }

    function _testRewardDistribution(IERC20 token, Core vault) internal {
        // User deposits
        vm.startPrank(user1);
        token.approve(address(vault), DEPOSIT_AMOUNT);
        vault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Check initial pending rewards (should be 0)
        uint256 pendingRewards = vault.getUserPendingRewards(user1);
        assertEq(pendingRewards, 0, "Initial rewards should be 0");
    }

    // ========================================
    // Fee Collector Tests
    // ========================================

    function testFeeCollectorSetup() public view {
        assertEq(address(cmethVault.feeCollector()), address(feeCollector), "cmETH fee collector mismatch");
        assertEq(address(methVault.feeCollector()), address(feeCollector), "mETH fee collector mismatch");
        assertEq(address(usdcVault.feeCollector()), address(feeCollector), "USDC fee collector mismatch");
        assertEq(address(usdtVault.feeCollector()), address(feeCollector), "USDT fee collector mismatch");
        
        // Verify all tokens are supported
        assertTrue(feeCollector.isTokenSupported(address(cmeth)), "cmETH should be supported");
        assertTrue(feeCollector.isTokenSupported(address(meth)), "mETH should be supported");
        assertTrue(feeCollector.isTokenSupported(address(usdc)), "USDC should be supported");
        assertTrue(feeCollector.isTokenSupported(address(usdt)), "USDT should be supported");
    }

    // ========================================
    // Access Control Tests
    // ========================================

    function testOnlyOwnerCanUpdateStrategy() public {
        vm.startPrank(user1);
        vm.expectRevert();
        cmethVault.update(address(cmethCompoundStrategy), address(cmethCompound), address(cmeth));
        vm.stopPrank();
    }

    function testOnlyOwnerCanSetFeeCollector() public {
        vm.startPrank(user1);
        vm.expectRevert();
        cmethVault.setFeeCollector(address(feeCollector));
        vm.stopPrank();
    }

    // ========================================
    // Edge Case Tests
    // ========================================

    function testCannotDepositZero() public {
        vm.startPrank(user1);
        vm.expectRevert();
        cmethVault.deposit(0, user1);
        vm.stopPrank();
    }

    function testCannotDepositToZeroAddress() public {
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        cmeth.approve(address(cmethVault), DEPOSIT_AMOUNT);
        vm.expectRevert();
        cmethVault.deposit(DEPOSIT_AMOUNT, address(0));
        vm.stopPrank();
    }

    function testCannotWithdrawWithoutDeposit() public {
        vm.startPrank(user1);
        vm.expectRevert();
        cmethVault.exitMarket(user1, user1);
        vm.stopPrank();
    }

    // ========================================
    // Integration Tests
    // ========================================

    function testFullLifecycleAllAssets() public {
        // 1. Deposit all assets
        // Deposit cmETH
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        cmeth.approve(address(cmethVault), DEPOSIT_AMOUNT);
        cmethVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Deposit mETH
        vm.startPrank(owner);
        meth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        meth.approve(address(methVault), DEPOSIT_AMOUNT);
        methVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Deposit USDC
        vm.startPrank(owner);
        usdc.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        usdc.approve(address(usdcVault), DEPOSIT_AMOUNT);
        usdcVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // Deposit USDT
        vm.startPrank(owner);
        usdt.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        usdt.approve(address(usdtVault), DEPOSIT_AMOUNT);
        usdtVault.deposit(DEPOSIT_AMOUNT, user1);
        vm.stopPrank();

        // 2. Wait for some time
        vm.warp(block.timestamp + 30 days);

        // 3. Migrate strategies
        vm.startPrank(owner);
        cmethVault.update(address(cmethCompoundStrategy), address(cmethCompound), address(cmeth));
        methVault.update(address(methDolomiteStrategy), address(methDolomite), address(meth));
        usdcVault.update(address(usdcDolomiteStrategy), address(usdcDolomite), address(usdc));
        usdtVault.update(address(usdtInitCapitalStrategy), address(usdtInitCapital), address(usdt));
        vm.stopPrank();

        // 4. Verify balances maintained
        assertEq(cmethVault.balanceOf(user1), DEPOSIT_AMOUNT, "cmETH balance mismatch after migration");
        assertEq(methVault.balanceOf(user1), DEPOSIT_AMOUNT, "mETH balance mismatch after migration");
        assertEq(usdcVault.balanceOf(user1), DEPOSIT_AMOUNT, "USDC balance mismatch after migration");
        assertEq(usdtVault.balanceOf(user1), DEPOSIT_AMOUNT, "USDT balance mismatch after migration");

        // 5. Withdraw all
        vm.startPrank(user1);
        cmethVault.exitMarket(user1, user1);
        assertEq(cmethVault.balanceOf(user1), 0, "cmETH shares should be 0");

        methVault.exitMarket(user1, user1);
        assertEq(methVault.balanceOf(user1), 0, "mETH shares should be 0");

        usdcVault.exitMarket(user1, user1);
        assertEq(usdcVault.balanceOf(user1), 0, "USDC shares should be 0");

        usdtVault.exitMarket(user1, user1);
        assertEq(usdtVault.balanceOf(user1), 0, "USDT shares should be 0");
        vm.stopPrank();
    }

    // ========================================
    // Gas Optimization Tests
    // ========================================

    function testGasDepositCMETH() public {
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        cmeth.approve(address(cmethVault), DEPOSIT_AMOUNT);
        
        uint256 gasBefore = gasleft();
        cmethVault.deposit(DEPOSIT_AMOUNT, user1);
        uint256 gasUsed = gasBefore - gasleft();
        
        console.log("Gas used for deposit:", gasUsed);
        vm.stopPrank();
    }

    function testGasWithdrawCMETH() public {
        // Setup: deposit first
        vm.startPrank(owner);
        cmeth.mint(user1, DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user1);
        cmeth.approve(address(cmethVault), DEPOSIT_AMOUNT);
        cmethVault.deposit(DEPOSIT_AMOUNT, user1);

        uint256 gasBefore = gasleft();
        cmethVault.exitMarket(user1, user1);
        uint256 gasUsed = gasBefore - gasleft();
        
        console.log("Gas used for withdrawal:", gasUsed);
        vm.stopPrank();
    }
}
