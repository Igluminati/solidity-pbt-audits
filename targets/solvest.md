# Target: solvest

- **Upstream:** https://github.com/MerlinEgalite/solvest
- **Fork:** https://github.com/Igluminati/solvest
- **Local:** `~/Projects/solvest`
- **Class:** vesting (Maker dss-vest inspired)
- **Stack:** Foundry
- **Commit under test:** (fill after `git rev-parse HEAD` on fork)
- **Bounty / SECURITY.md:** none obvious — disclose via GitHub issue / author if finding

## Why this target

Small, custom vesting surface that maps cleanly onto our vesting checklist. Already has unit tests; we add **invariant fuzz**.

## Surface map

| Function | Who | Notes |
|----------|-----|-------|
| `create(...)` | owner | start/cliff/duration/manager/restricted/protected/total |
| `claim` / `claim(id, max)` | receiver, or manager if not restricted | pays via `_transfer` |
| `revoke` / `revoke(id, end)` | owner or manager if not protected | shortens `end` |
| `setReceiver` | receiver only | |
| protect / unprotect / restrict / unrestrict | owner | |
| `MintVest._transfer` | — | mints to receiver (token must allow minter) |
| `TransferVest._transfer` | — | `transferFrom(sender → receiver)`; contract holds no inventory |

## Properties to port (from checklists/VESTING.md)

Adapt names: `claimed` ≈ `released`, `getUnclaimed` ≈ `releasable`, cliff via `vesting.cliff`.

1. Before cliff: unclaimed == 0 (for non-revoked schedules still before cliff)
2. After `end`: accrued == total (unless revoked earlier)
3. `claimed <= accrued(now)` and `claimed <= total`
4. `unclaimed == accrued - claimed` (per their `_unclaimed`)
5. Only receiver (or allowed manager) can claim
6. Protected vestings cannot be revoked
7. Revoke: end moves; future accrual capped; already-claimed conserved
8. **MintVest:** no contract balance invariant — outstanding is mint authority
9. **TransferVest:** claims cannot exceed what sender can still fund (allowance/balance) — operational solvency of *sender*, not vesting contract

## Status

- [x] Selected / forked / cloned
- [x] Submodules + `forge test` green
- [x] Handler + `invariant_*` added on fork (`test/fuzz/VestInvariants.t.sol`)
- [x] Finding: revoke-after-cliff accelerates full amount (see `findings/2026-09-04-solvest-revoke-clawback/`)
- [ ] Disclosed to author
- [ ] Writeup published after disclosure
