// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

/// Correctif : setPrice reserve au role PRICE_MANAGER_ROLE.
contract ConfigCorrigee is AccessControl {
    bytes32 public constant PRICE_MANAGER_ROLE = keccak256("PRICE_MANAGER_ROLE");
    uint256 public prix = 100;

    event PriceChanged(uint256 newPrice);

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(PRICE_MANAGER_ROLE, msg.sender);
    }

    function setPrice(uint256 p) external onlyRole(PRICE_MANAGER_ROLE) {
        prix = p;
        emit PriceChanged(p);
    }
}
