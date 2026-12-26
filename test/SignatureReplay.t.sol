// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {SignedVaultVulnerable} from "../contracts/signature-replay/SignedVaultVulnerable.sol";
import {SignedVaultFixed} from "../contracts/signature-replay/SignedVaultFixed.sol";

/// Signature replay tests.
contract SignatureReplayTest is Test {
    address signer;
    uint256 signerKey;
    address user = makeAddr("user");

    function setUp() public {
        (signer, signerKey) = makeAddrAndKey("signer"); // test key only
    }

    function _sign(bytes32 digest) internal view returns (bytes memory) {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, digest);
        return abi.encodePacked(r, s, v);
    }

    function test_Before_SignatureIsReplayed() public {
        SignedVaultVulnerable vault = new SignedVaultVulnerable{value: 5 ether}(signer);
        bytes memory sig =
            _sign(MessageHashUtils.toEthSignedMessageHash(keccak256(abi.encodePacked(user, uint256(1 ether)))));

        vm.startPrank(user);
        for (uint256 i = 0; i < 5; i++) {
            vault.claim(1 ether, sig);
        }
        vm.stopPrank();

        assertEq(user.balance, 5 ether); // one voucher, paid five times
        assertEq(address(vault).balance, 0);
    }

    function test_After_ReplayIsRejected() public {
        SignedVaultFixed vault = new SignedVaultFixed{value: 5 ether}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _sign(vault.hashClaim(user, 1 ether, 0, deadline));

        vm.startPrank(user);
        vault.claim(1 ether, deadline, sig);
        vm.expectRevert(bytes("bad signature"));
        vault.claim(1 ether, deadline, sig);
        vm.stopPrank();

        assertEq(user.balance, 1 ether);
    }

    function test_After_ExpiredSignatureIsRejected() public {
        SignedVaultFixed vault = new SignedVaultFixed{value: 5 ether}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _sign(vault.hashClaim(user, 1 ether, 0, deadline));

        vm.warp(deadline + 1);
        vm.expectRevert(bytes("signature expired"));
        vm.prank(user);
        vault.claim(1 ether, deadline, sig);
    }

    function test_After_OtherContractIsRejected() public {
        SignedVaultFixed first = new SignedVaultFixed{value: 5 ether}(signer);
        SignedVaultFixed second = new SignedVaultFixed{value: 5 ether}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _sign(first.hashClaim(user, 1 ether, 0, deadline));

        vm.expectRevert(bytes("bad signature"));
        vm.prank(user);
        second.claim(1 ether, deadline, sig);
    }

    function testFuzz_ChangedAmountIsRejected(uint256 amount) public {
        vm.assume(amount != 1 ether);
        SignedVaultFixed vault = new SignedVaultFixed{value: 5 ether}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _sign(vault.hashClaim(user, 1 ether, 0, deadline));

        vm.expectRevert(bytes("bad signature"));
        vm.prank(user);
        vault.claim(amount, deadline, sig);
    }
}
