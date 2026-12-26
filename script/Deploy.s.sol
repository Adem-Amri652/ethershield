// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import "../contracts/reentrance/CoffreVulnerable.sol";
import "../contracts/reentrance/CoffreCorrige.sol";
import "../contracts/controle-acces/ConfigVulnerable.sol";
import "../contracts/controle-acces/ConfigCorrigee.sol";
import "../contracts/tx-origin/PortefeuilleVulnerable.sol";
import "../contracts/tx-origin/PortefeuilleCorrige.sol";
import "../contracts/deni-de-service/RemboursementVulnerable.sol";
import "../contracts/deni-de-service/RemboursementCorrige.sol";
import "../contracts/signature-replay/SignedVaultVulnerable.sol";
import "../contracts/signature-replay/SignedVaultFixed.sol";
import "../contracts/front-running/PuzzleVulnerable.sol";
import "../contracts/front-running/PuzzleFixed.sol";

/// Deploys every contract on a local Anvil node.
contract Deploy is Script {
    function run() external {
        require(block.chainid == 31337, "local network only");
        vm.startBroadcast();
        console.log("CoffreVulnerable       ", address(new CoffreVulnerable()));
        console.log("CoffreCorrige          ", address(new CoffreCorrige()));
        console.log("ConfigVulnerable       ", address(new ConfigVulnerable()));
        console.log("ConfigCorrigee         ", address(new ConfigCorrigee()));
        console.log("PortefeuilleVulnerable ", address(new PortefeuilleVulnerable()));
        console.log("PortefeuilleCorrige    ", address(new PortefeuilleCorrige()));
        console.log("RemboursementVulnerable", address(new RemboursementVulnerable()));
        console.log("RemboursementCorrige   ", address(new RemboursementCorrige()));
        console.log("SignedVaultVulnerable  ", address(new SignedVaultVulnerable(msg.sender)));
        console.log("SignedVaultFixed       ", address(new SignedVaultFixed(msg.sender)));
        console.log("PuzzleVulnerable       ", address(new PuzzleVulnerable(keccak256("ethereum"))));
        console.log("PuzzleFixed            ", address(new PuzzleFixed(keccak256("ethereum"))));
        vm.stopBroadcast();
    }
}
