// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";

import "../interfaces/IRwaBasketToken.sol";
import "../interfaces/IKycRegistry.sol";
import "../interfaces/INavOracle.sol";
import "../interfaces/IBasketRegistry.sol";

contract RwaBasketToken is ERC20, ERC20Burnable, Pausable, AccessControl, IRwaBasketToken {
    using EnumerableSet for EnumerableSet.AddressSet;

    bytes32 public constant TRANSFER_GUARDIAN_ROLE = keccak256("TRANSFER_GUARDIAN_ROLE");
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");

    IKycRegistry public immutable _kyc;
    INavOracle public immutable _oracle;
    IBasketRegistry public immutable _basket;

    bool public transfersPaused;
    EnumerableSet.AddressSet private _bypass;

    constructor(
        address admin,
        address kycRegistry_,
        address navOracle_,
        address basket_,
        string memory name_,
        string memory symbol_
    ) ERC20(name_, symbol_) {
        _setupRole(DEFAULT_ADMIN_ROLE, admin);
        _setupRole(TRANSFER_GUARDIAN_ROLE, admin);
        _setupRole(MINTER_ROLE, admin);
        _setupRole(BURNER_ROLE, admin);

        _kyc = IKycRegistry(kycRegistry_);
        _oracle = INavOracle(navOracle_);
        _basket = IBasketRegistry(basket_);
    }

    function kycRegistry() external view returns (IKycRegistry) { return _kyc; }
    function navOracle() external view returns (INavOracle) { return _oracle; }
    function basket() external view returns (IBasketRegistry) { return _basket; }

    function decimals() public pure override returns (uint8) { return 18; }

    function pauseTransfers(bool paused_) external onlyRole(TRANSFER_GUARDIAN_ROLE) {
        transfersPaused = paused_;
    }

    function setAllowlistBypass(address who, bool allowed) external onlyRole(DEFAULT_ADMIN_ROLE) {
        if (allowed) _bypass.add(who);
        else _bypass.remove(who);
    }

    function isTransferAllowed(address from, address to) public view returns (bool) {
        if (transfersPaused) return _bypass.contains(from) || _bypass.contains(to);
        if (_bypass.contains(from) || _bypass.contains(to)) return true;
        return _kyc.isKycApproved(from) && _kyc.isKycApproved(to);
    }

    function _beforeTokenTransfer(address from, address to, uint256 amount) internal override {
        super._beforeTokenTransfer(from, to, amount);
        if (from == address(0) || to == address(0)) return; // mint/burn checked elsewhere
        require(isTransferAllowed(from, to), "KYC/paused");
    }

    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        _mint(to, amount);
        (uint256 nav, ) = _oracle.currentNav();
        emit Mint(to, amount, nav);
    }

    function burn(address from, uint256 amount) public {
        require(hasRole(BURNER_ROLE, msg.sender) || msg.sender == from, "not burner/owner");
        _burn(from, amount);
        (uint256 nav, ) = _oracle.currentNav();
        emit Burn(from, amount, nav);
    }

    function navPerToken() external view returns (uint256 nav, uint256 ts) {
        return _oracle.currentNav();
    }
}
