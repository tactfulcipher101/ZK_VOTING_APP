// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {HonkVerifier} from "./Verifier.sol";

contract Voting {
    HonkVerifier public immutable verifier;
    bytes32 public immutable merkleRoot;
    uint256 public immutable electionId;

    // nullifier => already voted?
    mapping(bytes32 => bool) public usedNullifiers;

    // candidate index (0,1,2) => vote count
    mapping(uint256 => uint256) public voteCounts;

    event VoteCast(uint256 indexed candidate, bytes32 nullifier);

    constructor(address _verifier, bytes32 _merkleRoot, uint256 _electionId) {
        verifier = HonkVerifier(_verifier);
        merkleRoot = _merkleRoot;
        electionId = _electionId;
    }

    function castVote(
        bytes calldata proof,
        bytes32 nullifier,
        uint256 candidate
    ) external {
        require(!usedNullifiers[nullifier], "Already voted");
        require(candidate < 3, "Invalid candidate");

        bytes32[] memory publicInputs = new bytes32[](4);
        publicInputs[0] = merkleRoot;
        publicInputs[1] = bytes32(electionId);
        publicInputs[2] = bytes32(candidate);
        publicInputs[3] = nullifier;

        require(verifier.verify(proof, publicInputs), "Invalid proof");

        usedNullifiers[nullifier] = true;
        voteCounts[candidate] += 1;

        emit VoteCast(candidate, nullifier);
    }
}
