// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

/// FLAW 5: the same signature can be used again and again.
contract SignedVaultVulnerable {
    address public immutable signer;

    event Claimed(address indexed user, uint256 amount);

    constructor(address _signer) payable {
        signer = _signer;
    }

    function claim(uint256 amount, bytes calldata signature) external {
        bytes32 hash = keccak256(abi.encodePacked(msg.sender, amount));
        bytes32 digest = MessageHashUtils.toEthSignedMessageHash(hash);
        require(ECDSA.recover(digest, signature) == signer, "bad signature");

        emit Claimed(msg.sender, amount);
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "transfer failed");
    }
}
