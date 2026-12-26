// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {PuzzleVulnerable} from "../contracts/front-running/PuzzleVulnerable.sol";
import {PuzzleFixed} from "../contracts/front-running/PuzzleFixed.sol";

/// Front-running tests: the order of the calls is the order in the block.
contract FrontRunningTest is Test {
    address alice = makeAddr("alice");
    address bot = makeAddr("bot");
    bytes32 constant ANSWER_HASH = keccak256("ethereum");

    function test_Before_BotCopiesAnswerAndWins() public {
        PuzzleVulnerable puzzle = new PuzzleVulnerable{value: 5 ether}(ANSWER_HASH);

        // The bot sees Alice's pending transaction and pays to be mined first.
        vm.prank(bot);
        puzzle.solve("ethereum");

        vm.expectRevert(bytes("already solved"));
        vm.prank(alice);
        puzzle.solve("ethereum");

        assertEq(bot.balance, 5 ether);
    }

    function test_After_BotCannotCopyReveal() public {
        PuzzleFixed puzzle = new PuzzleFixed{value: 5 ether}(ANSWER_HASH);
        bytes32 salt = keccak256("alice secret");

        vm.prank(alice);
        puzzle.commit(keccak256(abi.encode(alice, "ethereum", salt)));
        vm.roll(block.number + 1);

        // The bot sees the reveal and tries to run it first.
        vm.expectRevert(bytes("no commitment"));
        vm.prank(bot);
        puzzle.reveal("ethereum", salt);

        vm.prank(alice);
        puzzle.reveal("ethereum", salt);
        assertEq(alice.balance, 5 ether);
    }

    function test_After_SameBlockRevealIsRejected() public {
        PuzzleFixed puzzle = new PuzzleFixed{value: 5 ether}(ANSWER_HASH);

        vm.startPrank(bot);
        puzzle.commit(keccak256(abi.encode(bot, "ethereum", bytes32(0))));
        vm.expectRevert(bytes("too early"));
        puzzle.reveal("ethereum", bytes32(0));
        vm.stopPrank();
    }

    function testFuzz_WrongAnswerNeverWins(string calldata answer) public {
        vm.assume(keccak256(bytes(answer)) != ANSWER_HASH);
        PuzzleFixed puzzle = new PuzzleFixed{value: 5 ether}(ANSWER_HASH);

        vm.prank(bot);
        puzzle.commit(keccak256(abi.encode(bot, answer, bytes32(0))));
        vm.roll(block.number + 1);
        vm.expectRevert(bytes("wrong answer"));
        vm.prank(bot);
        puzzle.reveal(answer, bytes32(0));
    }
}
