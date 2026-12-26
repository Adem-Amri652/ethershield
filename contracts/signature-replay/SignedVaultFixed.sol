// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

/// Fix: nonce, deadline and EIP-712 domain separation.
contract SignedVaultFixed is EIP712 {
    bytes32 public constant CLAIM_TYPEHASH =
        keccak256("Claim(address user,uint256 amount,uint256 nonce,uint256 deadline)");

    address public immutable signer;
    mapping(address => uint256) public nonces;

    event Claimed(address indexed user, uint256 amount);

    constructor(address _signer) payable EIP712("SignedVault", "1") {
        signer = _signer;
    }

    function hashClaim(address user, uint256 amount, uint256 nonce, uint256 deadline)
        public
        view
        returns (bytes32)
    {
        return _hashTypedDataV4(keccak256(abi.encode(CLAIM_TYPEHASH, user, amount, nonce, deadline)));
    }

    function claim(uint256 amount, uint256 deadline, bytes calldata signature) external {
        require(block.timestamp <= deadline, "signature expired");
        bytes32 digest = hashClaim(msg.sender, amount, nonces[msg.sender]++, deadline);
        require(ECDSA.recover(digest, signature) == signer, "bad signature");

        emit Claimed(msg.sender, amount);
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "transfer failed");
    }
}
