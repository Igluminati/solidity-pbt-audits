# Target — AbdelStark/token-vesting-contracts

| | |
|---|---|
| Repo | https://github.com/AbdelStark/token-vesting-contracts |
| Commit | `7776245a5b3edf18cb0ae73ca49d005004186d80` (Dec 2024) |
| Language | Solidity 0.8.19, solmate |
| Tooling | Foundry (one empty test) + Hardhat/JS (real coverage) |
| Reach | 203 stars, 141 forks, npm `erc20-token-vesting` |
| Prior audit | Hacken, `audits/hacken_audit_report.pdf` |
| Status | **Reviewed 2026-09-05. Core accounting sound. 5 Low/Informational defects.** |

Full session: [`worksheets/token-vesting-contracts.md`](../worksheets/token-vesting-contracts.md).
Evidence: [`findings/2026-09-05-token-vesting-contracts/`](../findings/2026-09-05-token-vesting-contracts/).

## Scope

`src/TokenVesting.sol`, 373 lines, single contract. Owner creates schedules
against a pre-funded ERC20 balance; beneficiary or owner releases; owner may
revoke a schedule flagged `revocable` and withdraw anything not committed.

## Result

No exploitable vulnerability. Invariant campaign of 6,400 calls left solvency,
aggregate reconciliation, `released <= amountTotal` and token conservation
intact.

Five defects, all Low or Informational:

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

## Contribution plan

One PR carrying 2, 3 and 4 with regression tests — small and obviously correct.
Separately an issue for 1 asking the author to confirm intended cliff
semantics, since the fix is either a doc change or a breaking behaviour change
and that is the maintainer's call, not mine.
