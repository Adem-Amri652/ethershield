// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// FAILLE 4 : un seul refus bloque tous les remboursements.
contract RemboursementVulnerable {
    address[] public participants;
    mapping(address => uint256) public mises;

    event Joined(address indexed user, uint256 amount);
    event Refunded(address indexed user, uint256 amount);

    function participate() external payable {
        require(msg.value > 0, "mise nulle");
        if (mises[msg.sender] == 0) {
            participants.push(msg.sender);
        }
        mises[msg.sender] += msg.value;
        emit Joined(msg.sender, msg.value);
    }

    function participantCount() external view returns (uint256) {
        return participants.length;
    }

    function refundAll() external {
        for (uint256 i = 0; i < participants.length; i++) {
            address p = participants[i];
            uint256 montant = mises[p];
            mises[p] = 0;
            emit Refunded(p, montant);
            (bool ok, ) = p.call{value: montant}("");
            require(ok, "un participant refuse son remboursement");
        }
    }
}
