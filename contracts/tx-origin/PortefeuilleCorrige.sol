// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// Correctif : verifie msg.sender, jamais tx.origin.
contract PortefeuilleCorrige {
    address public proprietaire;

    event Transferred(address indexed to, uint256 amount);

    constructor() payable {
        proprietaire = msg.sender;
    }

    receive() external payable {}

    function transferFunds(address payable destinataire, uint256 montant) external {
        require(msg.sender == proprietaire, "pas le proprietaire");

        emit Transferred(destinataire, montant);
        (bool ok, ) = destinataire.call{value: montant}("");
        require(ok, "echec du transfert");
    }
}
