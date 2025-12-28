// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";

// Mock Tokens
import {MockCMETH} from "../src/mocks/MockCMETH.sol";
import {MockMETH} from "../src/mocks/MockMETH.sol";
import {MockUSDT} from "../src/mocks/MockUSDT.sol";
import {MockUSDC} from "../src/mocks/MockUSDC.sol";

// Main Contracts
import {FeeCollector} from "../src/FeeCollector.sol";
import {Core} from "../src/Core.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

// Mock Protocols - Updated to new protocol names
import {MockBeefy} from "../src/protocols/Beefy.sol";
import {MockCompound} from "../src/protocols/Compound.sol";
import {MockDolomite} from "../src/protocols/Dolomite.sol";
import {MockInitCapital} from "../src/protocols/INITCapital.sol";

// Strategies - Updated to new strategy names
import {BeefyStrategy} from "../src/adapters/protocols/BeefyStrategy.sol";
import {CompoundStrategy} from "../src/adapters/protocols/CompoundStrategy.sol";
import {DolomiteStrategy} from "../src/adapters/protocols/DolomiteStrategy.sol";
import {InitCapitalStrategy} from "../src/adapters/protocols/InitCapitalStrategy.sol";

/**
 * @title DeployTumbuh
 * @notice Comprehensive deployment script for Tumbuh Protocol with multi-asset support
 * @dev Deploys:
 *      - 4 mock tokens (cmETH, mETH, USDT, USDC)
 *      - 16 protocol instances (4 protocols x 4 assets)
 *      - 4 Core markets (one per asset)
 *      - 1 Unified Fee Collector (supports all assets)
 *      - 16 Strategies (4 strategies x 4 assets)
 */
contract DeployTumbuh is Script {
    // Mock Tokens
    MockCMETH public cmETH;
    MockMETH public mETH;
    MockUSDT public usdt;
    MockUSDC public usdc;

    // Beefy Protocol Instances (one per asset)
    MockBeefy public beefyCMETH;
    MockBeefy public beefyMETH;
    MockBeefy public beefyUSDT;
    MockBeefy public beefyUSDC;

    // Compound Protocol Instances (one per asset)
    MockCompound public compoundCMETH;
    MockCompound public compoundMETH;
    MockCompound public compoundUSDT;
    MockCompound public compoundUSDC;

    // Dolomite Protocol Instances (one per asset)
    MockDolomite public dolomiteCMETH;
    MockDolomite public dolomiteMETH;
    MockDolomite public dolomiteUSDT;
    MockDolomite public dolomiteUSDC;

    // InitCapital Protocol Instances (one per asset)
    MockInitCapital public initCapitalCMETH;
    MockInitCapital public initCapitalMETH;
    MockInitCapital public initCapitalUSDT;
    MockInitCapital public initCapitalUSDC;

    // Core Markets (one per asset)
    Core public coreImplCMETH;
    Core public coreImplMETH;
    Core public coreImplUSDT;
    Core public coreImplUSDC;

    Core public marketCMETH;
    Core public marketMETH;
    Core public marketUSDT;
    Core public marketUSDC;

    ERC1967Proxy public marketProxyCMETH;
    ERC1967Proxy public marketProxyMETH;
    ERC1967Proxy public marketProxyUSDT;
    ERC1967Proxy public marketProxyUSDC;
    
    // Unified Fee Collector (for all assets)
    FeeCollector public feeCollectorImpl;
    FeeCollector public feeCollector;
    ERC1967Proxy public feeCollectorProxy;
    
    // Strategies for cmETH
    BeefyStrategy public beefyStrategyCMETH;
    CompoundStrategy public compoundStrategyCMETH;
    DolomiteStrategy public dolomiteStrategyCMETH;
    InitCapitalStrategy public initCapitalStrategyCMETH;

    // Strategies for mETH
    BeefyStrategy public beefyStrategyMETH;
    CompoundStrategy public compoundStrategyMETH;
    DolomiteStrategy public dolomiteStrategyMETH;
    InitCapitalStrategy public initCapitalStrategyMETH;

    // Strategies for USDT
    BeefyStrategy public beefyStrategyUSDT;
    CompoundStrategy public compoundStrategyUSDT;
    DolomiteStrategy public dolomiteStrategyUSDT;
    InitCapitalStrategy public initCapitalStrategyUSDT;

    // Strategies for USDC
    BeefyStrategy public beefyStrategyUSDC;
    CompoundStrategy public compoundStrategyUSDC;
    DolomiteStrategy public dolomiteStrategyUSDC;
    InitCapitalStrategy public initCapitalStrategyUSDC;

    function run() public {
        vm.createSelectFork(vm.envString("RPC_URL"));
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy Mock Tokens
        console.log("\n=== Deploying Mock Tokens ===");
        
        cmETH = new MockCMETH();
        console.log("Mock cmETH deployed at:", address(cmETH));
        
        mETH = new MockMETH();
        console.log("Mock mETH deployed at:", address(mETH));
        
        usdt = new MockUSDT();
        console.log("Mock USDT deployed at:", address(usdt));
        
        usdc = new MockUSDC();
        console.log("Mock USDC deployed at:", address(usdc));

        // 2. Deploy Protocol Instances for Each Asset
        console.log("\n=== Deploying Beefy Protocol Instances ===");
        beefyCMETH = new MockBeefy(address(cmETH));
        console.log("Beefy-cmETH deployed at:", address(beefyCMETH));
        beefyMETH = new MockBeefy(address(mETH));
        console.log("Beefy-mETH deployed at:", address(beefyMETH));
        beefyUSDT = new MockBeefy(address(usdt));
        console.log("Beefy-USDT deployed at:", address(beefyUSDT));
        beefyUSDC = new MockBeefy(address(usdc));
        console.log("Beefy-USDC deployed at:", address(beefyUSDC));

        console.log("\n=== Deploying Compound Protocol Instances ===");
        compoundCMETH = new MockCompound(address(cmETH));
        console.log("Compound-cmETH deployed at:", address(compoundCMETH));
        compoundMETH = new MockCompound(address(mETH));
        console.log("Compound-mETH deployed at:", address(compoundMETH));
        compoundUSDT = new MockCompound(address(usdt));
        console.log("Compound-USDT deployed at:", address(compoundUSDT));
        compoundUSDC = new MockCompound(address(usdc));
        console.log("Compound-USDC deployed at:", address(compoundUSDC));

        console.log("\n=== Deploying Dolomite Protocol Instances ===");
        dolomiteCMETH = new MockDolomite(address(cmETH));
        console.log("Dolomite-cmETH deployed at:", address(dolomiteCMETH));
        dolomiteMETH = new MockDolomite(address(mETH));
        console.log("Dolomite-mETH deployed at:", address(dolomiteMETH));
        dolomiteUSDT = new MockDolomite(address(usdt));
        console.log("Dolomite-USDT deployed at:", address(dolomiteUSDT));
        dolomiteUSDC = new MockDolomite(address(usdc));
        console.log("Dolomite-USDC deployed at:", address(dolomiteUSDC));

        console.log("\n=== Deploying InitCapital Protocol Instances ===");
        initCapitalCMETH = new MockInitCapital(address(cmETH));
        console.log("InitCapital-cmETH deployed at:", address(initCapitalCMETH));
        initCapitalMETH = new MockInitCapital(address(mETH));
        console.log("InitCapital-mETH deployed at:", address(initCapitalMETH));
        initCapitalUSDT = new MockInitCapital(address(usdt));
        console.log("InitCapital-USDT deployed at:", address(initCapitalUSDT));
        initCapitalUSDC = new MockInitCapital(address(usdc));
        console.log("InitCapital-USDC deployed at:", address(initCapitalUSDC));

        // 3. Deploy Unified Fee Collector
        console.log("\n=== Deploying Unified Fee Collector ===");
        feeCollectorImpl = new FeeCollector();
        feeCollectorProxy = new ERC1967Proxy(
            address(feeCollectorImpl),
            abi.encodeWithSelector(FeeCollector.initialize.selector, deployer)
        );
        feeCollector = FeeCollector(address(feeCollectorProxy));
        console.log("FeeCollector Implementation:", address(feeCollectorImpl));
        console.log("FeeCollector Proxy:", address(feeCollectorProxy));

        // Add all supported tokens to the fee collector
        feeCollector.addSupportedToken(address(cmETH));
        feeCollector.addSupportedToken(address(mETH));
        feeCollector.addSupportedToken(address(usdt));
        feeCollector.addSupportedToken(address(usdc));
        console.log("Added all 4 tokens to FeeCollector");

        // 4. Deploy Core Markets
        // Deploy for cmETH
        console.log("\n=== Deploying Core Market for cmETH ===");
        coreImplCMETH = new Core();
        marketProxyCMETH = new ERC1967Proxy(
            address(coreImplCMETH),
            abi.encodeWithSelector(Core.initialize.selector, deployer, address(cmETH), "Tumbuh cmETH", "tCMETH", address(cmETH))
        );
        marketCMETH = Core(address(marketProxyCMETH));
        console.log("Core-cmETH Implementation:", address(coreImplCMETH));
        console.log("Core-cmETH Proxy:", address(marketProxyCMETH));

        // Deploy for mETH
        console.log("\n=== Deploying Core Market for mETH ===");
        coreImplMETH = new Core();
        marketProxyMETH = new ERC1967Proxy(
            address(coreImplMETH),
            abi.encodeWithSelector(Core.initialize.selector, deployer, address(mETH), "Tumbuh mETH", "tMETH", address(mETH))
        );
        marketMETH = Core(address(marketProxyMETH));
        console.log("Core-mETH Implementation:", address(coreImplMETH));
        console.log("Core-mETH Proxy:", address(marketProxyMETH));

        // Deploy for USDT
        console.log("\n=== Deploying Core Market for USDT ===");
        coreImplUSDT = new Core();
        marketProxyUSDT = new ERC1967Proxy(
            address(coreImplUSDT),
            abi.encodeWithSelector(Core.initialize.selector, deployer, address(usdt), "Tumbuh USDT", "tUSDT", address(usdt))
        );
        marketUSDT = Core(address(marketProxyUSDT));
        console.log("Core-USDT Implementation:", address(coreImplUSDT));
        console.log("Core-USDT Proxy:", address(marketProxyUSDT));

        // Deploy for USDC
        console.log("\n=== Deploying Core Market for USDC ===");
        coreImplUSDC = new Core();
        marketProxyUSDC = new ERC1967Proxy(
            address(coreImplUSDC),
            abi.encodeWithSelector(Core.initialize.selector, deployer, address(usdc), "Tumbuh USDC", "tUSDC", address(usdc))
        );
        marketUSDC = Core(address(marketProxyUSDC));
        console.log("Core-USDC Implementation:", address(coreImplUSDC));
        console.log("Core-USDC Proxy:", address(marketProxyUSDC));

        // 5. Deploy Strategies for Each Asset
        // Strategies for cmETH
        console.log("\n=== Deploying Strategies for cmETH ===");
        beefyStrategyCMETH = new BeefyStrategy(address(marketProxyCMETH));
        compoundStrategyCMETH = new CompoundStrategy(address(marketProxyCMETH));
        dolomiteStrategyCMETH = new DolomiteStrategy(address(marketProxyCMETH));
        initCapitalStrategyCMETH = new InitCapitalStrategy(address(marketProxyCMETH));
        console.log("Beefy Strategy-cmETH:", address(beefyStrategyCMETH));
        console.log("Compound Strategy-cmETH:", address(compoundStrategyCMETH));
        console.log("Dolomite Strategy-cmETH:", address(dolomiteStrategyCMETH));
        console.log("InitCapital Strategy-cmETH:", address(initCapitalStrategyCMETH));

        // Strategies for mETH
        console.log("\n=== Deploying Strategies for mETH ===");
        beefyStrategyMETH = new BeefyStrategy(address(marketProxyMETH));
        compoundStrategyMETH = new CompoundStrategy(address(marketProxyMETH));
        dolomiteStrategyMETH = new DolomiteStrategy(address(marketProxyMETH));
        initCapitalStrategyMETH = new InitCapitalStrategy(address(marketProxyMETH));
        console.log("Beefy Strategy-mETH:", address(beefyStrategyMETH));
        console.log("Compound Strategy-mETH:", address(compoundStrategyMETH));
        console.log("Dolomite Strategy-mETH:", address(dolomiteStrategyMETH));
        console.log("InitCapital Strategy-mETH:", address(initCapitalStrategyMETH));

        // Strategies for USDT
        console.log("\n=== Deploying Strategies for USDT ===");
        beefyStrategyUSDT = new BeefyStrategy(address(marketProxyUSDT));
        compoundStrategyUSDT = new CompoundStrategy(address(marketProxyUSDT));
        dolomiteStrategyUSDT = new DolomiteStrategy(address(marketProxyUSDT));
        initCapitalStrategyUSDT = new InitCapitalStrategy(address(marketProxyUSDT));
        console.log("Beefy Strategy-USDT:", address(beefyStrategyUSDT));
        console.log("Compound Strategy-USDT:", address(compoundStrategyUSDT));
        console.log("Dolomite Strategy-USDT:", address(dolomiteStrategyUSDT));
        console.log("InitCapital Strategy-USDT:", address(initCapitalStrategyUSDT));

        // Strategies for USDC
        console.log("\n=== Deploying Strategies for USDC ===");
        beefyStrategyUSDC = new BeefyStrategy(address(marketProxyUSDC));
        compoundStrategyUSDC = new CompoundStrategy(address(marketProxyUSDC));
        dolomiteStrategyUSDC = new DolomiteStrategy(address(marketProxyUSDC));
        initCapitalStrategyUSDC = new InitCapitalStrategy(address(marketProxyUSDC));
        console.log("Beefy Strategy-USDC:", address(beefyStrategyUSDC));
        console.log("Compound Strategy-USDC:", address(compoundStrategyUSDC));
        console.log("Dolomite Strategy-USDC:", address(dolomiteStrategyUSDC));
        console.log("InitCapital Strategy-USDC:", address(initCapitalStrategyUSDC));

        // 6. Configure Markets
        // Configure cmETH Market - using Beefy as default
        console.log("\n=== Configuring cmETH Market ===");
        marketCMETH.setFeeCollector(address(feeCollectorProxy));
        marketCMETH.update(address(beefyStrategyCMETH), address(beefyCMETH), address(cmETH));
        console.log("cmETH Market configured with Beefy strategy");

        // Configure mETH Market
        console.log("\n=== Configuring mETH Market ===");
        marketMETH.setFeeCollector(address(feeCollectorProxy));
        marketMETH.update(address(beefyStrategyMETH), address(beefyMETH), address(mETH));
        console.log("mETH Market configured with Beefy strategy");

        // Configure USDT Market
        console.log("\n=== Configuring USDT Market ===");
        marketUSDT.setFeeCollector(address(feeCollectorProxy));
        marketUSDT.update(address(beefyStrategyUSDT), address(beefyUSDT), address(usdt));
        console.log("USDT Market configured with Beefy strategy");

        // Configure USDC Market
        console.log("\n=== Configuring USDC Market ===");
        marketUSDC.setFeeCollector(address(feeCollectorProxy));
        marketUSDC.update(address(beefyStrategyUSDC), address(beefyUSDC), address(usdc));
        console.log("USDC Market configured with Beefy strategy");
        
        vm.stopBroadcast();
    }
}