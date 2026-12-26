// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";
import {ConfigVulnerable} from "../contracts/controle-acces/ConfigVulnerable.sol";
import {ConfigCorrigee} from "../contracts/controle-acces/ConfigCorrigee.sol";

/// Access control tests.
contract AccessControlTest is Test {
    address hacker = makeAddr("hacker");
    address manager = makeAddr("manager");

    function test_Before_AnyoneTakesControl() public {
        ConfigVulnerable config = new ConfigVulnerable();

        vm.startPrank(hacker);
        config.setPrice(0);
        config.setOwner(hacker);
        vm.stopPrank();

        assertEq(config.prix(), 0);
        assertEq(config.proprietaire(), hacker);
    }

    function test_After_StrangerIsRejected() public {
        ConfigCorrigee config = new ConfigCorrigee();
        bytes32 role = config.PRICE_MANAGER_ROLE();

        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, hacker, role)
        );
        vm.prank(hacker);
        config.setPrice(0);

        assertEq(config.prix(), 100);
    }

    function test_After_StrangerCannotGrantRole() public {
        ConfigCorrigee config = new ConfigCorrigee();
        bytes32 role = config.PRICE_MANAGER_ROLE();
        bytes32 admin = config.DEFAULT_ADMIN_ROLE();

        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, hacker, admin)
        );
        vm.prank(hacker);
        config.grantRole(role, hacker);
    }

    function test_Regression_GrantedManagerCanSetPrice() public {
        ConfigCorrigee config = new ConfigCorrigee();
        config.grantRole(config.PRICE_MANAGER_ROLE(), manager);

        vm.prank(manager);
        config.setPrice(50);

        assertEq(config.prix(), 50);
    }

    function testFuzz_OnlyRoleHoldersSetPrice(address caller, uint256 price) public {
        vm.assume(caller != address(this));
        ConfigCorrigee config = new ConfigCorrigee();

        vm.expectRevert();
        vm.prank(caller);
        config.setPrice(price);
    }
}
