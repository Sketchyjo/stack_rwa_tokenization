// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import "../interfaces/IRedemption.sol";
import "../interfaces/IRwaBasketToken.sol";
import "../interfaces/IKycRegistry.sol";
import "../interfaces/INavOracle.sol";
import "../interfaces/IBasketRegistry.sol";

contract Redemption is AccessControl, Pausable, IRedemption {
    using SafeERC20 for IERC20;

    bytes32 public constant REDEMPTION_GUARDIAN_ROLE = keccak256("REDEMPTION_GUARDIAN_ROLE");
    bytes32 public constant TREASURER_ROLE = keccak256("TREASURER_ROLE");

    IERC20 public immutable usdc;
    IRwaBasketToken public immutable token;
    IKycRegistry public immutable kyc;
    INavOracle public immutable oracle;
    IBasketRegistry public immutable basket;

    address public treasury;

    constructor(address admin, address usdc_, address token_) {
        _setupRole(DEFAULT_ADMIN_ROLE, admin);
        _setupRole(REDEMPTION_GUARDIAN_ROLE, admin);
        _setupRole(TREASURER_ROLE, admin);

        usdc = IERC20(usdc_);
        token = IRwaBasketToken(token_);
        kyc = token.kycRegistry();
        oracle = token.navOracle();
        basket = token.basket();
    }

    function setTreasury(address newTreasury) external onlyRole(TREASURER_ROLE) { 
        treasury = newTreasury; 
    }

    function pauseRedemptions(bool paused) external onlyRole(REDEMPTION_GUARDIAN_ROLE) {
        if (paused) _pause(); else _unpause();
    }

    function setExitFee(uint16 exitFeeBps) external onlyRole(DEFAULT_ADMIN_ROLE) {
        exitFeeBps; // fees live in BasketRegistry; adjust pattern if local
    }

    function redeem(uint256 tokenAmount, uint256 minUsdcOut) external whenNotPaused {
        require(kyc.isKycApproved(msg.sender), "KYC required");
        require(treasury != address(0), "treasury unset");
        (uint256 nav, uint256 ts) = oracle.currentNav();
        require(nav > 0, "nav=0");
        uint256 maxStaleness = oracle.maxStaleness();
        require(block.timestamp - ts <= maxStaleness, "stale NAV");

        uint256 exitFeeBps = basket.exitFeeBps();
        // usdcOut = tokenAmount * nav * (1 - fee) ; token 18, nav 18 -> /1e12 to reach 6 decimals
        uint256 usdcOut = (tokenAmount * nav * (10_000 - exitFeeBps)) / 10_000 / 1e12;
        require(usdcOut >= minUsdcOut, "slippage");

        // Burn then pay
        token.burn(msg.sender, tokenAmount);
        usdc.safeTransferFrom(treasury, msg.sender, usdcOut);

        emit Redeemed(msg.sender, tokenAmount, usdcOut, nav, exitFeeBps);
    }
}
