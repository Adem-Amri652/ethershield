// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// FAILLE 2 : aucune verification de l'appelant.
contract ConfigVulnerable {
    address public proprietaire;
    uint256 public prix = 100;

    event PriceChanged(uint256 newPrice);
    event OwnerChanged(address newOwner);

    constructor() {
        proprietaire = msg.sender;
    }

    function setPrice(uint256 p) external {
        prix = p;
        emit PriceChanged(p);
    }

    function setOwner(address nouveau) external {
        proprietaire = nouveau;
        emit OwnerChanged(nouveau);
    }
}
