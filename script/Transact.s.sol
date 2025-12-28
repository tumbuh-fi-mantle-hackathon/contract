// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// import "forge-std/Script.sol";
// import {Core} from "../src/Core.sol";
// import {MockIDRX} from "../src/mocks/MockIDRX.sol";
// import {MockUSDC} from "../src/mocks/MockUSDC.sol";

// contract Transact is Script {
//     Core public coreContract;
//     MockIDRX public mockIDRXContract;
//     MockUSDC public mockUsdcContract;

//     address core = 0xa0744C67A074C1151FE4B58Cd3f30a86dA3E7AbC;
//     address mockIDRX = 0x7299C8BeE6cee3eeAd41C5D6532Be06D095c0f0F;
//     address mockUsdc = 0x03Ad3E31104Ef2bD114695b24d3817078E11eb1F;
//     address swapExchange = 0xE1d7662540a33F0Dc887c9537B5e20B95d3dE8B1;

//     address mockAave = 0x918f10697be789Eb98A36C21aD308A2bbC9b3eAb;
//     address mockFluid = 0xADeA41ada1A82b29aee13942C4f69407B56450b7;
//     address mockMoonwell = 0x3FB91Eb29b2E462c08e9E68Ab012f6eec745b6EA;
//     address mockMorpho = 0x8e97197D8f7293FC7f39b530CEC2e35eb322f44c;
//     address mockSpark = 0x4972db4Bf6334151843d552a9510ECA7b5e3F29e;

//     function run() external {
//         uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
//         address deployer = vm.addr(deployerPrivateKey);

//         vm.startBroadcast(deployerPrivateKey);
        
//         coreContract = Core(core);
//         mockIDRXContract = MockIDRX(mockIDRX);
//         // mockUsdcContract = MockUSDC(mockUsdc);

//         // mockUsdcContract.setSwapExchange(address(swapExchange));
//         // mockIDRXContract.setSwapExchange(address(swapExchange));

//         // mockUsdcContract.setAuthorizedMinter(address(mockMorpho), true);
//         // mockUsdcContract.setAuthorizedMinter(address(mockAave), true);
//         // mockUsdcContract.setAuthorizedMinter(address(mockFluid), true);
//         // mockUsdcContract.setAuthorizedMinter(address(mockMoonwell), true);
//         // mockUsdcContract.setAuthorizedMinter(address(mockSpark), true);


//         uint256 amount = 100_000e2;
//         mockIDRXContract.claim(deployer, amount);
//         mockIDRXContract.approve(core, amount);
//         coreContract.deposit(mockIDRX, amount, deployer);

//         uint256 amount1 = 10_000e2;
//         mockIDRXContract.claim(deployer, amount1);
//         mockIDRXContract.approve(core, amount1);
//         coreContract.deposit(mockIDRX, amount1, deployer);


//         uint256 amount2 = 7_000e2;
//         mockIDRXContract.claim(deployer, amount2);
//         mockIDRXContract.approve(core, amount2);
//         coreContract.deposit(mockIDRX, amount2, deployer);


//         uint256 amount3 = 2_000e2;
//         mockIDRXContract.claim(deployer, amount3);
//         mockIDRXContract.approve(core, amount3);
//         coreContract.deposit(mockIDRX, amount3, deployer);


//         uint256 amount4 = 45_000e2;
//         mockIDRXContract.claim(deployer, amount4);
//         mockIDRXContract.approve(core, amount4);
//         coreContract.deposit(mockIDRX, amount4, deployer);



//         uint256 amount5 = 12_000e2;
//         mockIDRXContract.claim(deployer, amount5);
//         mockIDRXContract.approve(core, amount5);
//         coreContract.deposit(mockIDRX, amount5, deployer);

//         // Grant SwapExchange permission to mint USDC
        
//         vm.stopBroadcast();


//         console.log("Deposited", amount, "IDRX tokens to Core contract from", deployer);
//     }
// }