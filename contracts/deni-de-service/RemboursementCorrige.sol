// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// Correctif : chacun retire sa propre mise (pull).
contract RemboursementCorrige is ReentrancyGuard {
    mapping(address => uint256) public mises;

    event Joined(address indexed user, uint256 amount);
    event Refunded(address indexed user, uint256 amount);

    function participate() external payable {
        require(msg.value > 0, "mise nulle");
        mises[msg.sender] += msg.value;
        emit Joined(msg.sender, msg.value);
    }

    function withdraw() external nonReentrant {
        uint256 montant = mises[msg.sender];
        require(montant > 0, "rien a retirer");
        mises[msg.sender] = 0;
        emit Refunded(msg.sender, montant);
        (bool ok, ) = msg.sender.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
