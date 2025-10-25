// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

import "./IKycRegistry.sol";
import "./INavOracle.sol";
import "./IBasketRegistry.sol";

interface IRwaBasketToken {
    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Mint(address indexed to, uint256 amount, uint256 navPerToken);
    event Burn(address indexed from, uint256 amount, uint256 navPerToken);

    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external pure returns (uint8);
    function totalSupply() external view returns (uint256);
    function balanceOf(address) external view returns (uint256);

    function kycRegistry() external view returns (IKycRegistry);
    function navOracle() external view returns (INavOracle);
    function basket() external view returns (IBasketRegistry);

    function pauseTransfers(bool paused) external;
    function setAllowlistBypass(address who, bool allowed) external;

    function transfer(address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);

    function mint(address to, uint256 amount) external;
    function burn(address from, uint256 amount) external;

    function navPerToken() external view returns (uint256 nav, uint256 ts);
    function isTransferAllowed(address from, address to) external view returns (bool);
}
