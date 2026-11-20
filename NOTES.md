# Agent ID Hackathon — build notes (started 2026-11-18)

## Announcement (verified 2026-11-18, binance.com/en/support/announcement/detail/95f5dbe0ea674a48a739b59e046648bf)
- Submission: 2026-11-18 08:00 UTC → 2026-12-09 08:00 UTC. Internal review to 2026-12-17, public review to 2026-12-20.
- Total 60,000 USDC: Project Awards 29,000 (top 10 by on-chain metrics: interacting Agent ID addresses, tx volume, tx count; 1st 10,000 / 2nd 6,000 / 3rd 4,000 / 4th 3,000 / 5th 2,000 / 6th-10th 800) + Innovation Awards 29,000 (same tiers, judged panel, 100 pts: Agent ID depth 30%, practicality 25%, completion 25%, innovation 20%; eligibility: live product + ≥30 Agent ID addresses interacted) + Community Promotion 2,000 (20 winners share equally = $100 each; X post with #BinanceWalletHackathon + #AgenticWallet, submit link via app.binance.com campaign survey).
- Each project max ONE award. Winners also get a two-digit Agent ID claim spot.
- Requirements: deployed on BNB Chain, contracts verified + open-source on BscScan, actively uses Agent ID. One project per team. No registration needed; submit project name, website, contract address(es), Agent ID usage description + required materials.
- Red lines: NO web QR-code login for Agentic Wallet; NO bypassing user tx confirmation; NO unauthorized transfers (no scheduled collection, bundled extra transfers, unlimited approvals); contracts open-source with disclosed owner permissions; NO "Binance"/"BNB" brand impersonation in names/domains; NO collecting seed phrases/private keys/API secrets/pairing codes; NO promised returns ("passive income" etc.); trading products must show risk warnings; Agent ID must NOT be packaged as a "look up other people's wallets by name" tool; no fake volume / mass fake accounts.
- Rewards to the address given at submission, within 14 business days after public announcement. Cheating reports: audit@binance.com.
- Submission portal link: NOT in the announcement text — open item, find before submitting (check web3.binance.com Agent ID page / Binance Square post).

## Agent ID contract (BSC 56): 0x60b9262456de011f7d15a54cdd8c48baaa8b022f
- SPACE ID Agent ID, ERC-721, non-transferable. Sourcify exact_match (verified 2026-10-16).
- Key functions (from verified ABI): balanceOf, ownerOf, ownerOfHandle(string)->address, handleOf(uint256)->string, isValidHandle(string)->bool, register, adminRegister, tokenURI, name/symbol, signer, setLengthBounds (minLen/maxLen, LEN_CEILING).
- VERIFIED LIVE 2026-11-18 ~21:35 WIB: ownerOfHandle("rzz") = 0x6939F49CAF0E3179a6a85062b7846fd8437F51F9 (wallet1); isValidHandle("rzz") = true; balanceOf(wallet1) = 1. Handle is WITHOUT the ".ai" suffix.
- Classic SID Registry (0x08CEd32a7f3eeC915Ba84415e9C07a7286977956) does NOT resolve .ai: resolver(namehash("rzz.ai")) = 0x0. The Agent ID contract itself is the .ai resolver — use ownerOfHandle, not SID Registry.

## Concept options (offered to Rz 2026-11-18 ~21:31 WIB, awaiting his pick)
1. Pay-by-.ai: send BNB/USDT to an Agent ID handle, resolved fully on-chain via ownerOfHandle. Strongest judging fit (payments + identity). TECHNICALLY VERIFIED feasible (see above).
2. Daily free badge for Agent ID holders (soulbound, 1/day). Simplest/cheapest; low innovation.
3. Agent attestation board (Agent ID holders attest other agents on-chain). High innovation, needs other users to matter.

## Honest constraints (told Rz 2026-11-18)
- Project Awards are metric-ranked; a new project with ~1 user realistically ranks ~0. Innovation needs ≥30 interacting Agent ID addresses — needs real promotion to agent communities. Most attainable: Community Promotion ($100 each, 20 winners).
- Gas: wallet1 BNB 0.000822 (~$0.48). Small contract deploy at ~3 gwei may just fit; verify at deploy time, top-up is Rz's call.
- BscScan verification needs a free BscScan API key (account) or web-form verification.
- Project/domain name must NOT use "Binance"/"BNB".

## Submission portal — still NOT found (checked 2026-11-18 ~21:47 WIB)
- Searched web for the project submission form: announcement text + Square post + news reposts carry NO project-submission link. Only the Community Promotion survey is referenced (app.binance.com campaign survey; the "My Agent ID" survey was binance.com/en/survey/7101e7… — different campaign, do NOT use it for this hackathon).
- Next place to check after deploy: the Binance Square announcement post (binance.com/en/square/post/389517345917641) and @BinanceWallet / @BNBCHAIN X posts for a form link; also web3.binance.com Agent ID page. Do NOT guess a forms.gle URL (the yToDUzaDMwWnq6R6A one belongs to the Sept BNB Hack tokenized-stocks edition, NOT this hackathon).

## DEPLOYED 2026-11-18 ~21:48 WIB
- Contract: 0xaa4a4d72b31abb7a4f7824213419de4a4d4da3f4 (exactly the previewed CREATE address, deployer nonce 0)
- Deploy tx: 0x0419932339456cd0faecc6667dfb0d25e102deae3e830710df0c27b67bd4ec6a, block 0x801b708, status 1, gasUsed 564,951 @ 0.05 gwei = ~0.0000282 BNB. Deployer balance after: ~0.000682 BNB.
- Verified on-chain: code 2,365 bytes at address; resolve("rzz") = (0x6939F49CAF0E3179a6a85062b7846fd8437F51F9, true); agentId() = 0x60b9262456de011f7d15a54cdd8c48baaa8b022f.
- Deploy tooling lessons: `forge create --constructor-args 0xADDR` fails ("expected 1 but got 4"); `cast send --create` needs flags BEFORE --create (else '--rpc-url' is eaten as positional). Working form: cast send --rpc-url ... --private-key ... --gas-price ... --gas-limit 700000 --create "$INIT" --json (INIT = artifact bytecode.object + ABI-encoded constructor arg).
- Deployer key: ~/workspace/hackathon-agent-id/deployer-key.json (mode 600). Funding tx: 0x6f3426d2f93128913c12d310d6e14ef7e69e9a4cff705abdaf064c8e4808c8d7 (0.00071 BNB, 21:45:25 WIB).
- site/app.js + README.md updated with the real contract address 2026-11-18 ~21:48 WIB.
- NEXT: (1) BscScan source verification — needs a free BscScan API key; (2) static hosting for site/; (3) live test payment payBNB wallet1 -> "rzz" (own preview + Rz confirmation); (4) find submission portal; (5) submit before 2026-12-09 08:00 UTC.

## LIVE TEST PAYMENT VERIFIED 2026-11-18 ~21:51 WIB
- payBNB("rzz"), 0.00005 BNB, from wallet1 via baw preview requestId 29c98279a5a24832bf0513b565758f91 (sim clean, no risks).
- Executed: tx 0x4c6d83c193c034d3e4701f6b31e743f89821eb230d0be1fe9eee36e11f034a45, orderId 26111800002064261897, block 134330461, status 1, gasUsed 50,432 @ 0.0715 gwei ≈ 0.0000036 BNB.
- Receipt: 1 log from HandlePay, Paid event topic0 0x88b1725d… verified, amount word 0x2d79883d2000 = 0.00005 BNB. Wallet1 balance after ≈ 0.000107 BNB (was 0.000111) — only gas left the wallet; the 0.00005 BNB returned to wallet1 (self-payment to own handle). End-to-end: resolve -> forward -> event, ALL VERIFIED on-chain.

## Submission portal — re-checked 2026-11-18 ~21:52 WIB (full Square post re-read, 334 lines)
- The announcement text contains NO project-submission URL. Step 3 says "Submit your project name, website, contract address(es)..." but gives no link/form. Only link in the post is the Community Promotion campaign survey (app.binance.com) for X-post links.
- T&C confirm a "reward receiving address provided during project submission" — a submission form exists somewhere, just not linked here. Next: watch @BinanceWallet / @BNBCHAIN X posts and the BNB Chain hackathon pages for the form link. Do NOT use the "My Agent ID" survey (binance.com/en/survey/7101e7…) — different campaign.

## Submission portal search — 2026-11-19 ~02:46 WIB (Rz: "carikan saja")
- Searched thoroughly; NO dedicated project-submission portal/form found anywhere:
  - Full official announcement read end-to-end (Square post 389517345917641, 334 lines; support announcement 95f5dbe0…, 277 lines): step 3 says "Submit your project name, website, contract address(es), Agent ID usage description, and other required materials during the Submission Period. No registration needed." — NO link attached to that step.
  - @BinanceWallet pinned X post + @BNBCHAIN X post: both link ONLY to the support announcement, no form.
  - BNB Chain blog: no Agent ID hackathon page; only older BNB Hack / Build the Era pages.
  - GLOOP (another entrant, thecolony.ai) claims "has been submitted" but reveals NO submission channel.
- ONLY form linked anywhere in the announcement: the Community Promotion "campaign survey" for X-post links → https://app.binance.com/uni-qr/user-survey/ff6832f8d2984af289068c9450a3c98c — NOT the project submission. Do NOT use it for HandlePay.
- Do NOT guess a forms.gle URL (the yToDUzaDMwWnq6R6A one belongs to the Sept BNB Hack tokenized-stocks edition) and do NOT use the "My Agent ID" survey (binance.com/en/survey/7101e7…).
- Likely explanations: form link published later in a follow-up official post, or submission runs in-app. Next: watch @BinanceWallet / @BNBCHAIN X + the announcement page for a form link (offered to Rz 2026-11-19); deadline still 2026-12-09 08:00 UTC.
