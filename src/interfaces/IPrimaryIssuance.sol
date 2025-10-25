// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

interface IPrimaryIssuance {
    event Subscribed(address indexed buyer, uint256 usdcIn, uint256 tokensOut, uint256 navAtTx, uint256 feeBps);
    function subscribe(uint256 usdcAmount, uint256 minTokensOut) external;
    function setTreasury(address newTreasury) external;
    function setFees(uint16 entryFeeBps) external;
    function pauseIssuance(bool paused) external;
}
