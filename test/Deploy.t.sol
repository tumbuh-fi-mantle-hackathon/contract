// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Test, console} from "forge-std/Test.sol";
import {DeployTumbuh} from "../script/Deploy.s.sol";

contract DeployTest is Test {
    DeployTumbuh public deploy;

    function setUp() public {
        deploy = new DeployTumbuh();
    }

    function testDeployment() public {
        deploy.run();
        console.log("Deployment script executed successfully.");
    }
}