// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {PortefeuilleVulnerable} from "../contracts/tx-origin/PortefeuilleVulnerable.sol";
import {PortefeuilleCorrige} from "../contracts/tx-origin/PortefeuilleCorrige.sol";
import {Piege} from "../contracts/tx-origin/Piege.sol";

/// tx.origin tests.
contract TxOriginTest is Test {
    address owner = makeAddr("owner");
    address hacker = makeAddr("hacker");
    address payable friend = payable(makeAddr("friend"));

    function setUp() public {
        vm.deal(owner, 10 ether);
    }

    function _trap() internal returns (Piege trap) {
        vm.prank(hacker);
        trap = new Piege();
    }

    function test_Before_TrapEmptiesWallet() public {
        vm.prank(owner);
        PortefeuilleVulnerable wallet = new PortefeuilleVulnerable{value: 5 ether}();
        Piege trap = _trap();

        vm.prank(owner, owner); // msg.sender and tx.origin
        trap.claimGift(address(wallet));

        assertEq(address(wallet).balance, 0);
        assertEq(hacker.balance, 5 ether);
    }

    function test_After_TrapIsRejected() public {
        vm.prank(owner);
        PortefeuilleCorrige wallet = new PortefeuilleCorrige{value: 5 ether}();
        Piege trap = _trap();

        vm.expectRevert(bytes("pas le proprietaire"));
        vm.prank(owner, owner);
        trap.claimGift(address(wallet));

        assertEq(address(wallet).balance, 5 ether);
    }

    function testFuzz_OwnerCanStillSend(uint96 amount) public {
        vm.assume(amount <= 5 ether);
        vm.prank(owner);
        PortefeuilleCorrige wallet = new PortefeuilleCorrige{value: 5 ether}();

        vm.prank(owner);
        wallet.transferFunds(friend, amount);

        assertEq(friend.balance, amount);
    }
}
