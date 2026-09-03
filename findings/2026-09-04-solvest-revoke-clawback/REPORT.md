# Finding: Solvest revoke-after-cliff does not claw back unvested

**Status:** `draft`  
**Project:** MerlinEgalite/solvest  
**Repo / commit:** https://github.com/MerlinEgalite/solvest (fork: Igluminati/solvest)  
**Class:** vesting  
**Severity:** Medium (logic / economic) — “revoke” accelerates full remaining `total` instead of locking unvested  
**Bounty / contact:** none found — GitHub issue / author  
**Date found:** 2026-09-04  

## Summary

In `Vest._revoke`, when revoking after the cliff, the contract writes the new `end` **before** recomputing `total` via `_accrued`. After the write, `time >= end`, so `_accrued` returns the **full** `total`. Unvested tokens are not clawed back; a subsequent `claim` can mint/transfer the entire original schedule amount immediately.

## Invariant violated

Vesting checklist intent: revoke should end future accrual and leave outstanding obligation ≈ accrued-to-date under the **old** schedule (Maker `dss-vest` yank semantics, which Solvest claims to improve upon).

## Root cause

```solidity
// Vest.sol _revoke (after cliff branch)
vesting.end = castedEnd;
// ...
vesting.total = _accrued(end, vesting.start, vesting.end, vesting.total);
//                                   ^^^ already equal to new end → returns full total
```

Correct order: compute `newTotal = _accrued(end, start, **oldEnd**, total)` then assign `end` and `total`.

## Proof of concept

On fork: `test/RevokeCheck.t.sol`  
`testRevokeAfterCliff_acceleratesFullAmountNotJustAccrued` — after revoke at cliff+100d on a 365d linear vest of 365e18, receiver claims **365e18** instead of **130e18**.

## Impact

- Owner/manager “revoke” on an unprotected plan **unlocks** remaining tokens early instead of cancelling unvested.
- Integrators expecting Maker-style clawback can permanently over-pay beneficiaries.
- If a manager is trusted to cancel, they can instead accelerate.

Note: existing unit test `testRevokeAfterCliffAndBeforeEnd` expects `getAccrued(oldEnd, start, newEnd, total)` which always equals `total` when `oldEnd >= newEnd`, so it **locks in** the buggy behaviour.

## Recommended fix

```solidity
uint256 oldEnd = vesting.end;
uint256 oldTotal = vesting.total;
// ... clamp end ...
if (end < oldEnd) {
    vesting.end = uint48(end);
    if (end < vesting.start) { /* zero out */ }
    else if (end < vesting.cliff) { /* zero out */ }
    else {
        vesting.total = uint128(_accrued(end, vesting.start, oldEnd, oldTotal));
    }
}
```

## Timeline

| Date | Event |
|------|--------|
| 2026-09-04 | Found via property review + structural PoC on first hunt |
| | Reported |
| | Ack |
| | Fixed |
| | Public writeup |

## GitHub contribution notes

- Issue URL: (open after you send this)
- PR URL: (optional private patch to author first)
