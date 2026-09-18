# Worksheet: yearn-vesting-escrow

Pre-seeded with **mechanical facts only** — file paths, function names, line numbers, commands.
Every judgment cell is deliberately blank. Fill them yourself.

> **Spoiler warning:** `targets/yearn-vesting-escrow.md` was written with AI help and already
> contains the documented schedule formula and a candidate property list. If you want a clean
> manual pass, **do not read it until after Pass 4.** Treat everything in it as
> `[AI-suggested]` and re-derive before you trust it.

- **Repo:** https://github.com/yearn/yearn-vesting-escrow · fork `Igluminati/yearn-vesting-escrow`
- **Local:** `~/Projects/yearn-vesting-escrow` · clone HEAD `85bed1e`
- **Version to audit:** v0.4.0, frozen mainnet sources `792c21b` (README) — pin this, not `master`
- **Language:** Vyper 0.4.3 · tests are Python + Titanoboa (`pytest`), **not** Foundry
- **Deployed:** Ethereum mainnet · README states **no independent audit**
- **Bounty:** Yearn runs [Immunefi](https://immunefi.com/bug-bounty/yearnfinance/information/) +
  [Sherlock](https://audits.sherlock.xyz/bug-bounties/30). **Check scope before any public PoC.**
- **Differential oracle:** ______ (v0.3.x of this repo? Curve vesting escrow? decide and record)

```sh
cd ~/Projects/yearn-vesting-escrow
uv sync --locked
uv run --locked vesting-escrow-compile
uv run --locked pytest
```

---

## Pass 0 — Claims before code

Docs to read first, **before** opening any `.vy`:

`docs/architecture.md` · `docs/api/standard.md` · `docs/api/factory.md` · `docs/api/erc4626.md`
· `docs/erc4626.md` · `docs/integration.md`

Implementation read yet? **no**

| # | Promise, in my own words | Source | Later verdict |
|---|--------------------------|--------|---------------|
| C1 | | | |
| C2 | | | |
| C3 | | | |
| C4 | | | |
| C5 | | | |
| C6 | | | |
| C7 | | | |
| C8 | | | |

Docs are silent about:

-
-

## Pass 1 — Authority matrix

Roles the docs name: `recipient`, `revoker`, `receiver`, `funder`, `yield_recipient`,
plus arbitrary caller.

**Standard escrow** (`contracts/VestingEscrowSimple.vy`)

| Actor \ Function | `claim` (144) | `revoke` (164) | `renounce_revocation` (186) | `set_permissionless_claims` (194) |
|---|---|---|---|---|
| recipient | | | | |
| revoker | | | | |
| funder | | | | |
| anyone | | | | |
| the escrow itself | | | | |

**ERC-4626 escrow** (`contracts/VestingEscrow4626.vy`)

| Actor \ Function | `claim_principal` (246) | `claim_yield` (272) | `revoke` (289) | `renounce_revocation` (325) | `set_permissionless_claims` (333) |
|---|---|---|---|---|---|
| recipient | | | | | |
| revoker | | | | | |
| yield_recipient | | | | | |
| anyone | | | | | |

Key question for the permissionless paths: can a third party **trigger** only, or also **choose
the destination**?

Docs-vs-code disagreements:

-

## Pass 2 — Storage read/write table

| Function | Reads | Writes | Order notes |
|----------|-------|--------|-------------|
| `initialize` (58 / 71) | | | |
| `claim` (144) | | | |
| `revoke` (164) | | | |
| `renounce_revocation` (186) | | | |
| `set_permissionless_claims` (194) | | | |
| `claim_principal` (246) | | | |
| `claim_yield` (272) | | | |
| `revoke` 4626 (289) | | | |

Internal helpers to trace by hand (these hold the arithmetic):

`_vesting_end` (95 / 123) · `_total_vested_at` (104) · `_unclaimed` (118) ·
`_vested_principal_assets` (132) · `_remaining_principal_assets` (146) ·
`_claimable_principal_assets` (152) · `_split_principal_and_yield` (158) ·
`_payout_shares` (175) · `_preview_principal_claim` (195)

**Mutate-then-read check** — the Solvest bug class. Both `revoke` implementations set a
`disabled_at`-style sentinel and then compute an unvested amount. Which order? Does the
computation read the slot the write just changed?

-

Note the sentinel semantics: `disabled_at() == 0` means *active*, so consumers must fall back to
`end_time()`. Any helper that reads `disabled_at` without that fallback is suspect. Check each.

## Pass 3 — Money ledger

Standard escrow holds the token. The 4626 escrow holds **shares** while denominating principal in
**assets** — two units in one contract, so write the ledger separately for each.

| Path | Direction | Caller | Source/sink | Accounting moved |
|------|-----------|--------|-------------|------------------|
| factory funding | in | | | |
| `claim` | out | | | |
| `revoke` unvested transfer | out | | | |
| `claim_principal` | out | | | |
| `claim_yield` | out | | | |

Conservation equation, standard escrow:

```
```

Conservation equation, 4626 escrow (mind assets vs shares):

```
```

Docs warn that `locked()` is **not** the token balance and goes to zero after revocation even
while vested-unclaimed remains. So which quantity is the real solvency constraint? Write it:

-

Can anyone send tokens/shares **in** without touching accounting? What happens to them?

-

## Pass 4 — Timeline grid (predict BEFORE running)

Their documented curve gates a cliff over an already-running linear slope. **Re-derive it from
`_total_vested_at` yourself** and only then compare to the doc.

|  | active | revoked | irrevocable (revoker renounced / zero) |
|--|--------|---------|----------------------------------------|
| `t < start` | | | |
| `t == start` | | | |
| `start < t < start+cliff` | | | |
| `t == start+cliff` | | | |
| `start+cliff < t < end` | | | |
| `t == end` | | | |
| `t > end` | | | |

Edge cases this repo specifically allows — predict each:

| Case | Predicted behaviour | Actual |
|------|---------------------|--------|
| `vesting_start` in the past at deploy | | |
| `cliff_length == 0` | | |
| `cliff_length == vesting_duration` | | |
| `revoke` at exactly `end_time` | | |
| `revoke` twice | | |
| `renounce_revocation` then `revoke` | | |
| `claim` with `max_amount == 0` | | |
| `claim` after full vest, repeatedly | | |
| 4626: yield goes negative (vault loss) | | |
| 4626: `claim_yield` before any principal claim | | |

Predicted vs actual:

| Cell | Predicted | Actual | Who was wrong |
|------|-----------|--------|---------------|
| | | | me / contract |

## Pass 5 — Rounding and casting

The 4626 escrow is the interesting one: every asset↔share boundary rounds.

| Site | Direction | Who benefits | Dust goes where |
|------|-----------|--------------|-----------------|
| `_erc4626_funding_shares` (factory 130) | | | |
| `preview_erc4626_funding` (factory 147) | | | |
| `_split_principal_and_yield` (158) | | | |
| `_payout_shares` (175) | | | |
| `_preview_principal_claim` (195) | | | |

Central question: can rounding ever classify **principal** as **yield** (or vice versa), and
therefore route recipient funds to `yield_recipient`?

-

## Pass 6 — Their test suite

`tests/conftest.py` · `tests/helpers.py` · `tests/functional/` · `tests/integration/`

| Test | Why it cannot fail | Behaviour it locks in |
|------|--------------------|-----------------------|
| | | |

Where are their tests thickest, and which edge cell from Pass 4 has **no** test?

-

## Pass 7 — Invariants to encode

| # | Invariant | From pass | Encoded? | Result |
|---|-----------|-----------|----------|--------|
| I1 | | | | |
| I2 | | | | |
| I3 | | | | |
| I4 | | | | |

Harness note: port properties into `pytest` + Titanoboa. Your Foundry handler does not transfer;
the *properties* do.

## Pass 8 — Candidates

| # | What breaks | Who loses what | Intentional? | My severity |
|---|-------------|----------------|--------------|-------------|
| | | | | |

## Verdict

- [ ] Clean / nothing custom worth fuzzing
- [ ] Finding(s) → `findings/<date>-yearn-vesting-escrow-<id>/`
- [ ] **Immunefi/Sherlock scope checked before any public PoC**

What this target taught me:

-
