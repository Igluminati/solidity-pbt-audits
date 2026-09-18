# Target shortlist — vesting class

Metadata re-checked **2026-09-17** via `gh api` + DefiLlama / public protocol stats.
Re-check before starting: activity and TVL move.

Pick by what you want out of the session:

| Goal | Section |
|------|---------|
| CV line: “X findings across Y repos relied on by Z money / users” | **Top 5 for recognition** (below) |
| Learn the manual method | Best for learning |
| Mergeable public PR soon | Best contribution odds |

Technique stack (from EST + FVC): partition/boundary → structural → property/invariant fuzz → mutation → integration. See `docs/MANUAL_METHOD.md`, FVC `contracts/INVARIANTS.md` + `test-fuzz/` + `scripts/mutate.ts`, and `~/Projects/recursive-leverage-defi/dev-notes/03-effective-software-testing.md`.

---

## Top 5 for recognition — **must have real users**

Filter: someone can honestly say “used by / relied on by lots of people or meaningful capital.”
Stars alone do not count. Skip abandoned wrappers and 0★ homework.

Ranked by **(real users or capital × leftover hunting surface × disclosure/PR path × name)**.

| # | Repo | Users / money (verify before CV claim) | Finding chance | Why it made the cut |
|---|------|----------------------------------------|----------------|---------------------|
| **1** | [sablier-labs/evm-monorepo](https://github.com/sablier-labs/evm-monorepo) · scope `lockup/` only | ~**$5.8B** cumulative payouts · **345k+** addresses · **500k+** streams · ★352 | Low–medium (reviewed) but any real bug is CV gold | Clearest “lots of people” vesting/streaming product. Vulns → `SECURITY.md`. Maintenance mode → expect slow merge. |
| **2** | [hedgey-finance/Locked_VestingTokenPlans](https://github.com/hedgey-finance/Locked_VestingTokenPlans) | Vestream ~**$313M** locked vesting · ~2.8k plans / ~1.9k recipients (Llama understates locks) | **High** — NFT plans, partial redeem, voting, segment/recombine | Live unlock product used by teams. Best public-PR path on this list. |
| **3** | [yearn/yearn-vesting-escrow](https://github.com/yearn/yearn-vesting-escrow) | Yearn ecosystem ~**$170M+** TVL · live [vest.wavey.info](https://vest.wavey.info/) · push **2026-09-15** | **Highest** — unaudited claim, ERC-4626 principal/yield | Real product + Yearn name. **Private first** for fund bugs. Worksheet ready. |
| **4** | [OpenZeppelin/openzeppelin-community-contracts](https://github.com/OpenZeppelin/openzeppelin-community-contracts) | OZ brand; referenced from ethereum.org (ERC-7540); ~**386** GH code hits; **not** the 3.9M npm of main Contracts | **Medium–high** — experimental, **not Immunefi**, thinner assurance | This is the **new OZ repo** (2024+, docs.openzeppelin.com/community-contracts). Thin spots e.g. `ERC4626Fees` (no dedicated test), ERC-7540 admin/delay pieces. **Caveat:** adoption ≪ main `@openzeppelin/contracts` (~**3.9M** npm downloads/mo). CV line is “OpenZeppelin Community Contracts,” not “every OZ user.” Report to `security@openzeppelin.org` for vulns. |
| **5** | [OpenZeppelin/openzeppelin-confidential-contracts](https://github.com/OpenZeppelin/openzeppelin-confidential-contracts) | OZ + Zama FHEVM · ~**5k** npm downloads/mo · has **`VestingWalletConfidential`** (+ cliff + factory) | **Medium–high** on vesting — tests exist but short (~37 + 72 behaviour LOC); v0.5 diff audit **excluded** `VestingWalletConfidential` | Closest OZ target to your vesting class. Same “experimental / not Immunefi” rules. Fewer users today than Sablier/Hedgey — brand carries the CV more than headcount. |

### Suggested hunt order

1. **Hedgey** or **Yearn** — real users *and* leftover surface.  
2. **OZ community** — money-path modules (`ERC4626Fees`, ERC-7540 delay/admin) with EST partition + mutation.  
3. **OZ confidential vesting** — port `checklists/VESTING.md` onto encrypted balances (harder toolchain, rarer findings).  
4. **Sablier lockup** — only with a minimised PoC.  

### OpenZeppelin: which repo is which

| Repo | “Lots of people?” | Tests / assurance | Hunt? |
|------|-------------------|-------------------|-------|
| `@openzeppelin/contracts` (~**3.9M**/mo npm) · `VestingWallet` | **Yes** — default library | Thick tests, battle-tested | Only for a sharp, novel angle (e.g. documented allocation bound). Poor default hunt. |
| `openzeppelin-community-contracts` | **Growing / OZ-branded, not mass** | Explicitly unaudited; some modules lack dedicated tests | **Yes** — best OZ tradeoff for findings + name |
| `openzeppelin-confidential-contracts` | Early (~5k npm/mo) | Experimental; vesting tests thin vs main OZ | **Yes** if you want OZ + vesting specifically |

Do **not** put “used by millions of OZ developers” on a Community/Confidential finding unless the bug is in code that ships inside main `@openzeppelin/contracts`.

### Already banked for the CV narrative

| Repo | Result | Status |
|------|--------|--------|
| [MerlinEgalite/solvest](https://github.com/MerlinEgalite/solvest) | Revoke clawback (mutate-then-read) | Practice / optional fix PR |
| [AbdelStark/token-vesting-contracts](https://github.com/AbdelStark/token-vesting-contracts) | **Medium:** `revoke` clawback DoS if vested payout fails (blacklist); plus older 5 Low/Info | Draft: `findings/2026-09-18-token-vesting-revoke-clawback-dos/`. Older PR [#107](https://github.com/AbdelStark/token-vesting-contracts/pull/107) / [#108](https://github.com/AbdelStark/token-vesting-contracts/issues/108) withdrawn |
| FVC Vesting/Sale (private product) | Multiple invariant-driven bugs + mutation suite | Use as methodology proof, not as a public “repo X” bullet unless disclosed |
| OZ confidential vesting | Clean vs classic VestingWallet semantics | Prior audit items fixed; no new fund bug |
| OZ community (`ERC4626Fees` / ERC7540 / collateral) | Weak: fees + default `address(0)` recipient DoS; Custodian freeze already [#190](https://github.com/OpenZeppelin/openzeppelin-community-contracts/issues/190) | Prefer TokenVesting / Hedgey drafts over fees footgun |
| Sablier `lockup/` | Clean on cancel/withdraw/cliff/batch/LPG focus | Heavily audited |
| Lido TRP `lido-vesting-escrow` | Clean on revoke/claim/cliff/factory | Statemind 0 Crit/High/Med |
| Superfluid VestingScheduler V2/V3 | Clean on cliff/flow/end totals | Expiry / no-flow end is intentional |

**CV sentence draft (fill numbers after each hunt):**  
> Used property-based / invariant fuzzing, structural boundary tests, and mutation testing (Effective Software Testing techniques) to find **N** issues across **M** vesting/streaming codebases used by protocols securing / streaming on the order of **$…** (Yearn / Maple / Sablier / Hedgey), including [links to merged PRs / Immunefi / writeups].

---

## Best for learning the manual method

Solidity + Foundry + small + custom math. You can hold the whole thing in your head.

| Repo | ★ / forks | Last push | Tooling | Why this one |
|------|-----------|-----------|---------|--------------|
| [ZeframLou/vested-erc20](https://github.com/ZeframLou/vested-erc20) | 241 / 21 | 2022-02-21 | Foundry, `src/` | Unusual design: a **wrapper ERC-20** that vests an underlying. Forces you to write invariants about wrapper supply vs underlying balance rather than copying your schedule checklist. Dead repo, so treat it as pure practice — a PR is unlikely to merge. |
| [daomaker/tokens-vesting-contract](https://github.com/daomaker/tokens-vesting-contract) | 14 / 15 | 2022-02-11 | Hardhat | Single `TokensVesting.sol`, classic create/release/revoke. Good second rep of the same checklist to see how much transfers. |

## Best contribution odds (public merge)

Alive, real users, and a maintainer who might answer. Prefer Low/Info + regression tests in `templates/PR_TEMPLATE.md` form.

| Repo | ★ / forks | Last push | Tooling | Why this one |
|------|-----------|-----------|---------|--------------|
| [hedgey-finance/Locked_VestingTokenPlans](https://github.com/hedgey-finance/Locked_VestingTokenPlans) | 10 / 7 | 2025-02-11 | Hardhat, `audits/`, `technical documentation/` | Live product + written docs → doc-vs-code gaps and edge-cell bugs are findable; stars understate usage. |
| [AbdelStark/token-vesting-contracts](https://github.com/AbdelStark/token-vesting-contracts) | 203 / **141** | 2024-12-17 | Foundry + Hardhat, `SECURITY.md` | Template with **141 forks**. Core accounting already clean on your run; refile withdrawn Low/Info fixes if you want the contribution graph hit. |
| [sablier-labs/evm-monorepo](https://github.com/sablier-labs/evm-monorepo) | 352 / 84 | 2026-08-01 | Foundry monorepo, `SECURITY.md` | Max recognition. Scope `lockup/` only. Maintenance mode → expect slow/no merge unless the PoC is undeniable. |

## Hardest accounting

| Repo | ★ / forks | Last push | Tooling | Why this one |
|------|-----------|-----------|---------|--------------|
| [maple-labs/revenue-distribution-token](https://github.com/maple-labs/revenue-distribution-token) | 174 / 32 | 2023-10-25 | Foundry, **ships `invariant-test.sh`** | Read *their* properties first; hunt omissions. |
| [yearn/yearn-vesting-escrow](https://github.com/yearn/yearn-vesting-escrow) | 69 / 26 | 2026-09-15 | **Vyper 0.4.3** + Titanoboa | Highest EV; private disclosure for fund impact. Worksheet: `worksheets/yearn-vesting-escrow.md`. |

## Also strong (money, thinner “lots of people”)

| Repo | Note |
|------|------|
| [maple-labs/revenue-distribution-token](https://github.com/maple-labs/revenue-distribution-token) | Maple-scale capital; they already invariant-test — hunt omissions. |
| [sky-ecosystem/dss-vest](https://github.com/sky-ecosystem/dss-vest) | Spec oracle for Solvest-class bugs; hunt **descendants** that drifted. |

## Parked / skip for this goal

| Repo | Why not |
|------|---------|
| [MerlinEgalite/solvest](https://github.com/MerlinEgalite/solvest) | Practice target, already mined (revoke clawback). |
| Main `OpenZeppelin/openzeppelin-contracts` as a default hunt | **Lots of people** (yes) but VestingWallet is heavily tested — poor leftover odds unless you have a novel angle. |
| Morpho Blue, Superfluid core | Famous but over-hunted for this skill set. |
| `RequestNetwork/RequestVesting` | **Archived.** |
| `Bonfida/token-vesting` | Solana / Rust — different stack. |
| Fresh 0★ `token-vesting` repos | Homework. No users → weak CV. |
| `ZeframLou/vested-erc20` | Great practice; dead for recognition. |

## Selection filter

Before committing a session to a target, all of these should be true:

- [ ] There is **custom** schedule/revoke/accounting logic (not a thin OpenZeppelin wrapper)
- [ ] Someone would care if it broke (users, TVL, or many forks)
- [ ] There is a disclosure path (`SECURITY.md`, bounty program, or a responsive maintainer)
- [ ] You can read the whole in-scope surface in one sitting
- [ ] If a bounty covers it → you have checked scope **before** writing a public PoC

Fail two or more and it is practice, not a hunt. That is fine — just label it that way in the
target note so you don't confuse effort with progress.
