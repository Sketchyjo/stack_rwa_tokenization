// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import "../interfaces/IPrimaryIssuance.sol";
import "../interfaces/IRwaBasketToken.sol";
import "../interfaces/IKycRegistry.sol";
import "../interfaces/INavOracle.sol";
import "../interfaces/IBasketRegistry.sol";

contract PrimaryIssuance is AccessControl, Pausable, IPrimaryIssuance {
    using SafeERC20 for IERC20;

    bytes32 public constant TREASURER_ROLE = keccak256("TREASURER_ROLE");
    bytes32 public constant ISSUANCE_GUARDIAN_ROLE = keccak256("ISSUANCE_GUARDIAN_ROLE");

    IERC20 public immutable usdc;
    IRwaBasketToken public immutable token;
    IKycRegistry public immutable kyc;
    INavOracle public immutable oracle;
    IBasketRegistry public immutable basket;

    address public treasury;

    constructor(address admin, address usdc_, address token_) {
        _setupRole(DEFAULT_ADMIN_ROLE, admin);
        _setupRole(TREASURER_ROLE, admin);
        _setupRole(ISSUANCE_GUARDIAN_ROLE, admin);

        usdc = IERC20(usdc_);
        token = IRwaBasketToken(token_);
        kyc = token.kycRegistry();
        oracle = token.navOracle();
        basket = token.basket();
    }

    function setTreasury(address newTreasury) external onlyRole(TREASURER_ROLE) { 
        treasury = newTreasury; 
    }

    function setFees(uint16 entryFeeBps) external onlyRole(DEFAULT_ADMIN_ROLE) {
        // entryFeeBps set at BasketRegistry; this function could be used if you store locally
        entryFeeBps; // noop to silence warning (documented: fees live in BasketRegistry)
    }

    function pauseIssuance(bool paused) external onlyRole(ISSUANCE_GUARDIAN_ROLE) {
        if (paused) _pause(); else _unpause();
    }

    function subscribe(uint256 usdcAmount, uint256 minTokensOut) external whenNotPaused {
        require(kyc.isKycApproved(msg.sender), "KYC required");
        require(treasury != address(0), "treasury unset");
        (uint256 nav, uint256 ts) = oracle.currentNav();
        require(nav > 0, "nav=0");
        uint256 maxStaleness = oracle.maxStaleness();
        require(block.timestamp - ts <= maxStaleness, "stale NAV");

        uint256 entryFeeBps = basket.entryFeeBps();
        usdc.safeTransferFrom(msg.sender, treasury, usdcAmount);

        // tokensOut = usdcAmount / nav * (1 - fee)
        // usdc has 6 decimals, token 18 -> scale by 1e12 to align
        uint256 tokensOut = (usdcAmount * 1e12 * (10_000 - entryFeeBps)) / 10_000 / nav;
        require(tokensOut >= minTokensOut, "slippage");

        token.mint(msg.sender, tokensOut);
        emit Subscribed(msg.sender, usdcAmount, tokensOut, nav, entryFeeBps);
    }
}
