// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Core} from "./Core.sol";
import {ProxyAdmin} from "@openzeppelin/contracts/proxy/transparent/ProxyAdmin.sol";
import {TransparentUpgradeableProxy} from "@openzeppelin/contracts/proxy/transparent/TransparentUpgradeableProxy.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title VaultFactory
 * @notice Factory contract to deploy and manage Core vaults for different assets
 * @dev Each vault is deployed as a TransparentUpgradeableProxy pointing to a Core implementation
 */
contract VaultFactory is Ownable {
    // Core implementation contract
    Core public coreImplementation;
    
    // ProxyAdmin for managing vault upgrades
    ProxyAdmin public proxyAdmin;
    
    // Mapping of asset => vault address
    mapping(address => address) public vaults;
    
    // Array of all deployed vaults
    address[] public allVaults;
    
    // Events
    event VaultCreated(
        address indexed asset,
        address indexed rewardToken,
        address indexed vault,
        string name,
        string symbol
    );
    
    event CoreImplementationUpdated(address indexed oldImplementation, address indexed newImplementation);
    
    // Errors
    error VaultAlreadyExists();
    error InvalidAddress();
    error InvalidNameOrSymbol();
    
    constructor() Ownable(msg.sender) {
        // Deploy Core implementation
        coreImplementation = new Core();
        
        // Deploy ProxyAdmin
        proxyAdmin = new ProxyAdmin(msg.sender);
    }
    
    /**
     * @notice Create a new vault for a specific asset
     * @param asset The asset token address that users will deposit
     * @param rewardToken The reward token address that will be distributed
     * @param name The name of the vault token (e.g., "Tumbuh USDC")
     * @param symbol The symbol of the vault token (e.g., "tUSDC")
     * @return vault The address of the newly created vault
     */
    function createVault(
        address asset,
        address rewardToken,
        string memory name,
        string memory symbol
    ) external onlyOwner returns (address vault) {
        if (asset == address(0) || rewardToken == address(0)) revert InvalidAddress();
        if (bytes(name).length == 0 || bytes(symbol).length == 0) revert InvalidNameOrSymbol();
        if (vaults[asset] != address(0)) revert VaultAlreadyExists();
        
        // Encode initialization data
        bytes memory initData = abi.encodeWithSelector(
            Core.initialize.selector,
            msg.sender,  // owner
            asset,       // asset
            name,        // name
            symbol,      // symbol
            rewardToken  // rewardToken
        );
        
        // Deploy proxy
        TransparentUpgradeableProxy proxy = new TransparentUpgradeableProxy(
            address(coreImplementation),
            address(proxyAdmin),
            initData
        );
        
        vault = address(proxy);
        vaults[asset] = vault;
        allVaults.push(vault);
        
        emit VaultCreated(asset, rewardToken, vault, name, symbol);
    }
    
    /**
     * @notice Update the Core implementation contract
     * @param newImplementation The address of the new Core implementation
     */
    function updateCoreImplementation(address newImplementation) external onlyOwner {
        if (newImplementation == address(0)) revert InvalidAddress();
        
        address oldImplementation = address(coreImplementation);
        coreImplementation = Core(newImplementation);
        
        emit CoreImplementationUpdated(oldImplementation, newImplementation);
    }
    
    /**
     * @notice Get vault address for a specific asset
     * @param asset The asset token address
     * @return The vault address (address(0) if not exists)
     */
    function getVault(address asset) external view returns (address) {
        return vaults[asset];
    }
    
    /**
     * @notice Get total number of deployed vaults
     * @return The number of vaults
     */
    function getVaultCount() external view returns (uint256) {
        return allVaults.length;
    }
    
    /**
     * @notice Get all deployed vault addresses
     * @return Array of vault addresses
     */
    function getAllVaults() external view returns (address[] memory) {
        return allVaults;
    }
}
