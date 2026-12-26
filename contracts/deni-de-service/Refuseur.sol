// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IRemboursement {
    function participate() external payable;
}

/// Participant malveillant qui refuse tout ETH.
contract Refuseur {
    function participateIn(address cible) external payable {
        IRemboursement(cible).participate{value: msg.value}();
    }

    receive() external payable {
        revert("je refuse le remboursement");
    }
}
