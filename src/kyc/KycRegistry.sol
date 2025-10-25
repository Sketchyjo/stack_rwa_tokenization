// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "../interfaces/IKycRegistry.sol";

contract KycRegistry is AccessControl, IKycRegistry {
    bytes32 public constant KYC_ADMIN_ROLE = keccak256("KYC_ADMIN_ROLE");

    struct Kyc {
        bool approved;
        uint256 countryCode;
        uint256 expiresAt;
    }

    mapping(address => Kyc) private _kyc;

    constructor(address admin) {
        _setupRole(DEFAULT_ADMIN_ROLE, admin);
        _setupRole(KYC_ADMIN_ROLE, admin);
    }

    function isKycApproved(address account) public view returns (bool) {
        Kyc memory k = _kyc[account];
        return k.approved && k.expiresAt > block.timestamp;
    }

    function countryCodeOf(address account) external view returns (uint256) {
        return _kyc[account].countryCode;
    }

    function expiresAt(address account) external view returns (uint256) {
        return _kyc[account].expiresAt;
    }

    function setKycStatus(address account, bool approved, uint256 countryCode, uint256 expiresAt) external onlyRole(KYC_ADMIN_ROLE) {
        if (approved) {
            _kyc[account] = Kyc({approved: true, countryCode: countryCode, expiresAt: expiresAt});
            emit KycApproved(account, countryCode, expiresAt);
        } else {
            delete _kyc[account];
            emit KycRevoked(account);
        }
    }
}
