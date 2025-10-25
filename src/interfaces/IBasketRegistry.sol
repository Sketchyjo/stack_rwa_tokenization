// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

interface IBasketRegistry {
    struct Component {
        bytes12 isin;
        uint16 weightBps;
    }

    event BasketCreated(bytes32 indexed basketId, string name, string symbol);
    event BasketParamsSet(bytes32 indexed basketId, uint16 mgmtFeeBps, uint16 entryFeeBps, uint16 exitFeeBps);

    function basketId() external view returns (bytes32);
    function components() external view returns (Component[] memory);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function mgmtFeeBps() external view returns (uint16);
    function entryFeeBps() external view returns (uint16);
    function exitFeeBps() external view returns (uint16);

    function initBasket(
        string calldata name_,
        string calldata symbol_,
        Component[] calldata comps,
        uint16 mgmtFeeBps_,
        uint16 entryFeeBps_,
        uint16 exitFeeBps_
    ) external;
}
