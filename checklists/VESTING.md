# Vesting checklist

Reusable properties for token vesting contracts. Port names to the target API; keep the meaning.

Origin: battle-tested on a production Vesting design (solvency, cliff, revoke, access).

## Solvency and accounting

1. Outstanding vested obligations ≤ `token.balanceOf(vesting)` at all times  
   (or project-specific: `totalVesting <= balance`)
2. Accounting aggregate matches sum of per-schedule remaining obligations (non-revoked)
3. `released <= totalAmount` for every schedule
4. `released <= vestedAmount(schedule)` for every schedule
5. `releasable == vested - released` (and `0` if revoked / closed per spec)

## Time and curve

6. Before cliff: `releasable == 0`
7. At/after `start + duration`: `vested == totalAmount` (unless revoked earlier)
8. `vestedAmount` never decreases as time advances (for fixed schedules)
9. `block.timestamp < start` ⇒ `vested == 0` (views should not revert)

## Access and conservation

10. Only the beneficiary (or explicit approved caller per spec) can `release` their schedule
11. Revoking schedule A does not change schedule B’s releasable amount
12. Token conservation: inflows == contract balance + released to beneficiaries + refunds to owner + authorized emergency outs
13. Creating a schedule fails if balance would not cover new outstanding obligations
14. Modifying a schedule fails if balance would not cover new outstanding obligations

## Revoke semantics (if supported)

15. After revoke: marked revoked; beneficiary received vested-but-unclaimed; owner (or treasury) received unvested; outstanding obligation reduced correctly

## Structural edge cases to pin with unit tests

- `start` in the past at creation
- cliff == 0; cliff == duration
- modify after partial `release`
- revoke before cliff; revoke after partial release
- multiple schedules same beneficiary
- zero amount / zero duration (must revert)
- release by non-beneficiary
- emergency withdraw vs outstanding obligations (must not brick accounting)
- fee-on-transfer / rebasing underlying (if claimed supported)

## Handler sketch (fuzz)

Random sequence among:

- `createSchedule(actor, amount, start, cliff, duration)`
- `warp(dt)`
- `release(actor, index)`
- `revoke(actor, index)` (as owner)
- `modify(...)` (if exists)

Assert invariants 1–15 after every call (or as Foundry invariant view functions).

## Out of scope for v1 of this checklist

- Governance timelocks around vesting admin
- Cross-chain vesting bridges
- NFT / streaming payment wrappers (use a separate checklist later)
