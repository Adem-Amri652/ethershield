// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// Fix: commit a secret hash first, reveal in a later block.
contract PuzzleFixed {
    bytes32 public immutable answerHash;
    mapping(address => bytes32) public commitments;
    mapping(address => uint256) public commitBlocks;

    event Committed(address indexed player);
    event Solved(address indexed winner, uint256 prize);

    constructor(bytes32 _answerHash) payable {
        answerHash = _answerHash;
    }

    function commit(bytes32 commitment) external {
        commitments[msg.sender] = commitment;
        commitBlocks[msg.sender] = block.number;
        emit Committed(msg.sender);
    }

    function reveal(string calldata answer, bytes32 salt) external {
        // The commitment includes the sender, so copying it is useless.
        require(commitments[msg.sender] == keccak256(abi.encode(msg.sender, answer, salt)), "no commitment");
        require(block.number > commitBlocks[msg.sender], "too early");
        require(keccak256(bytes(answer)) == answerHash, "wrong answer");
        uint256 prize = address(this).balance;
        require(prize > 0, "already solved");

        delete commitments[msg.sender];
        emit Solved(msg.sender, prize);
        (bool ok, ) = msg.sender.call{value: prize}("");
        require(ok, "transfer failed");
    }
}
