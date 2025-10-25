// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "../interfaces/IProofOfReserves.sol";

contract ProofOfReserves is AccessControl, IProofOfReserves {
    bytes32 public constant PROVER_ROLE = keccak256("PROVER_ROLE");

    bytes32 private _root;
    string private _uri;
    uint256 private _asOf;

    constructor(address admin) {
        _setupRole(DEFAULT_ADMIN_ROLE, admin);
        _setupRole(PROVER_ROLE, admin);
    }

    function currentProof() external view returns (bytes32 merkleRoot, string memory proofUri, uint256 asOf) {
        return (_root, _uri, _asOf);
    }

    function postProof(bytes32 merkleRoot, string calldata proofUri, uint256 asOf) external onlyRole(PROVER_ROLE) {
        _root = merkleRoot;
        _uri = proofUri;
        _asOf = asOf;
        emit ProofPosted(merkleRoot, proofUri, asOf);
    }
}
