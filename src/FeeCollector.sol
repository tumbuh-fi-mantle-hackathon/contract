// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

// import "forge-std/console.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {OwnableUpgradeable} from "@openzeppelin-upgradeable/contracts/access/OwnableUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin-upgradeable/contracts/utils/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin-upgradeable/contracts/utils/ReentrancyGuardUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin-upgradeable/contracts/proxy/utils/UUPSUpgradeable.sol";

/**
 * @title FeeCollector
 * @notice Multi-token fee collector that can accept fees in multiple reward tokens
 * @dev Supports cmETH, mETH, USDT, USDC and any other ERC20 tokens
 */
contract FeeCollector is OwnableUpgradeable, PausableUpgradeable, ReentrancyGuardUpgradeable, UUPSUpgradeable {
    using SafeERC20 for IERC20;

    // Per-token fee tracking
    struct TokenFees {
        uint256 feeCollected;   // Total fees collected for this token
        uint256 treasury;       // Treasury portion (40%) for this token
        bool isSupported;       // Whether this token is supported
    }

    // Mapping: token address => fee data
    mapping(address => TokenFees) public tokenFees;
    
    // Array of supported tokens for enumeration
    address[] public supportedTokens;
    
    // Treasury percentage (40% = 4000 basis points)
    uint256 public constant TREASURY_BPS = 4000;
    uint256 public constant BPS_DENOMINATOR = 10000;

    // Events
    event TokenAdded(address indexed token);
    event TokenRemoved(address indexed token);
    event FeesAdded(address indexed token, uint256 amount, uint256 treasuryAmount);
    event FeesCollected(address indexed token, uint256 amount, address indexed collector);
    event TreasuryCollected(address indexed token, uint256 amount, address indexed collector);

    // Errors
    error TokenNotSupported(address token);
    error TokenAlreadySupported(address token);
    error InvalidAmount();
    error NoFeesToCollect();
    error ZeroAddress();

    constructor() {
        _disableInitializers();
    }

    /**
     * @notice Initialize the fee collector
     * @param owner The owner address
     */
    function initialize(address owner) public initializer {
        if (owner == address(0)) revert ZeroAddress();
        
        __Ownable_init(owner);
        __Pausable_init();
        __ReentrancyGuard_init();
    }

    /**
     * @notice Add a new supported token
     * @param token The token address to support
     */
    function addSupportedToken(address token) external onlyOwner {
        if (token == address(0)) revert ZeroAddress();
        if (tokenFees[token].isSupported) revert TokenAlreadySupported(token);

        tokenFees[token].isSupported = true;
        supportedTokens.push(token);

        emit TokenAdded(token);
    }

    /**
     * @notice Remove a supported token (can only remove if no fees pending)
     * @param token The token address to remove
     */
    function removeSupportedToken(address token) external onlyOwner {
        if (!tokenFees[token].isSupported) revert TokenNotSupported(token);
        
        TokenFees storage fees = tokenFees[token];
        if (fees.feeCollected > 0) revert NoFeesToCollect(); // Can't remove if fees pending

        fees.isSupported = false;

        // Remove from array
        for (uint256 i = 0; i < supportedTokens.length; i++) {
            if (supportedTokens[i] == token) {
                supportedTokens[i] = supportedTokens[supportedTokens.length - 1];
                supportedTokens.pop();
                break;
            }
        }

        emit TokenRemoved(token);
    }

    /**
     * @notice Add fees for a specific token
     * @param token The token address
     * @param amount The amount of fees to add
     */
    function addFees(address token, uint256 amount) public nonReentrant {
        if (!tokenFees[token].isSupported) revert TokenNotSupported(token);
        if (amount == 0) revert InvalidAmount();

        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);

        TokenFees storage fees = tokenFees[token];
        uint256 treasuryAmount = (amount * TREASURY_BPS) / BPS_DENOMINATOR;
        
        fees.treasury += treasuryAmount;
        fees.feeCollected += amount;

        emit FeesAdded(token, amount, treasuryAmount);
    }

    /**
     * @notice Get treasury balance for a specific token
     * @param token The token address
     * @return The treasury balance
     */
    function getTreasuryBalance(address token) external view returns (uint256) {
        return tokenFees[token].treasury;
    }

    /**
     * @notice Get withdrawable balance for a specific token (excluding treasury)
     * @param token The token address
     * @return The withdrawable balance
     */
    function getWithdrawableBalance(address token) external view returns (uint256) {
        TokenFees storage fees = tokenFees[token];
        return fees.feeCollected - fees.treasury;
    }

    /**
     * @notice Get total fees collected for a specific token
     * @param token The token address
     * @return The total fees collected
     */
    function getTotalFeesCollected(address token) external view returns (uint256) {
        return tokenFees[token].feeCollected;
    }

    /**
     * @notice Check if a token is supported
     * @param token The token address
     * @return Whether the token is supported
     */
    function isTokenSupported(address token) external view returns (bool) {
        return tokenFees[token].isSupported;
    }

    /**
     * @notice Get all supported tokens
     * @return Array of supported token addresses
     */
    function getSupportedTokens() external view returns (address[] memory) {
        return supportedTokens;
    }

    /**
     * @notice Get the count of supported tokens
     * @return The number of supported tokens
     */
    function getSupportedTokenCount() external view returns (uint256) {
        return supportedTokens.length;
    }

    /**
     * @notice Collect withdrawable fees for a specific token (owner only)
     * @param token The token address
     */
    function collectFees(address token) external onlyOwner nonReentrant whenNotPaused {
        if (!tokenFees[token].isSupported) revert TokenNotSupported(token);

        TokenFees storage fees = tokenFees[token];
        uint256 withdrawableFees = fees.feeCollected - fees.treasury;
        
        if (withdrawableFees == 0) revert NoFeesToCollect();

        // Update state before transfer
        fees.feeCollected = fees.treasury;

        IERC20(token).safeTransfer(msg.sender, withdrawableFees);

        emit FeesCollected(token, withdrawableFees, msg.sender);
    }

    /**
     * @notice Collect all withdrawable fees for all supported tokens (owner only)
     */
    function collectAllFees() external onlyOwner nonReentrant whenNotPaused {
        uint256 tokensCollected = 0;

        for (uint256 i = 0; i < supportedTokens.length; i++) {
            address token = supportedTokens[i];
            TokenFees storage fees = tokenFees[token];
            
            uint256 withdrawableFees = fees.feeCollected - fees.treasury;
            
            if (withdrawableFees > 0) {
                // Update state before transfer
                fees.feeCollected = fees.treasury;
                
                IERC20(token).safeTransfer(msg.sender, withdrawableFees);
                
                emit FeesCollected(token, withdrawableFees, msg.sender);
                tokensCollected++;
            }
        }

        if (tokensCollected == 0) revert NoFeesToCollect();
    }

    /**
     * @notice Collect treasury portion for a specific token (owner only)
     * @param token The token address
     */
    function collectTreasury(address token) external onlyOwner nonReentrant whenNotPaused {
        if (!tokenFees[token].isSupported) revert TokenNotSupported(token);

        TokenFees storage fees = tokenFees[token];
        uint256 treasuryAmount = fees.treasury;
        
        if (treasuryAmount == 0) revert NoFeesToCollect();

        // Update state before transfer
        fees.treasury = 0;
        fees.feeCollected -= treasuryAmount;

        IERC20(token).safeTransfer(msg.sender, treasuryAmount);

        emit TreasuryCollected(token, treasuryAmount, msg.sender);
    }

    /**
     * @notice Collect all treasury portions for all supported tokens (owner only)
     */
    function collectAllTreasury() external onlyOwner nonReentrant whenNotPaused {
        uint256 tokensCollected = 0;

        for (uint256 i = 0; i < supportedTokens.length; i++) {
            address token = supportedTokens[i];
            TokenFees storage fees = tokenFees[token];
            
            uint256 treasuryAmount = fees.treasury;
            
            if (treasuryAmount > 0) {
                // Update state before transfer
                fees.treasury = 0;
                fees.feeCollected -= treasuryAmount;
                
                IERC20(token).safeTransfer(msg.sender, treasuryAmount);
                
                emit TreasuryCollected(token, treasuryAmount, msg.sender);
                tokensCollected++;
            }
        }

        if (tokensCollected == 0) revert NoFeesToCollect();
    }

    /**
     * @notice Emergency withdraw function for any ERC20 token (owner only)
     * @param token The token address
     * @param amount The amount to withdraw
     */
    function emergencyWithdraw(address token, uint256 amount) external onlyOwner nonReentrant {
        if (token == address(0)) revert ZeroAddress();
        if (amount == 0) revert InvalidAmount();

        IERC20(token).safeTransfer(msg.sender, amount);
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}
