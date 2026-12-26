// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CoffreCorrige} from "../contracts/reentrance/CoffreCorrige.sol";
import {RemboursementCorrige} from "../contracts/deni-de-service/RemboursementCorrige.sol";

/// Calls the contracts in random order with a few users.
contract Handler is Test {
    CoffreCorrige public vault;
    RemboursementCorrige public pool;

    constructor(CoffreCorrige _vault, RemboursementCorrige _pool) {
        vault = _vault;
        pool = _pool;
    }

    function _user(uint256 seed) internal pure returns (address) {
        return address(uint160(0x1000 + (seed % 3)));
    }

    /// Total credited to the users by each contract.
    function credited() external view returns (uint256 inVault, uint256 inPool) {
        for (uint256 i = 0; i < 3; i++) {
            inVault += vault.soldes(_user(i));
            inPool += pool.mises(_user(i));
        }
    }

    function deposit(uint256 seed, uint96 amount) external {
        hoax(_user(seed), amount);
        vault.deposit{value: amount}();
    }

    function withdraw(uint256 seed) external {
        address user = _user(seed);
        if (vault.soldes(user) == 0) return;
        vm.prank(user);
        vault.withdraw();
    }

    function join(uint256 seed, uint96 amount) external {
        if (amount == 0) return;
        hoax(_user(seed), amount);
        pool.participate{value: amount}();
    }

    function leave(uint256 seed) external {
        address user = _user(seed);
        if (pool.mises(user) == 0) return;
        vm.prank(user);
        pool.withdraw();
    }
}

/// Invariant: each contract holds exactly what it owes.
contract InvariantsTest is Test {
    CoffreCorrige vault;
    RemboursementCorrige pool;
    Handler handler;

    function setUp() public {
        vault = new CoffreCorrige();
        pool = new RemboursementCorrige();
        handler = new Handler(vault, pool);
        targetContract(address(handler));
    }

    function invariant_VaultIsSolvent() public view {
        (uint256 inVault,) = handler.credited();
        assertEq(address(vault).balance, inVault);
    }

    function invariant_PoolIsSolvent() public view {
        (, uint256 inPool) = handler.credited();
        assertEq(address(pool).balance, inPool);
    }
}
