// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {RemboursementVulnerable} from "../contracts/deni-de-service/RemboursementVulnerable.sol";
import {RemboursementCorrige} from "../contracts/deni-de-service/RemboursementCorrige.sol";
import {Refuseur} from "../contracts/deni-de-service/Refuseur.sol";

/// Denial of service tests.
contract DenialOfServiceTest is Test {
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function test_Before_OneRefusalBlocksEveryone() public {
        RemboursementVulnerable pool = new RemboursementVulnerable();
        Refuseur refuser = new Refuseur();
        hoax(alice);
        pool.participate{value: 1 ether}();
        refuser.participateIn{value: 1 ether}(address(pool));
        hoax(bob);
        pool.participate{value: 1 ether}();

        vm.expectRevert(bytes("un participant refuse son remboursement"));
        pool.refundAll();

        assertEq(address(pool).balance, 3 ether);
    }

    function test_After_HonestUsersWithdraw() public {
        RemboursementCorrige pool = new RemboursementCorrige();
        Refuseur refuser = new Refuseur();
        hoax(alice);
        pool.participate{value: 1 ether}();
        refuser.participateIn{value: 1 ether}(address(pool));
        hoax(bob);
        pool.participate{value: 1 ether}();

        vm.prank(alice);
        pool.withdraw();
        vm.prank(bob);
        pool.withdraw();

        assertEq(address(pool).balance, 1 ether);
    }

    function testFuzz_EachUserGetsOwnStake(uint96 amount) public {
        vm.assume(amount > 0);
        RemboursementCorrige pool = new RemboursementCorrige();
        vm.deal(alice, amount);

        vm.startPrank(alice);
        pool.participate{value: amount}();
        pool.withdraw();
        vm.stopPrank();

        assertEq(alice.balance, amount);
    }
}
