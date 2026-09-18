# Finding: Hedgey `futureRevokePlans` ignores post-cliff `revokeTime` while still in cliff

**Status:** Draft — local only. **Do not commit/push/disclose until triage + disclosure path decided.**  
**Target:** [hedgey-finance/Locked_VestingTokenPlans](https://github.com/hedgey-finance/Locked_VestingTokenPlans)  
**Contracts:** `TimelockLibrary.balanceAtTime` → all `*TokenVestingPlans` / `*FTokenVestingPlans` (+ voting variants) via `futureRevokePlans`  
**PoC:** `FutureRevokeCliff.t.sol` (E2E) + `CliffBug.t.sol` (library) — runnable under `/tmp/hedgey-hunt`  
**Also confirmed:** Hardhat `~/Projects/hedgey-vesting/test/hunt/vestingHunt.js` (H1 / H1b / H11) via [Hunt Hedgey vesting](955ea8a2-a0d1-4e51-9cc3-73482a1225fd)  
**Repro:** `forge test -vv --match-contract FutureRevokeCliffE2E` (see `poc-output.txt`)

---

## Summary

`TimelockLibrary.balanceAtTime` gates the cliff on **`currentTime`**, but computes unlocked amount from **`redemptionTime`**.  
`futureRevokePlans` passes `currentTime = block.timestamp` and `redemptionTime = revokeTime` with `revokeTime >= now`.

If the admin is still **inside the cliff** and sets `revokeTime` **after** the cliff (notice-period / deferred revoke), the library short-circuits to “everything locked” because `cliffDate > currentTime`. The revoke then sweeps **100% of the escrow to the vesting admin** and burns the plan — the same outcome as an immediate in-cliff revoke — instead of vesting-through-`revokeTime` as the NatSpec claims.

## NatSpec vs behaviour

```solidity
/// @notice this function allows a vesting admin to revoke a plan with a future date
/// @dev ... takes an input time that is used for all of the plan revoking,
/// which must be at least the current time stamp or future
/// @param revokeTime is the future time which the plans will be revoked effectively at
function futureRevokePlans(..., uint256 revokeTime)
```

“Revoked effectively at `revokeTime`” implies vested-by-`revokeTime` stays with the beneficiary. During cliff, that promise is broken.

## Root cause

```solidity
// TimelockLibrary.sol
if (start > currentTime || cliffDate > currentTime || redemptionTime <= start) {
    lockedBalance = amount;  // ignores that redemptionTime may be past the cliff
} else {
    periodsElapsed = (redemptionTime - start) / period;
    ...
}
```

Cliff should be evaluated against the **effective** time (`redemptionTime` / `revokeTime`), e.g. `cliffDate > redemptionTime`, not only wall-clock `currentTime`.

## Impact

| Who | Effect |
|-----|--------|
| Beneficiary | Loses tokens that should remain vested under a deferred revoke through/after cliff |
| Vesting admin | Receives the full escrow early (admin-favouring vs documented deferred semantics) |
| Scope | All vesting plan variants that expose `futureRevokePlans` (Token / FToken / Voting / FVoting) |

**Privileged caller:** yes (vesting admin). Severity input, not discard — the feature exists specifically so admins can defer revoke; during cliff it silently does the wrong thing.

**Not the same as** calling `revokePlans()` during cliff (that *correctly* returns everything unvested). The bug is **wrong deferred-revoke accounting**.

### Secondary (lower impact)

`partialRedeemPlans` allows `redemptionTime < cliff` once `block.timestamp >= cliff`, so a pre-cliff timestamp still accrues. That usually yields *less* than redeeming at `now`, so it is a semantics/consistency issue more than theft. Same root cause.

## Severity (draft)

**Medium** — incorrect money split on a privileged path that projects advertise for notice-period revokes; breaks documented cliff + deferred-revoke interaction. Confirm whether production UIs call `futureRevokePlans` during cliffs before finalising.

## Fix direction

In `balanceAtTime`, gate cliff (and start) on `redemptionTime` (the effective evaluation time), and keep `currentTime` only for “cannot evaluate the future beyond now” checks at the call site — or pass a single `asOf` time from `futureRevokePlans` after validating `asOf >= block.timestamp`.

## PoC numbers (E2E)

- amount `1000e18`, rate `10e18` / day, period `1 days`, cliff `30 days`
- warp to `start + 10 days` (still in cliff)
- `futureRevokePlans` with `revokeTime = cliff + 10 days`
- **Expected (deferred):** beneficiary keeps ~`400e18`, admin ~`600e18`
- **Actual:** admin receives `1000e18`, NFT burned

## Disclosure

Hedgey product holds real vesting locks. Prefer private report / security contact before a public issue. No public PoC on GitHub until they acknowledge or the window closes per `docs/DISCLOSURE.md`.

## CV one-liner (after disclosure)

> Found a Medium deferred-revoke/cliff accounting bug in Hedgey `Locked_VestingTokenPlans` (`futureRevokePlans` during cliff sweeps 100% despite a post-cliff `revokeTime`), proven with a Foundry E2E PoC.
