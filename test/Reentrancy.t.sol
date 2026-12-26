// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CoffreVulnerable} from "../contracts/reentrance/CoffreVulnerable.sol";
import {CoffreCorrige} from "../contracts/reentrance/CoffreCorrige.sol";
import {Attaquant} from "../contracts/reentrance/Attaquant.sol";

/// Reentrancy tests.
contract ReentrancyTest is Test {
    address victim = makeAddr("victim");
    address hacker = makeAddr("hacker");

    function _attack(address vault) internal returns (Attaquant attacker) {
        vm.deal(victim, 10 ether);
        vm.deal(hacker, 1 ether);
        vm.prank(victim);
        CoffreCorrige(vault).deposit{value: 10 ether}();
        vm.prank(hacker);
        attacker = new Attaquant(vault);
    }

    function test_Before_AttackDrainsVault() public {
        CoffreVulnerable vault = new CoffreVulnerable();
        Attaquant attacker = _attack(address(vault));

        vm.prank(hacker);
        attacker.attack{value: 1 ether}();

        assertEq(address(vault).balance, 0);
        assertEq(address(attacker).balance, 11 ether);
    }

    function test_After_AttackReverts() public {
        CoffreCorrige vault = new CoffreCorrige();
        Attaquant attacker = _attack(address(vault));

        vm.expectRevert(bytes("echec du transfert"));
        vm.prank(hacker);
        attacker.attack{value: 1 ether}();

        assertEq(address(vault).balance, 10 ether);
    }

    function testFuzz_DepositThenWithdraw(uint96 amount) public {
        vm.assume(amount > 0);
        CoffreCorrige vault = new CoffreCorrige();
        vm.deal(victim, amount);

        vm.startPrank(victim);
        vault.deposit{value: amount}();
        vault.withdraw();
        vm.stopPrank();

        assertEq(victim.balance, amount);
        assertEq(vault.soldes(victim), 0);
    }
}
