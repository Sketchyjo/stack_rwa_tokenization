// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

interface IKycRegistry {
    event KycApproved(address indexed account, uint256 countryCode, uint256 expiresAt);
    event KycRevoked(address indexed account);
    function isKycApproved(address account) external view returns (bool);
    function countryCodeOf(address account) external view returns (uint256);
    function expiresAt(address account) external view returns (uint256);
    function setKycStatus(address account, bool approved, uint256 countryCode, uint256 expiresAt) external;
}
