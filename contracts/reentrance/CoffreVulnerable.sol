// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// FAILLE 1 : ETH envoye avant la mise a zero du solde.
contract CoffreVulnerable {
    mapping(address => uint256) public soldes;

    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);

    function deposit() external payable {
        soldes[msg.sender] += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    function withdraw() external {
        uint256 montant = soldes[msg.sender];
        require(montant > 0, "rien a retirer");
        emit Withdrawn(msg.sender, montant);

        (bool ok, ) = msg.sender.call{value: montant}("");
        require(ok, "echec du transfert");

        soldes[msg.sender] = 0;
    }
}
