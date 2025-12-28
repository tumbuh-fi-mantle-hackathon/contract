// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC4626} from "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";


contract MockBeefy is ERC4626, Ownable {
    uint16 public apyBps;
    uint256 private _virtualAssets;
    uint256 public lastAccrued;
    uint256 private constant YEAR = 365 days;

    event Accrued(uint256 newVirtualAssets, uint256 timestamp);
    event APYUpdated(uint16 oldBps, uint16 newBps);

    constructor(
        address asset_
    )
        ERC20("Beefy", "BEF")
        ERC4626(IERC20(asset_))
        Ownable(msg.sender)
    {
        apyBps = 1200;
        _virtualAssets = super.totalAssets();
        lastAccrued = block.timestamp;
    }

    /*//////////////////////////////////////////////////////////////
                                ADMIN
    //////////////////////////////////////////////////////////////*/

    function setAPYBps(uint16 newBps) external onlyOwner {
        _accrue();
        emit APYUpdated(apyBps, newBps);
        apyBps = newBps;
    }

    function accrue() external {
        _accrue();
    }

    /*//////////////////////////////////////////////////////////////
                          ERC4626 OVERRIDES
    //////////////////////////////////////////////////////////////*/

    function totalAssets() public view override returns (uint256) {
        if (apyBps == 0) return _virtualAssets;
        uint256 dt = block.timestamp - lastAccrued;
        if (dt == 0) return _virtualAssets;
        // Linear accrual: VA * apyBps/10000 * dt / YEAR
        uint256 growth = (_virtualAssets * apyBps * dt) / (YEAR * 10000);
        return _virtualAssets + growth;
    }

    function _deposit(
        address caller,
        address receiver,
        uint256 assets,
        uint256 shares
    ) internal override {
        _accrue();
        _virtualAssets += assets;
        super._deposit(caller, receiver, assets, shares);
    }

    function _withdraw(
        address caller,
        address receiver,
        address owner_,
        uint256 assets,
        uint256 shares
    ) internal override {
        _accrue();
        require(_virtualAssets >= assets, "Insufficient virtual assets");
        _virtualAssets -= assets;
        super._withdraw(caller, receiver, owner_, assets, shares);
    }

    /*//////////////////////////////////////////////////////////////
                           HELPER & INTERNAL
    //////////////////////////////////////////////////////////////*/

    function _accrue() internal {
        uint256 va = _virtualAssets;
        if (va == 0) {
            lastAccrued = block.timestamp;
            emit Accrued(va, lastAccrued);
            return;
        }
        uint256 dt = block.timestamp - lastAccrued;
        if (dt == 0 || apyBps == 0) {
            lastAccrued = block.timestamp;
            emit Accrued(va, lastAccrued);
            return;
        }
        uint256 growth = (va * apyBps * dt) / (YEAR * 10000);
        _virtualAssets = va + growth;
        
        // Add the accrued interest as actual assets to the contract
        // This simulates earning yield that increases the real asset balance
        if (growth > 0) {
            // Mint new assets to represent the accrued interest
            IERC20 assetToken = IERC20(asset());
            // Check if the asset is a mock token that supports minting
            try this._mintGrowth(address(assetToken), growth) {
                // Minting succeeded
            } catch {
                // If minting fails (e.g., for real tokens), we skip adding real assets
                // This is acceptable for testing as the virtual assets tracking is more important
            }
        }
        
        lastAccrued = block.timestamp;
        emit Accrued(_virtualAssets, lastAccrued);
    }
    
    function _mintGrowth(address assetToken, uint256 growth) external {
        require(msg.sender == address(this), "Only self can call");
        // Try to mint additional assets to this contract to represent yield
        // This will only work with mock tokens that have a mint function
        (bool success, ) = assetToken.call(abi.encodeWithSignature("mint(address,uint256)", address(this), growth));
        require(success, "Minting failed");
    }

    function virtualAssetsView() external view returns (uint256) {
        return totalAssets();
    }

    function virtualAssetsStored() external view returns (uint256) {
        return _virtualAssets;
    }
}
