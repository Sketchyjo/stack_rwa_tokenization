
// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;
import "forge-std/Script.sol";
import {KycRegistry} from "../src/kyc/KycRegistry.sol";
import {NavOracle} from "../src/oracle/NavOracle.sol";
import {ProofOfReserves} from "../src/proof/ProofOfReserves.sol";
import {BasketRegistry} from "../src/basket/BasketRegistry.sol";
import {RwaBasketToken} from "../src/token/RwaBasketToken.sol";
import {PrimaryIssuance} from "../src/modules/PrimaryIssuance.sol";
import {Redemption} from "../src/modules/Redemption.sol";
interface IBasketRegistryLike { struct Component { bytes12 isin; uint16 weightBps; } }
contract DeployPush is Script {
    function run() external {
        address admin = vm.envAddress("ADMIN_MSIG");
        address opsGuardian = vm.envAddress("OPS_GUARDIAN");
        address treasury = vm.envAddress("TREASURY_ADDR");
        address usdc = vm.envAddress("USDC_ADDR");
        uint256 maxStaleness = vm.envOr("NAV_MAX_STALENESS", uint256(36 hours));
        string memory basketName = vm.envString("BASKET_NAME");
        string memory basketSymbol = vm.envString("BASKET_SYMBOL");
        uint16 mgmtFeeBps = uint16(vm.envOr("MGMT_FEE_BPS", uint256(100)));
        uint16 entryFeeBps = uint16(vm.envOr("ENTRY_FEE_BPS", uint256(50)));
        uint16 exitFeeBps = uint16(vm.envOr("EXIT_FEE_BPS", uint256(50)));
        string memory compsCsv = vm.envString("COMPONENTS");
        vm.startBroadcast();
        KycRegistry kyc = new KycRegistry(admin);
        NavOracle oracle = new NavOracle(admin, maxStaleness);
        ProofOfReserves por = new ProofOfReserves(admin);
        BasketRegistry basket = new BasketRegistry(admin);
        (bytes12[] memory isins, uint16[] memory weights) = _parseComponents(compsCsv);
        IBasketRegistryLike.Component[] memory comps = new IBasketRegistryLike.Component[](isins.length);
        for(uint256 i=0;i<isins.length;i++){ comps[i]=IBasketRegistryLike.Component(isins[i],weights[i]); }
        basket.initBasket(basketName, basketSymbol, comps, mgmtFeeBps, entryFeeBps, exitFeeBps);
        RwaBasketToken token = new RwaBasketToken(admin, address(kyc), address(oracle), address(basket), basketName, basketSymbol);
        PrimaryIssuance issuance = new PrimaryIssuance(admin, usdc, address(token));
        Redemption redemption = new Redemption(admin, usdc, address(token));
        token.grantRole(token.TRANSFER_GUARDIAN_ROLE(), opsGuardian);
        token.grantRole(token.MINTER_ROLE(), address(issuance));
        token.grantRole(token.BURNER_ROLE(), address(redemption));
        issuance.setTreasury(treasury);
        redemption.setTreasury(treasury);
        vm.stopBroadcast();
    }
    function _parseComponents(string memory csv) internal pure returns (bytes12[] memory, uint16[] memory) {
        bytes memory b = bytes(csv); uint256 count=1; for(uint256 i=0;i<b.length;i++) if(b[i]==",") count++;
        bytes12[] memory isins=new bytes12[](count); uint16[] memory weights=new uint16[](count);
        uint256 idx=0; uint256 start=0; for(uint256 i=0;i<=b.length;i++){ if(i==b.length||b[i]==","){ (bytes12 isin,uint16 w)=_parsePair(csv,start,i); isins[idx]=isin; weights[idx]=w; idx++; start=i+1; } }
        return (isins,weights);
    }
    function _parsePair(string memory s,uint256 start,uint256 end) internal pure returns (bytes12,uint16){
        bytes memory b=bytes(s); uint256 colon=end; for(uint256 i=start;i<end;i++) if(b[i]==":"){ colon=i; break; } require(colon<end,"no colon");
        bytes12 isin; for(uint256 i=0;i<12 && start+i<colon;i++){ isin |= bytes12(b[start+i] & 0xFF) >> (i*8); }
        uint256 w=0; for(uint256 i=colon+1;i<end;i++){ uint8 c=uint8(b[i]); require(c>=48 && c<=57,"bad digit"); w=w*10+(c-48); }
        require(w<=10000,"w>100%"); return (isin,uint16(w));
    }
}
