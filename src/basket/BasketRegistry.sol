// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "../interfaces/IBasketRegistry.sol";

contract BasketRegistry is AccessControl, IBasketRegistry {
    bytes32 public constant BASKET_ADMIN_ROLE = keccak256("BASKET_ADMIN_ROLE");

    bytes32 private _basketId;
    string private _name;
    string private _symbol;
    Component[] private _components;
    uint16 private _mgmtFeeBps;
    uint16 private _entryFeeBps;
   uint16 private _exitFeeBps;
   bool private _initialized;

    /// @notice Assigns the default and basket admin roles to the provided admin address.
    /// @param admin The account that receives both `DEFAULT_ADMIN_ROLE` and `BASKET_ADMIN_ROLE`.
    constructor(address admin) {
        _setupRole(DEFAULT_ADMIN_ROLE, admin);
        _setupRole(BASKET_ADMIN_ROLE, admin);
    }

    /// @notice Returns the unique identifier assigned to this basket instance.
    function basketId() external view returns (bytes32) { return _basketId; }
    /// @notice Returns the human-readable name configured for the basket.
    function name() external view returns (string memory) { return _name; }
    /// @notice Returns the token symbol associated with the basket.
    function symbol() external view returns (string memory) { return _symbol; }
    /// @notice Returns the full list of basket components, including their target weights.
    function components() external view returns (Component[] memory) { return _components; }
    /// @notice Returns the annualized management fee expressed in basis points.
    function mgmtFeeBps() external view returns (uint16) { return _mgmtFeeBps; }
    /// @notice Returns the entry fee applied when minting basket shares, in basis points.
    function entryFeeBps() external view returns (uint16) { return _entryFeeBps; }
    /// @notice Returns the exit fee applied when redeeming basket shares, in basis points.
    function exitFeeBps() external view returns (uint16) { return _exitFeeBps; }

    /**
     * @notice Configures the basket metadata, fee parameters, and component composition.
     * @dev Can only be invoked once by an address holding `BASKET_ADMIN_ROLE`. The call validates
     *      that at least one component is provided and that component weights sum to exactly 10,000
     *      basis points (representing 100%). Emits events for basket creation and parameter updates.
     * @param name_ The basket's descriptive name exposed to off-chain consumers.
     * @param symbol_ The abbreviated symbol that identifies the basket token.
     * @param comps The component array specifying underlying asset addresses and their weights.
     * @param mgmtFeeBps_ Management fee levied annually, denominated in basis points.
     * @param entryFeeBps_ Fee charged on deposits/mints, denominated in basis points.
     * @param exitFeeBps_ Fee charged on withdrawals/redemptions, denominated in basis points.
     */
    function initBasket(
        string calldata name_,
        string calldata symbol_, 
        Component[] calldata comps,
        uint16 mgmtFeeBps_,
        uint16 entryFeeBps_,
        uint16 exitFeeBps_
    ) external onlyRole(BASKET_ADMIN_ROLE) {
        require(!_initialized, "already init");
        require(comps.length > 0, "no comps");
        uint256 total;
        for (uint256 i=0;i<comps.length;i++) total += comps[i].weightBps;
        require(total == 10_000, "weights != 100%");

        _name = name_;
        _symbol = symbol_;
        _mgmtFeeBps = mgmtFeeBps_;
        _entryFeeBps = entryFeeBps_;
        _exitFeeBps = exitFeeBps_;
        _basketId = keccak256(abi.encodePacked(block.chainid, address(this), name_, symbol_));
        for (uint256 i=0;i<comps.length;i++) _components.push(comps[i]);
        _initialized = true;

        emit BasketCreated(_basketId, name_, symbol_);
        emit BasketParamsSet(_basketId, mgmtFeeBps_, entryFeeBps_, exitFeeBps_);
    }
}
