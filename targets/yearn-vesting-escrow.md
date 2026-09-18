# Target: yearn-vesting-escrow

- **Upstream:** https://github.com/yearn/yearn-vesting-escrow
- **Fork:** https://github.com/Igluminati/yearn-vesting-escrow
- **Local:** `~/Projects/yearn-vesting-escrow`
- **Class:** vesting (Yearn escrow + ERC-4626 variant)
- **Language:** **Vyper 0.4.3** (not Solidity) — tests via Titanoboa / `pytest`
- **Commit under test:** start from tagged **v0.4.0** / frozen mainnet sources `792c21b` (see README); local clone HEAD may be newer on `master`
- **Deployed:** Ethereum mainnet (v0.4.0) — README: **not independently audited**
- **Bounty / SECURITY.md:** none in-repo — disclose via Yearn security process / GitHub if no Immunefi listing

## Why this target

High-signal brand + real mainnet deploy + cliffs/revoke + explicit architecture docs. Closest economic model to FVC/Solvest properties, with an extra ERC-4626 yield surface.

## Important tooling note

Your Foundry invariant harness does **not** drop in unchanged. Port the **same properties** into `tests/` (Python/Titanoboa). Solvency + cliff + revoke clawback ideas still apply.

```sh
cd ~/Projects/yearn-vesting-escrow
uv sync --locked
uv run --locked pytest
```

## Surface map (v0.4.0)

| Piece | Role |
|-------|------|
| `VestingEscrowSimple.vy` | Fixed ERC-20 amount, linear vest, cliff, revoke |
| `VestingEscrow4626.vy` | Principal in **assets**, holds vault **shares**, yield to `yield_recipient` |
| `VestingEscrowFactory.vy` | Deploys funded ERC-1167 proxies; events = escrow index |

| Function | Who | Notes |
|----------|-----|-------|
| `claim` / `claim_principal` | recipient (or anyone → recipient if permissionless) | Cannot redirect if not recipient |
| `revoke(receiver)` | revoker | Stops vest now; unvested → `receiver`; vested unclaimed stays claimable |
| `renounce_revocation` | revoker | Makes irrevocable |
| `claim_yield` | anyone | Always to fixed `yield_recipient` (4626 only) |
| `claimable` / `locked` | views | `locked` ≠ balance (see architecture.md) |

## Schedule (from their docs — authority for properties)

```
0                         when t < S + C
P                         when t >= E
floor(P * (t - S) / (E - S))   otherwise
```

Cliff gates an already-running linear slope (lump unlock at cliff).

## Properties to port (from checklists/VESTING.md)

Start with **Simple** only; add 4626 later.

1. Before `S + C`: `claimable() == 0`
2. After effective end: fully vested (unless revoked earlier)
3. `claimed` / paid principal never exceeds vested-to-date under schedule
4. After revoke: vesting frozen at revoke time; **unvested** goes to revoke `receiver`; recipient can still claim vested-unclaimed
5. `locked()` becomes 0 after revoke (per their docs) even if claimable remains
6. Token conservation: escrow balance ≥ claimable (+ any dust policy they document)
7. Non-recipient cannot redirect claims when permissionless
8. Revoke not allowed at/after `end_time` (per architecture)
9. **4626 later:** principal claims don’t steal yield shares; yield only to `yield_recipient`; share/asset rounding doesn’t insolvent principal

## Status

- [x] Selected / forked / cloned
- [x] Local `pytest` functional: 84 passed (2026-09-17)
- [x] Hypothesis Simple revoke/claim conservation: **PASS 200 examples**
- [x] Focused hunt (revoke / claim / principal-yield / permissionless) — **clean** on v0.4.0 / `85bed1e` (2026-09-17). Invariant PoCs: `/tmp/yearn-hunt/test_hunt_invariants.py` (4 passed). Session notes from [Hunt Yearn revoke](35b4c720-394b-4886-86d9-3c726f22e619).
- [x] Finding / clean → **clean** (no fund-theft or routing bug on supported tokens / proportional ERC-4626 mocks)
- [ ] Optional deeper: adversarial non-monotonic vaults (deployment-policy territory)
- [ ] Disclosed — N/A (no finding)

### Bounty note (private)

Factory/impl addresses from README were **not** on Yearn’s published Immunefi/Sherlock in-scope lists at hunt time (V3 vaults/strategies are). Still: any future fund bug → private disclosure only; no public PoC/PR.

### Ruled out (do not re-litigate without new angle)

Solvest-style `disabled_at` mutate-then-read · permissionless claim redirect · revoke sweeping vested · 4626 yield stealing principal (Mock/Rational) · `_payout_shares` overflow grief under `MAX_PRINCIPAL` · revoke `remaining==0` div-by-zero.
