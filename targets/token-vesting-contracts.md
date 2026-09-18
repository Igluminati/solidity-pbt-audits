# Target — AbdelStark/token-vesting-contracts

| | |
|---|---|
| Repo | https://github.com/AbdelStark/token-vesting-contracts |
| Commit | `7776245a5b3edf18cb0ae73ca49d005004186d80` (Dec 2024) |
| Language | Solidity 0.8.19, solmate |
| Tooling | Foundry (one empty test) + Hardhat/JS (real coverage) |
| Reach | 203 stars, 141 forks, npm `erc20-token-vesting` |
| Prior audit | Hacken, `audits/hacken_audit_report.pdf` |
| Status | **2026-09-18: Medium revoke clawback DoS (blacklist). Prior 2026-09-05: core accounting sound + 5 Low/Info.** |

Full session: [`worksheets/token-vesting-contracts.md`](../worksheets/token-vesting-contracts.md).
Evidence: [`findings/2026-09-18-token-vesting-revoke-clawback-dos/`](../findings/2026-09-18-token-vesting-revoke-clawback-dos/), [`findings/2026-09-05-token-vesting-contracts/`](../findings/2026-09-05-token-vesting-contracts/).

## Scope

`src/TokenVesting.sol`, 373 lines, single contract. Owner creates schedules
against a pre-funded ERC20 balance; beneficiary or owner releases; owner may
revoke a schedule flagged `revocable` and withdraw anything not committed.

## Result

**2026-09-18 Medium:** `revoke` clawback DoS when vested payout fails (e.g. USDC blacklist). See [`findings/2026-09-18-token-vesting-revoke-clawback-dos/`](../findings/2026-09-18-token-vesting-revoke-clawback-dos/).

Prior 2026-09-05 invariant campaign of 6,400 calls left solvency, aggregate
reconciliation, `released <= amountTotal` and token conservation intact (did not
cover failing ERC20 transfers).

Five older defects, all Low or Informational:

1. **`duration` is measured from the cliff, not from `start`** — a "6 month
   cliff, 12 month duration" grant pays 506.85/1000 at month 12 and completes
   at month 18. `require(_duration >= _cliff)` suggests the author meant the
   cliff to sit inside the vesting window. Low; route as docs.
2. **ETH permanently locked** — `receive()` and `fallback()` are payable, no
   ETH exit exists. Low.
3. **`computeReleasableAmount` reverts on revoked schedules** — redundant
   modifier over an internal that already returns 0. Informational.
4. **`getLastVestingScheduleForHolder` underflows** for a holder with no
   schedules. Informational.
5. **No zero-address check on `_beneficiary`.** Informational.

## Contributions filed (2026-09-05)

- **PR [#107](https://github.com/AbdelStark/token-vesting-contracts/pull/107)** —
  defects 2, 3 and 4, with `test/foundry/Regressions.t.sol` covering all three.
  +77/-18 across 2 files, mergeable. CI sits at `action_required` because
  first-time fork contributions need maintainer approval to run workflows.
- **Issue [#108](https://github.com/AbdelStark/token-vesting-contracts/issues/108)** —
  defect 1, framed as a question. The fix is either a doc change or a breaking
  behaviour change, and that is the maintainer's call.

Both went public rather than through `SECURITY.md`, because nothing here is
exploitable and their policy covers vulnerabilities. Said so explicitly in the
PR so it does not look like a bypass.

Verification before filing: all four regression tests pass; the invariant
campaign goes 6/6 on the patched contract, including the view invariant that
failed beforehand; and no pre-existing test asserted any of the three old
behaviours, so the JS suite should be unaffected.
