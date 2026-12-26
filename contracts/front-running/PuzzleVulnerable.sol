// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// FLAW 6: the answer is visible before it is mined, so it can be copied.
contract PuzzleVulnerable {
    bytes32 public immutable answerHash;

    event Solved(address indexed winner, uint256 prize);

    constructor(bytes32 _answerHash) payable {
        answerHash = _answerHash;
    }

    function solve(string calldata answer) external {
        require(keccak256(bytes(answer)) == answerHash, "wrong answer");
        uint256 prize = address(this).balance;
        require(prize > 0, "already solved");

        emit Solved(msg.sender, prize);
        (bool ok, ) = msg.sender.call{value: prize}("");
        require(ok, "transfer failed");
    }
}
