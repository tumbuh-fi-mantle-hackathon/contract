# Tumbuh Protocol - Multi-Asset Yield Optimizer

> A decentralized multi-asset yield farming protocol that automatically optimizes returns across multiple DeFi protocols on Mantle Network

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Tests](https://img.shields.io/badge/Tests-33%2F33%20Passing-green.svg)](#testing)
[![Foundry](https://img.shields.io/badge/Built%20with-Foundry-000000.svg)](https://getfoundry.sh/)
[![Solidity](https://img.shields.io/badge/Solidity-^0.8.30-blue.svg)](https://soliditylang.org/)
[![Network](https://img.shields.io/badge/Network-Mantle-purple.svg)](https://www.mantle.xyz/)

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Supported Assets](#supported-assets)
- [Protocol Integrations](#protocol-integrations)
- [Core Features](#core-features)
- [Getting Started](#getting-started)
- [Testing](#testing)
- [Deployment](#deployment)
- [Security](#security)
- [API Reference](#api-reference)
- [License](#license)

## 🎯 Overview

Tumbuh Protocol is a sophisticated yield optimization platform that manages deposits across **4 different assets** (cmETH, mETH, USDT, USDC) and automatically allocates capital to the highest-yielding DeFi protocols. The protocol features:

- **🌐 Multi-Asset Support**: Separate vaults for cmETH, mETH, USDT, and USDC
- **🔄 Multi-Protocol Integration**: Integrates with Beefy, Compound, Dolomite, and InitCapital
- **💎 ERC4626 Compliant**: Standard tokenized vault interface for each asset
- **🛡️ Security First**: UUPS upgradeable contracts with comprehensive access controls
- **💰 Unified Fee Management**: Single FeeCollector handling all asset fees
- **📊 Strategy Flexibility**: Independent strategy selection per asset

### Key Statistics

- **4 Assets**: cmETH, mETH, USDT, USDC
- **4 Protocols**: Beefy, Compound, Dolomite, InitCapital
- **16 Strategies**: 4 strategies per asset
- **1 Fee Collector**: Unified multi-token fee management
- **33 Tests**: Comprehensive test coverage (100% passing)

## 🏗️ Architecture

### System Overview

```
┌────────────────────────────────────────────────────────────────┐
│                    Tumbuh Protocol v3.0                        │
│                   Multi-Asset Yield Optimizer                  │
└────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│                     ASSET LAYER                              │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐      │
│  │  cmETH   │  │   mETH   │  │   USDT   │  │   USDC   │      │
│  │  Vault   │  │  Vault   │  │  Vault   │  │  Vault   │      │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────┬─────┘      │
│       │             │              │             │           │
└───────┼─────────────┼──────────────┼─────────────┼───────────┘
        │             │              │             │
┌───────┼─────────────┼──────────────┼─────────────┼───────────┐
│       │             │              │             │           │
│  ┌────▼─────────────▼──────────────▼─────────────▼────┐      │
│  │          Unified FeeCollector (Multi-Token)        │      │
│  │  • Supports all 4 assets                           │      │
│  │  • 5% performance fee on harvested rewards         │      │
│  │  • 40% treasury, 60% withdrawable                  │      │
│  └────────────────────────────────────────────────────┘      │
│                                                              │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│                   STRATEGY LAYER                             │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  Each Asset Has 4 Strategy Options:                          │
│  ┌────────────────────────────────────────────────────┐      │
│  │  • BeefyStrategy      (Default)                    │      │
│  │  • CompoundStrategy                                │      │
│  │  • DolomiteStrategy                                │      │
│  │  • InitCapitalStrategy                             │      │
│  └────────────────────────────────────────────────────┘      │
│                                                              │
│  Functions:                                                  │
│  • handleDeposit()  - Deposit to protocol                    │
│  • handleWithdraw() - Withdraw specific amount               │
│  • handleClaim()    - Claim accumulated rewards              │
│  • earned()         - View pending rewards                   │
│                                                              │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│                   PROTOCOL LAYER                             │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  DeFi Protocols (ERC4626 Vaults):                            │
│  ┌────────────────────────────────────────────────────┐      │
│  │  • Beefy Finance    (8% APY)                       │      │
│  │  • Compound         (8% APY)                       │      │
│  │  • Dolomite         (8% APY)                       │      │
│  │  • InitCapital      (8% APY)                       │      │
│  └────────────────────────────────────────────────────┘      │
│                                                              │
│  • Simulate yield accrual over time                          │
│  • ERC4626 standard interface                                │
│  • Adjustable APY rates                                      │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

### Contract Architecture

```
Core Contracts (per asset):
├── Core.sol (ERC4626 Vault)
│   ├── UUPS Upgradeable
│   ├── Deposit/Withdraw Management
│   ├── Strategy Allocation
│   ├── Reward Distribution
│   └── Access Control (Ownable, Pausable, ReentrancyGuard)
│
├── VaultFactory.sol
│   └── Creates and manages Core vaults for each asset
│
└── FeeCollector.sol (Unified)
    ├── Multi-token support
    ├── Per-token fee tracking
    ├── Batch operations
    └── Dynamic token registration

Strategy Adapters (per asset × per protocol):
├── BeefyStrategy.sol
├── CompoundStrategy.sol
├── DolomiteStrategy.sol
└── InitCapitalStrategy.sol

Mock Protocols (for testing):
├── MockBeefy.sol
├── MockCompound.sol
├── MockDolomite.sol
└── MockInitCapital.sol
```

## 💎 Supported Assets

| Asset | Type | Decimals | Description |
|-------|------|----------|-------------|
| **cmETH** | Liquid Staking Token | 18 | Mantle Staked ETH |
| **mETH** | Liquid Staking Token | 18 | Mantle ETH |
| **USDT** | Stablecoin | 6 | Tether USD |
| **USDC** | Stablecoin | 6 | USD Coin |

Each asset has:
- ✅ Dedicated Core vault (ERC4626)
- ✅ 4 strategy options
- ✅ Independent strategy management
- ✅ Shared fee collector

## 🔗 Protocol Integrations

### Supported Protocols

| Protocol | Type | Default APY | Features |
|----------|------|-------------|----------|
| **Beefy Finance** | Yield Aggregator | 8% | Auto-compounding, Multi-chain |
| **Compound** | Lending Protocol | 8% | Battle-tested, High TVL |
| **Dolomite** | Advanced DeFi | 8% | Margin trading, Innovative |
| **InitCapital** | Modern Lending | 8% | Efficient capital, Growing |

### Strategy Distribution

```
Total: 16 Strategy Instances
├── cmETH: 4 strategies (Beefy, Compound, Dolomite, InitCapital)
├── mETH:  4 strategies (Beefy, Compound, Dolomite, InitCapital)
├── USDT:  4 strategies (Beefy, Compound, Dolomite, InitCapital)
└── USDC:  4 strategies (Beefy, Compound, Dolomite, InitCapital)
```

## ✨ Core Features

### 1. Multi-Asset Vault System

Each asset has its own independent vault:

```solidity
// Deposit cmETH
cmethVault.deposit(100 ether, msg.sender);

// Deposit USDC
usdcVault.deposit(1000e6, msg.sender);

// Each vault operates independently
```

### 2. Flexible Strategy Management

Switch strategies per asset without affecting others:

```solidity
// Update cmETH to use Compound
cmethVault.update(
    address(compoundStrategy),
    address(compoundProtocol),
    address(cmeth)
);

// mETH can still use Beefy
// No impact on other assets
```

### 3. Unified Fee Collection

Single FeeCollector handles all assets:

```solidity
// Supports multiple tokens
feeCollector.addSupportedToken(address(cmeth));
feeCollector.addSupportedToken(address(meth));
feeCollector.addSupportedToken(address(usdt));
feeCollector.addSupportedToken(address(usdc));

// Collect fees from specific token
feeCollector.collectFees(address(cmeth));

// Or collect all at once
feeCollector.collectAllFees();
```

### 4. Reward Distribution

Automated reward harvesting and distribution:

```solidity
// Harvest rewards for cmETH vault
cmethVault.harvestRewards();

// 5% fee collected
// 95% distributed to share holders
// Users claim their portion
cmethVault.claimReward(msg.sender);
```

### 5. Complete Exit

Full market exit with single transaction:

```solidity
// Exit completely from cmETH vault
uint256 withdrawn = cmethVault.exitMarket(msg.sender, msg.sender);

// Redeems all protocol deposits
// Burns all shares
// Returns all assets
```

## 🚀 Getting Started

### Prerequisites

- [Foundry](https://getfoundry.sh/) - Ethereum development toolchain
- [Git](https://git-scm.com/) - Version control
- [Node.js](https://nodejs.org/) v16+ (optional)

### Installation

```bash
# Clone the repository
git clone https://github.com/tumbuh-fi/contracts.git
cd contracts

# Install dependencies
forge install

# Build contracts
forge build
```

### Environment Setup

```bash
# Copy environment template
cp .env.example .env

# Edit .env with your configuration
PRIVATE_KEY=your_private_key_here
RPC_URL=https://rpc.sepolia.mantle.xyz
ETHERSCAN_API_KEY=your_api_key
```

### Quick Test

```bash
# Run all tests
forge test

# Run with verbosity
forge test -vv

# Run specific test
forge test --match-test testDepositCMETH -vvv

# Generate gas report
forge test --gas-report
```

## 🧪 Testing

### Test Suite Overview

```
test/
├── Core.t.sol           # Main vault functionality (32 tests)
│   ├── Vault Initialization (4 tests)
│   ├── Deposit Operations (4 tests)
│   ├── Exit Market (4 tests)
│   ├── Multiple Users (2 tests)
│   ├── Strategy Updates (2 tests)
│   ├── Strategy Migration (2 tests)
│   ├── Reward Distribution (2 tests)
│   ├── Multi-Asset Operations (2 tests)
│   ├── Full Lifecycle (1 test)
│   ├── Access Control (2 tests)
│   ├── Edge Cases (3 tests)
│   ├── Gas Benchmarks (2 tests)
│   └── Fee Collector (2 tests)
└── Deploy.t.sol         # Deployment verification (1 test)
```

### Test Results

```
✅ All 33 tests passing (100%)

Ran 32 tests for test/Core.t.sol:CoreTest
[PASS] testCannotDepositToZeroAddress()
[PASS] testCannotDepositZero()
[PASS] testCannotWithdrawWithoutDeposit()
[PASS] testDepositCMETH()
[PASS] testDepositMETH()
[PASS] testDepositUSDC()
[PASS] testDepositUSDT()
[PASS] testExitMarketCMETH()
[PASS] testExitMarketMETH()
[PASS] testExitMarketUSDC()
[PASS] testExitMarketUSDT()
[PASS] testFactoryDeployment()
[PASS] testFeeCollectorSetup()
[PASS] testFullLifecycleAllAssets()
[PASS] testGasDepositCMETH()
[PASS] testGasWithdrawCMETH()
[PASS] testMultiAssetConcurrentDeposits()
[PASS] testMultiAssetConcurrentWithdrawals()
[PASS] testMultipleUsersDepositCMETH()
[PASS] testMultipleUsersDepositUSDC()
[PASS] testOnlyOwnerCanSetFeeCollector()
[PASS] testOnlyOwnerCanUpdateStrategy()
[PASS] testRewardDistributionCMETH()
[PASS] testRewardDistributionUSDC()
[PASS] testStrategyMigrationWithDepositsCMETH()
[PASS] testStrategyMigrationWithDepositsUSDC()
[PASS] testUpdateStrategyToCompoundCMETH()
[PASS] testUpdateStrategyToDolomiteUSDC()
[PASS] testVaultInitializationCMETH()
[PASS] testVaultInitializationMETH()
[PASS] testVaultInitializationUSDC()
[PASS] testVaultInitializationUSDT()

Ran 1 test for test/Deploy.t.sol:DeployTest
[PASS] testDeployment()
```

### Running Tests

```bash
# Run all tests
forge test

# Run with different verbosity levels
forge test -v      # Show test names
forge test -vv     # Show test names + logs
forge test -vvv    # Show test names + logs + stack traces
forge test -vvvv   # Show everything + storage changes

# Run specific test file
forge test --match-path test/Core.t.sol

# Run specific test function
forge test --match-test testDepositCMETH

# Run with gas reporting
forge test --gas-report

# Generate coverage
forge coverage
```

## 🚀 Deployment

### Deployment to Mantle Sepolia

```bash
# Load environment variables
source .env

# Deploy all contracts
forge script script/Deploy.s.sol:DeployTumbuh \
  --rpc-url mantle-sepolia-rpc \
  --broadcast \
  --verify
```

### Deployment Sequence

The deployment script automatically deploys:

1. **Mock Tokens** (4)
   - MockCMETH, MockMETH, MockUSDT, MockUSDC

2. **Mock Protocols** (16 = 4 protocols × 4 assets)
   - Beefy, Compound, Dolomite, InitCapital for each asset

3. **Unified FeeCollector** (1)
   - Supports all 4 assets
   - UUPS upgradeable

4. **Core Vaults** (4)
   - One vault per asset
   - UUPS upgradeable
   - ERC4626 compliant

5. **Strategy Adapters** (16 = 4 strategies × 4 assets)
   - BeefyStrategy, CompoundStrategy, DolomiteStrategy, InitCapitalStrategy

6. **Configuration**
   - Set FeeCollector for each vault
   - Initialize vaults with Beefy as default strategy
   - Add all tokens to FeeCollector

### Total Contracts Deployed

```
45 Contracts Total:
├── 4 Mock Tokens
├── 16 Protocol Instances (4 protocols × 4 assets)
├── 1 Unified FeeCollector
├── 4 Core Markets (1 per asset)
└── 16 Strategies (4 strategies × 4 assets)
```

### Post-Deployment Verification

```bash
# Verify contract on block explorer
forge verify-contract <address> <contract> \
  --chain-id 5003 \
  --etherscan-api-key $ETHERSCAN_API_KEY

# Check vault owner
cast call <vault_address> "owner()" --rpc-url $RPC_URL

# Check current strategy
cast call <vault_address> "currentStrategy()(address,address,address)" \
  --rpc-url $RPC_URL

# Check fee collector
cast call <vault_address> "feeCollector()" --rpc-url $RPC_URL
```

## 🔐 Security

### Security Features

```
┌─────────────────────────────────────────────────────────┐
│                  Security Layers                        │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  1. ACCESS CONTROL                                      │
│     ├─ Ownable: Admin functions (owner only)            │
│     ├─ Strategy Access: Only Core can call strategies   │
│     └─ User Auth: Users can only claim their rewards    │
│                                                         │
│  2. REENTRANCY PROTECTION                               │
│     ├─ ReentrancyGuard on all external functions        │
│     └─ Checks-Effects-Interactions pattern              │
│                                                         │
│  3. PAUSABLE OPERATIONS                                 │
│     ├─ Emergency pause by owner                         │
│     └─ Critical functions respect pause state           │
│                                                         │
│  4. INPUT VALIDATION                                    │
│     ├─ Zero address checks                              │
│     ├─ Zero amount checks                               │
│     └─ Sufficient balance checks                        │
│                                                         │
│  5. RATE LIMITING                                       │
│     └─ Harvest cooldown (1 hour minimum)                │
│                                                         │
│  6. UPGRADE SAFETY                                      │
│     ├─ UUPS (Universal Upgradeable Proxy Standard)      │
│     └─ Upgrade authorization via _authorizeUpgrade()    │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

### Security Best Practices

- ✅ **UUPS Upgradeable**: Gas-efficient upgrade pattern
- ✅ **Access Control**: Owner-only admin functions
- ✅ **Reentrancy Protection**: All external calls protected
- ✅ **Pausable**: Emergency pause functionality
- ✅ **Input Validation**: Comprehensive parameter checking
- ✅ **Rate Limiting**: Harvest cooldown prevents spam
- ✅ **Strategy Isolation**: Each asset's strategy is independent

### Audit Status

- ✅ **Internal Security Review**: Completed
- ✅ **Comprehensive Testing**: 33/33 tests passing
- ✅ **Access Control**: Implemented and tested
- 🔄 **External Audit**: Planned for mainnet
- 🔄 **Formal Verification**: Planned for critical functions

## 📚 API Reference

### Core Vault Functions

#### User Functions

```solidity
/**
 * @notice Deposit assets and receive vault shares
 * @param assets Amount of asset tokens to deposit
 * @param receiver Address to receive vault shares
 * @return shares Amount of shares minted
 */
function deposit(uint256 assets, address receiver)
    external
    returns (uint256 shares)

/**
 * @notice Exit the market completely
 * @param receiver Address to receive withdrawn assets
 * @param owner Address of the share owner
 * @return Amount of assets withdrawn
 */
function exitMarket(address receiver, address owner)
    external
    returns (uint256)

/**
 * @notice Claim accumulated rewards
 * @param user Address of the user claiming rewards
 * @return amount Amount of rewards claimed
 */
function claimReward(address user)
    external
    returns (uint256 amount)
```

#### Admin Functions

```solidity
/**
 * @notice Update the active investment strategy
 * @param adapter Address of the new strategy adapter
 * @param vault Address of the protocol vault
 * @param asset Address of the underlying asset
 */
function update(address adapter, address vault, address asset)
    external
    onlyOwner

/**
 * @notice Harvest rewards from the active strategy
 * @return amount Amount of rewards distributed
 */
function harvestRewards()
    external
    onlyOwner
    returns (uint256 amount)

/**
 * @notice Set the fee collector contract address
 * @param _feeCollector Address of the fee collector
 */
function setFeeCollector(address _feeCollector)
    external
    onlyOwner
```

### FeeCollector Functions

```solidity
/**
 * @notice Add support for a new token
 * @param token The token address to support
 */
function addSupportedToken(address token) external onlyOwner

/**
 * @notice Add fees for a specific token
 * @param token The token address
 * @param amount The amount of fees to add
 */
function addFees(address token, uint256 amount) public

/**
 * @notice Collect fees for a specific token
 * @param token The token address
 */
function collectFees(address token) external onlyOwner

/**
 * @notice Collect all fees from all supported tokens
 */
function collectAllFees() external onlyOwner

/**
 * @notice Get supported tokens
 * @return Array of supported token addresses
 */
function getSupportedTokens() external view returns (address[] memory)
```

## 📊 Fee Structure

| Fee Type | Rate | Distribution |
|----------|------|--------------|
| **Performance Fee** | 5% (500 bps) | On harvested rewards |
| **Treasury** | 40% | Of collected fees (locked) |
| **Owner Withdrawable** | 60% | Of collected fees |

## 🗺️ Roadmap

### Phase 1: Testnet (Current)
- ✅ Multi-asset vault system
- ✅ 4 protocol integrations
- ✅ Unified fee collector
- ✅ Comprehensive testing
- ✅ Mantle Sepolia deployment

### Phase 2: Mainnet Preparation
- 🔄 External security audit
- 🔄 Gas optimization
- 🔄 Multi-sig implementation
- 🔄 Frontend integration
- 🔄 Documentation completion

### Phase 3: Mainnet Launch
- 📅 Mantle mainnet deployment
- 📅 Real protocol integrations
- 📅 Liquidity mining program
- 📅 Governance token launch

## 🤝 Contributing

We welcome contributions! Please see our contributing guidelines.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
