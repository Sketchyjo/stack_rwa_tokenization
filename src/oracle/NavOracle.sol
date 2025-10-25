// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "../interfaces/INavOracle.sol";

contract NavOracle is AccessControl, INavOracle {
    bytes32 public constant NAV_UPDATER_ROLE = keccak256("NAV_UPDATER_ROLE");

    uint256 private _navPerToken; // 18 decimals
    uint256 private _timestamp;
    uint256 private _maxStaleness; // seconds

    constructor(address admin, uint256 maxStaleness_) {
        _setupRole(DEFAULT_ADMIN_ROLE, admin);
        _setupRole(NAV_UPDATER_ROLE, admin);
        _maxStaleness = maxStaleness_;
    }

    function currentNav() external view returns (uint256 navPerToken, uint256 timestamp) {
        return (_navPerToken, _timestamp);
    }

    function maxStaleness() external view returns (uint256 seconds_) {
        return _maxStaleness;
    }

    function setMaxStaleness(uint256 s) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _maxStaleness = s;
    }

    function updateNav(uint256 navPerToken, uint256 timestamp, bytes calldata, bytes32 attestationId) external onlyRole(NAV_UPDATER_ROLE) {
        require(timestamp <= block.timestamp + 5 minutes, "future ts");
        _navPerToken = navPerToken;
        _timestamp = timestamp;
        emit NavUpdated(navPerToken, timestamp, attestationId);
    }
}
