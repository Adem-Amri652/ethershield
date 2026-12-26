// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// Correctif : solde mis a zero avant l'envoi + nonReentrant.
contract CoffreCorrige is ReentrancyGuard {
    mapping(address => uint256) public soldes;

    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);

    function deposit() external payable {
        soldes[msg.sender] += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    function withdraw() external nonReentrant {
        uint256 montant = soldes[msg.sender];
        require(montant > 0, "rien a retirer");
        emit Withdrawn(msg.sender, montant);

        soldes[msg.sender] = 0;

        (bool ok, ) = msg.sender.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
