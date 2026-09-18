# Finding: Hedgey `calculateSegmentRates` inflates unlock rate after segment

**Status:** Draft — local only. **Do not commit/push/disclose until triage + disclosure path decided.**  
**Target:** [hedgey-finance/Locked_VestingTokenPlans](https://github.com/hedgey-finance/Locked_VestingTokenPlans)  
**Contracts:** `TimelockLibrary.calculateSegmentRates` → `TokenLockupPlans` / voting / bound / F* lockup variants that expose segment  
**Related:** Vesting plans do **not** implement segment (N/A there).  
**PoC (untracked in hedgey clone):** `~/Projects/hedgey-vesting/test/hunt/segmentInflation.js`  
**Config:** `test/hunt/hardhat.hunt.config.js`

---

## Summary

When a lockup plan is **segmented**, `calculateSegmentRates` can produce `planRate + segmentRate > originalRate`. Holding the same total tokens as two plans then unlocks **more by a given timestamp** than the unsegmented twin — early unlock relative to the original schedule.

## PoC numbers

| | |
|--|--|
| Original rate | `17e18` |
| Segment | 90% / 10% split |
| Rate sum after segment | `≈17.217e18` (> `17e18`) |
| At +45d control unlocked | `765e18` |
| At +45d segmented unlocked | `≈774.78e18` |
| Extra | `≈9.78e18` (~1.3% rate inflation → early tokens) |

Repro:
```bash
cd ~/Projects/hedgey-vesting
npx hardhat test test/hunt/segmentInflation.js --config test/hunt/hardhat.hunt.config.js
```
Result: **1 passing** — `segmented plans unlock more than unsegmented twin at same timestamp`.

## Impact

| Who | Effect |
|-----|--------|
| Plan owner / recipient | Can unlock slightly **faster** than the original schedule by segmenting |
| Issuer / protocol expectations | Schedule no longer conserved under segment |

**Caller:** whoever can call segment (typically the plan holder on lockups). Not admin-only.

**Severity (draft):** Low–Medium — economic early unlock via intentional segment; magnitude depends on rate/period/amount; confirm product claims that segment preserves end date / rate sum.

## Root cause (direction)

`calculateSegmentRates` uses different formulas for `planRate` vs `segmentRate`, including a branch with `(end - start - period)` in the denominator that can overshoot so the sum exceeds `originalRate`.

## Disclosure

Same as the cliff/`futureRevoke` draft: private first if product funds are live. Can bundle with Finding 1 or file separately once severity is fixed.

## Cross-link

Cliff / `futureRevokePlans` finding: `findings/2026-09-17-hedgey-future-revoke-cliff/`  
Confirmed independently by hunt agent + Hardhat suite `test/hunt/vestingHunt.js` (H1 / H1b / H11).
