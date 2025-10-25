// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

interface IRedemption {
    event Redeemed(address indexed redeemer, uint256 tokensIn, uint256 usdcOut, uint256 navAtTx, uint256 feeBps);
    function redeem(uint256 tokenAmount, uint256 minUsdcOut) external;
    function pauseRedemptions(bool paused) external;
    function setExitFee(uint16 exitFeeBps) external;
}
