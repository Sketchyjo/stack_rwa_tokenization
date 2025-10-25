// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

interface IProofOfReserves {
    event ProofPosted(bytes32 merkleRoot, string proofUri, uint256 asOf);
    function currentProof() external view returns (bytes32 merkleRoot, string memory proofUri, uint256 asOf);
    function postProof(bytes32 merkleRoot, string calldata proofUri, uint256 asOf) external;
}
