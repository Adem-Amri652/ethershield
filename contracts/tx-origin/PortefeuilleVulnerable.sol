// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// FAILLE 3 : authentification par tx.origin.
contract PortefeuilleVulnerable {
    address public proprietaire;

    event Transferred(address indexed to, uint256 amount);

    constructor() payable {
        proprietaire = msg.sender;
    }

    receive() external payable {}

    function transferFunds(address payable destinataire, uint256 montant) external {
        require(tx.origin == proprietaire, "pas le proprietaire");

        emit Transferred(destinataire, montant);
        (bool ok, ) = destinataire.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
