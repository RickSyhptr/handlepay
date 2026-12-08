# HandlePay — Pay any Agent ID holder by their .ai handle

**HandlePay** lets an Agent ID holder pay another Agent ID holder by handle
(e.g. `rzz`) instead of a `0x` address. The handle is resolved fully
on-chain; there is no server, no off-chain registry, and no trusted party.

> HandlePay is an independent project, not affiliated with Binance.

Built for the Binance Agent ID Hackathon (submission period 2026-11-18 →
2026-12-09 08:00 UTC).

## How Agent ID is used

- **Handle resolution (core):** `HandlePay.resolve()` / `payBNB()` /
  `payToken()` call `ownerOfHandle(handle)` on the Agent ID contract
  (`0x60b9262456de011f7d15a54cdd8c48baaa8b022f`, BSC) to map a handle to its
  owner's address. Verified live: `ownerOfHandle("rzz")` returns Rz's wallet
  `0x6939F49CAF0E3179a6a85062b7846fd8437F51F9`. Handles are used **without**
  the `.ai` suffix.
- **Sender gate:** only addresses holding an Agent ID
  (`balanceOf(msg.sender) > 0`) can send. The frontend also checks this
  before enabling payment.
- Note: the classic SPACE ID SID Registry does **not** resolve `.ai` names
  (`resolver(namehash("rzz.ai"))` returns `0x0`). The Agent ID contract
  itself is the `.ai` resolver — HandlePay uses it directly.

## Contract

`src/HandlePay.sol` (Solidity 0.8.24, no dependencies, single file).

| Function | What it does |
|---|---|
| `payBNB(string handle)` payable | Forwards the full `msg.value` (BNB) to the handle owner. |
| `payToken(string handle, address token, uint256 amount)` | Pulls exactly `amount` of `token` from the sender via `transferFrom` and sends it to the handle owner. |
| `resolve(string handle)` view | Returns `(owner, valid)` for a handle. |
| `agentId()` | The Agent ID contract address (immutable, set in the constructor). |

Event: `Paid(string indexed handle, address indexed from, address indexed to, address token, uint256 amount)` (`token == address(0)` means BNB).

**Owner permissions: NONE.** There is no admin, no owner, no pause, no
upgrade, and no withdraw function. The contract never holds funds — every
payment is forwarded to the handle owner in the same call, and it has no
`receive()`/`fallback`, so it cannot accept plain transfers. Reentrancy is
guarded inline (`nonReentrant`, no imports) and the forward is always the
last step.

### Tests & gas (Foundry, `forge test`)

- 13 tests pass, 0 fail (`test/HandlePay.t.sol`, incl. a `MockAgentID` and a
  `MockERC20`): exact BNB/token forwarding, reverts on unknown handle /
  non-holder sender / zero value / zero amount, exact-approval consumption,
  `resolve()` view behaviour, deployment-gas probe.
- Bytecode: init 2,539 bytes / deployed 2,366 bytes.
- Deployment gas (measured): CREATE ≈ 506,518 gas; estimated on-chain total
  ≈ **~565k gas** (CREATE + 21k base tx + ~38k calldata). The dominant cost
  is the 200 gas/byte code-deposit on the ~2.4 KB runtime (~473k gas), so a
  sub-250k deployment is impossible for any functional contract of this
  shape — the `<250k` target was dropped as unachievable and documented in
  the gas-probe test.
- At 1 gwei that is ≈ 0.000565 BNB; at 3 gwei ≈ 0.0017 BNB. Deployer wallet
  holds 0.000822 BNB — deployment fits only at ~1 gwei, so check the live
  gas price at deploy time (a top-up may be needed).
- Call gas (avg, from `forge test --gas-report`): `payBNB` ~56k,
  `payToken` ~58k, `resolve` ~6.4k.

## Frontend

`site/` — static `index.html` + `app.js`, ethers v6.13.0 vendored locally
(`site/vendor/ethers.umd.min.js`, no CDN dependency), injected wallet
only (`window.ethereum`). No server, no QR-code login, no session storage.

Flow: connect wallet → enter handle / token (BNB or USDT
`0x55d398326f99059fF775485246999027B3197955`) / amount → **Resolve** (shows
the recipient address on-chain for the user to review) → **Pay** (user
confirms in their own wallet; token payments do an exact-amount `approve`
first, never unlimited).

## Red-line compliance (per hackathon rules)

- No web QR-code login for Agentic Wallet; no stored sessions.
- No bypass of user transaction confirmation — every payment is confirmed by
  the user in their own wallet.
- No unauthorized transfers: payments go only to the resolved handle owner,
  in the exact amount the user entered; no scheduled/automatic transfers,
  no bundled extra transfers, no unlimited approvals.
- Contract is open-source with disclosed owner permissions (none — see above).
- No "Binance"/"BNB" brand impersonation: the project is named HandlePay
  everywhere; "BNB" appears only as the factual name of the chain's native
  token in the payment selector.
- No collection of seed phrases, private keys, API secrets, or pairing codes.
- No promised returns of any kind.
- Agent ID is used for payments/identity — not as a tool to look up other
  people's wallets by name (resolution only happens for a handle the user
  typed in order to pay them).

## Deployment (LIVE on BNB Chain mainnet since 2026-11-18)

- Contract: [`0xaa4a4d72b31abb7a4f7824213419de4a4d4da3f4`](https://bscscan.com/address/0xaa4a4d72b31abb7a4f7824213419de4a4d4da3f4)
  (constructor arg = Agent ID `0x60b9262456de011f7d15a54cdd8c48baaa8b022f`).
- Deploy tx: [`0x0419932339456cd0faecc6667dfb0d25e102deae3e830710df0c27b67bd4ec6a`](https://bscscan.com/tx/0x0419932339456cd0faecc6667dfb0d25e102deae3e830710df0c27b67bd4ec6a)
  (block 134330120; gasUsed 564,951 @ 0.05 gwei).
- Verified on-chain: `resolve("rzz")` returns wallet
  `0x6939F49CAF0E3179a6a85062b7846fd8437F51F9`; `agentId()` returns the
  Agent ID contract.
- **Live test payment (2026-11-18):** `payBNB("rzz")`, 0.00005 BNB, tx
  [`0x4c6d83c193c034d3e4701f6b31e743f89821eb230d0be1fe9eee36e11f034a45`](https://bscscan.com/tx/0x4c6d83c193c034d3e4701f6b31e743f89821eb230d0be1fe9eee36e11f034a45),
  block 134330461, status 1 — `Paid` event verified, funds forwarded to
  the handle owner in the same call.
- Source verification on BscScan: pending (needs a free BscScan API key).
- Website: GitHub Pages at `https://ricksyhptr.github.io/handlepay/`
  (enable Pages on the `main` branch, `/docs` folder, after pushing).

### `baw` deployment check (2026-11-18)

The Binance Agentic Wallet CLI **cannot deploy a contract**: `baw
contract-call preview` requires `--to` ("Contract address to interact with
(EVM only, required for EVM)") and `baw wallet send` requires `--recipient`.
A deployment transaction has no `to` address, so neither command can issue
one. Deployment must go through `forge`/`cast` with a deployer key — a
separate step that needs Rz's decision (no key is touched by this build).

## Development

```bash
forge install foundry-rs/forge-std   # lib/ is not committed
forge test                            # 13 tests, 0 fail
```

## Addresses

- `CONTRACT_ADDRESS`: `0xaa4a4d72b31abb7a4f7824213419de4a4d4da3f4`
- `WEBSITE_URL`: `https://ricksyhptr.github.io/handlepay/` (GitHub Pages, enable after push)

## Project layout

```
src/HandlePay.sol       Contract (single file, no dependencies)
test/HandlePay.t.sol    Tests + mocks + deployment-gas probe
site/index.html         Frontend page
site/app.js             Frontend logic (ethers v6, injected wallet only)
foundry.toml            solc 0.8.24, optimizer on (runs 200)
NOTES.md                Hackathon rules + on-chain verification notes
```
