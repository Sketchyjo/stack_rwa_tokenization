# STACK RWA Basket (Stocks & ETFs) — Reference Implementation

This repo provides a minimal, production-leaning set of contracts for tokenized baskets of real-world equities/ETFs:
- **KYC Registry**
- **NAV Oracle (admin-signed updates)**
- **Proof-of-Reserves Anchor**
- **Basket Registry (components + fees)**
- **RWA Basket Token (permissioned ERC-20)**
- **Primary Issuance (USDC -> Basket token)**
- **Redemption (Basket token -> USDC)**

> Solidity: 0.8.24. OpenZeppelin 4.9.x compatible hooks (`_beforeTokenTransfer`).

## Quickstart

```bash
forge install OpenZeppelin/openzeppelin-contracts@v4.9.6
forge test -vv
```

## Deployment Order

1. **KycRegistry**
2. **NavOracle**
3. **ProofOfReserves**
4. **BasketRegistry** (call `initBasket` once)
5. **RwaBasketToken**
6. **PrimaryIssuance**
7. **Redemption**

## ⚙️ What Each Piece Does

Think of it like Lego blocks — each contract is a block doing one job:

---

### 🧱 1. KycRegistry

**Job:** Only let verified users play.

- Keeps a list of “approved” users who passed identity checks.
- If you’re not KYC’d, you can’t buy, sell, or transfer tokens.
- Admins can approve or revoke KYC anytime.

> 🧠 *Think: a bouncer at the door checking IDs.*

---

### 🧱 2. NavOracle

**Job:** Says how much 1 token is worth right now.

- NAV = “Net Asset Value” = how much real stuff backs each token.
- The oracle updates the price (like $1.05 per token).
- It has a staleness timer — if data is too old, no transactions can happen.

> 🧠 *Think: a scoreboard showing the current price per share.*

---

### 🧱 3. ProofOfReserves

**Job:** Proves there’s real stuff behind the tokens.

- Posts cryptographic “proofs” (Merkle roots) that show the assets really exist.
- Usually updated by an auditor or custodian.

> 🧠 *Think: a glass window showing everyone the gold bars in the vault.*

---

### 🧱 4. BasketRegistry

**Job:** Defines what’s inside your basket (and the fees).

- Lists the components (e.g. 50% Apple stock, 50% Tesla ETF).
- Stores the management, entry, and exit fees.
- Locked after creation — no sneaky edits.

> 🧠 *Think: a recipe card showing what your smoothie (basket) is made of.*

---

### 🧱 5. RwaBasketToken

**Job:** The actual token users hold.

- A permissioned ERC-20 (like USDC but gated by KYC).
- Handles minting and burning.
- Checks KYC before every transfer.
- Can pause transfers in emergencies.

> 🧠 *Think: the digital coin people hold that represents a share of the basket.*

---

### 🧱 6. PrimaryIssuance

**Job:** The “buy” machine.

- Takes USDC from a user.
- Mints new basket tokens for them at the current NAV.
- Sends a small fee to the treasury.
- Checks KYC + staleness + slippage.

> 🧠 *Think: the “minting machine” where you trade cash for basket tokens.*

---

### 🧱 7. Redemption

**Job:** The “sell” machine.

- Lets users return their basket tokens.
- Pays them back in USDC based on NAV.
- Deducts exit fees.
- Checks freshness + KYC.

> 🧠 *Think: the “cash-out machine” where you sell your stickers for real money.*

---

### 🧱 8. MockUSDC

**Job:** A pretend stablecoin for local testing.

> 🧠 *Think: monopoly money for the test environment.*

---

### 🧱 9. Deployment Scripts

- **DeployPush.s.sol:** deploys everything on Push Chain automatically.
- **ConfigurePush.s.sol:** sets up a Timelock (so no one can rug the protocol overnight).
- **.env:** stores your keys, addresses, and configs.

> 🧠 *Think: the instruction manual that tells Foundry how to build and set up your Lego set.*

---

## 🔐 Governance Layer

**Roles:**

- **ADMIN_MSIG:** ultimate owner (controls config + upgrades).
- **OPS_GUARDIAN:** can pause in emergencies.
- **TREASURY:** gets the fees.
- **NAV_UPDATER / PROVER / TREASURER:** limited roles for routine tasks.

**Timelock:**

- Optional time delay on major actions.
- Prevents admin from instantly making dangerous changes.

> 🧠 *Think: a safety lock that gives the community time to react if something shady happens.*

---

## 🚀 The Flow (How It’s Used)

**Step 1 — Setup**
- Deploy all contracts with `DeployPush.s.sol`.
- Add admin multisig, guardian, and treasury.
- Define basket (like “50% AAPL, 50% SPY ETF”).

**Step 2 — Verify Users**
- KYC admin adds users via `setKycStatus()`.

**Step 3 — Update NAV + Proofs**
- Oracle updater posts latest NAV.
- Auditor posts Proof of Reserves.

**Step 4 — Users Buy In**
- Users send USDC → get sBASK tokens.
- Tokens represent fractional ownership of the basket.

**Step 5 — Users Redeem**
- Users burn their tokens → get USDC back.
- NAV ensures everyone gets the right amount.

**Step 6 — Governance**
- Timelock + multisig ensure upgrades, fee changes, etc., are safe and visible.


Then wire roles + addresses per the **Deployment Checklist** in `script/DEPLOYMENT_CHECKLIST.md`.
