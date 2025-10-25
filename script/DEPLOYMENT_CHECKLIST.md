# Deployment Checklist (Roles, Guardians, Timelocks, Multisig)

> Assumes: One **Issuer Multisig** (SPV), one **Ops Multisig** (day-to-day), optional **Timelock** for admin changes.

## Addresses
- Issuer Multisig (SPV): `ISSUER_MSIG`
- Ops Multisig: `OPS_MSIG`
- Guardian (pause/halts): `GUARDIAN`
- USDC: `USDC_ADDR` (chain-specific)
- Auditor/Prover signer: `PROVER_SIGNER`

## Deploy order
1. **KycRegistry**
   - `admin = ISSUER_MSIG`
   - Grant `KYC_ADMIN_ROLE` to `OPS_MSIG`
2. **NavOracle**
   - `admin = ISSUER_MSIG`, `maxStaleness = 36h` (tune per asset)
   - Grant `NAV_UPDATER_ROLE` to ops oracle publisher or Chainlink forwarder
3. **ProofOfReserves**
   - `admin = ISSUER_MSIG`
   - Grant `PROVER_ROLE` to `PROVER_SIGNER`
4. **BasketRegistry**
   - `admin = ISSUER_MSIG`
   - Call `initBasket(...)` once (components sum to 10_000 bps)
5. **RwaBasketToken**
   - `admin = ISSUER_MSIG`
   - Grant `TRANSFER_GUARDIAN_ROLE` to `GUARDIAN`
   - Optionally add bypass for `treasury`, `issuance`, `redemption`
6. **PrimaryIssuance**
   - `admin = ISSUER_MSIG`
   - `usdc = USDC_ADDR`, `token = RwaBasketToken`
   - `setTreasury(TREASURY_ADDR)` (custodian-controlled)
   - In `RwaBasketToken`: grant `MINTER_ROLE` to `PrimaryIssuance`
7. **Redemption**
   - `admin = ISSUER_MSIG`
   - `usdc = USDC_ADDR`, `token = RwaBasketToken`
   - `setTreasury(TREASURY_ADDR)`
   - In `RwaBasketToken`: grant `BURNER_ROLE` to `Redemption`

## Optional: Timelock
- Deploy `TimelockController` (OZ) with min delay (e.g., 24–72h), proposers `ISSUER_MSIG`, executors `ISSUER_MSIG`
- Transfer `DEFAULT_ADMIN_ROLE` of all contracts to Timelock
- Keep `GUARDIAN` roles outside timelock for emergencies

## Post-deploy actions
- Set KYC statuses for seed addresses (team, treasury)
- Post first NAV and PoR
- Pause transfers until KYC registry seeded
- Configure monitoring/alerts for NAV heartbeat & PoR cadence

## Runbook: Market Halt
- Guardian pauses Issuance/Redemption and Transfers
- Post incident note on-chain via event (optional)
- Resume after oracle stability
