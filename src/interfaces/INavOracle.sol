// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

interface INavOracle {
    event NavUpdated(uint256 navPerToken, uint256 timestamp, bytes32 attestationId);
    function currentNav() external view returns (uint256 navPerToken, uint256 timestamp);
    function maxStaleness() external view returns (uint256 seconds_);
    function updateNav(uint256 navPerToken, uint256 timestamp, bytes calldata attestation, bytes32 attestationId) external;
}
