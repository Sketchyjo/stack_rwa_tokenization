
// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;
import "forge-std/Script.sol";
import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";
import {RwaBasketToken} from "../src/token/RwaBasketToken.sol";
import {KycRegistry} from "../src/kyc/KycRegistry.sol";
import {NavOracle} from "../src/oracle/NavOracle.sol";
import {ProofOfReserves} from "../src/proof/ProofOfReserves.sol";
import {PrimaryIssuance} from "../src/modules/PrimaryIssuance.sol";
import {Redemption} from "../src/modules/Redemption.sol";
contract ConfigurePush is Script {
    function run() external {
        address admin = vm.envAddress("ADMIN_MSIG");
        address proposer = vm.envAddress("TIMELOCK_PROPOSER");
        address executor = vm.envAddress("TIMELOCK_EXECUTOR");
        uint256 delay = vm.envOr("TIMELOCK_DELAY", uint256(48 hours));
        address tokenAddr = vm.envAddress("TOKEN_ADDR");
        address kycAddr = vm.envAddress("KYC_ADDR");
        address oracleAddr = vm.envAddress("ORACLE_ADDR");
        address porAddr = vm.envAddress("POR_ADDR");
        address issuanceAddr = vm.envAddress("ISSUANCE_ADDR");
        address redemptionAddr = vm.envAddress("REDEMPTION_ADDR");
        vm.startBroadcast();
        TimelockController timelock = new TimelockController(delay, _single(proposer), _single(executor), admin);
        RwaBasketToken token = RwaBasketToken(tokenAddr);
        KycRegistry kyc = KycRegistry(kycAddr);
        NavOracle oracle = NavOracle(oracleAddr);
        ProofOfReserves por = ProofOfReserves(porAddr);
        PrimaryIssuance issuance = PrimaryIssuance(issuanceAddr);
        Redemption redemption = Redemption(redemptionAddr);
        token.grantRole(token.DEFAULT_ADMIN_ROLE(), address(timelock));
        kyc.grantRole(kyc.DEFAULT_ADMIN_ROLE(), address(timelock));
        oracle.grantRole(oracle.DEFAULT_ADMIN_ROLE(), address(timelock));
        por.grantRole(por.DEFAULT_ADMIN_ROLE(), address(timelock));
        issuance.grantRole(issuance.DEFAULT_ADMIN_ROLE(), address(timelock));
        redemption.grantRole(redemption.DEFAULT_ADMIN_ROLE(), address(timelock));
        vm.stopBroadcast();
    }
    function _single(address a) internal pure returns (address[] memory arr) { arr = new address[](1); arr[0]=a; }
}
