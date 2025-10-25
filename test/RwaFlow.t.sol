// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/kyc/KycRegistry.sol";
import "../src/oracle/NavOracle.sol";
import "../src/proof/ProofOfReserves.sol";
import "../src/basket/BasketRegistry.sol";
import "../src/token/RwaBasketToken.sol";
import "../src/modules/PrimaryIssuance.sol";
import "../src/modules/Redemption.sol";
import "../src/MockUSDC.sol";

contract RwaFlowTest is Test {
    address admin = address(0xA11CE);
    address treasury = address(0xBEEF);
    address user = address(0xCAFE);

    KycRegistry kyc;
    NavOracle oracle;
    ProofOfReserves por;
    BasketRegistry basket;
    RwaBasketToken token;
    PrimaryIssuance issuance;
    Redemption redemption;
    MockUSDC usdc;

    function setUp() public {
        vm.warp(1_700_000_000);

        vm.startPrank(admin);
        kyc = new KycRegistry(admin);
        oracle = new NavOracle(admin, 36 hours);
        por = new ProofOfReserves(admin);
        basket = new BasketRegistry(admin);

        // init basket: 2 components, 50/50, fees 50 bps entry/exit, mgmt 100 bps
        IBasketRegistry.Component[] memory comps = new IBasketRegistry.Component[](2);
        comps[0] = IBasketRegistry.Component(bytes12("US0378331005"), 5000);
        comps[1] = IBasketRegistry.Component(bytes12("US78462F1030"), 5000);
        basket.initBasket("STACK Basket", "sBASK", comps, 100, 50, 50);

        token = new RwaBasketToken(admin, address(kyc), address(oracle), address(basket), "STACK Basket", "sBASK");

        // deploy USDC + modules
        usdc = new MockUSDC();
        issuance = new PrimaryIssuance(admin, address(usdc), address(token));
        redemption = new Redemption(admin, address(usdc), address(token));

        // wire roles
        token.grantRole(token.MINTER_ROLE(), address(issuance));
        token.grantRole(token.BURNER_ROLE(), address(redemption));

        issuance.setTreasury(treasury);
        redemption.setTreasury(treasury);

        // prepare balances
        usdc.mint(user, 1_000_000e6);
        vm.stopPrank();

        // KYC user
        vm.prank(admin);
        kyc.setKycStatus(user, true, 566, block.timestamp + 365 days);
    }

    function test_SubscribeAndRedeem() public {
        // set NAV = 10 USDC (10e18), fresh
        vm.prank(admin);
        oracle.updateNav(10e18, block.timestamp, "", keccak256("att-1"));

        // user approves + subscribes 1000 USDC
        vm.startPrank(user);
        usdc.approve(address(issuance), type(uint256).max);

        // Treasury gets funded for redemption path later
        vm.prank(admin);
        usdc.mint(treasury, 1_000_000e6);

        issuance.subscribe(1_000e6, 0); // no slippage check here for simplicity
        vm.stopPrank();

        // user should have ~100 tokens less entry fee (50 bps => 0.5%)
        uint256 bal = token.balanceOf(user);
        assertApproxEqRel(bal, 100e18 * 9950 / 10000, 1e-12);

        // Transfer gating works: user -> admin (admin not KYC'ed) should fail
        vm.prank(user);
        vm.expectRevert();
        token.transfer(admin, 1e18);

        // KYC admin
        vm.prank(admin);
        kyc.setKycStatus(admin, true, 840, block.timestamp + 365 days);

        // Now transfer should work
        vm.prank(user);
        token.transfer(admin, 1e18);

        // Update NAV to 12.20
        vm.prank(admin);
        oracle.updateNav(1220e16, block.timestamp, "", keccak256("att-2"));

        // Admin redeems 50 tokens
        vm.startPrank(admin);
        token.approve(address(redemption), type(uint256).max);
        redemption.redeem(50e18, 0);
        vm.stopPrank();
    }

    function test_StaleNAVBlocksActions() public {
        // set old NAV (stale: staleness 36h, we move time + 37h)
        vm.prank(admin);
        oracle.updateNav(10e18, block.timestamp, "", keccak256("att-3"));

        vm.warp(block.timestamp + 37 hours);

        vm.startPrank(user);
        usdc.approve(address(issuance), type(uint256).max);
        vm.expectRevert(bytes("stale NAV"));
        issuance.subscribe(100e6, 0);
        vm.stopPrank();
    }
}
