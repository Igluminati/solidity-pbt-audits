# Worksheet: <target>

Copy to `worksheets/<target>.md`. Fill by hand. Work with `docs/MANUAL_METHOD.md` open.

Rule: **your answer goes in the cell before you ask AI about that function.** Anything AI
proposed gets tagged `[AI-suggested]` and must be verified or deleted.

- **Repo / commit:**
- **Language / tooling:**
- **Reference impl it claims to follow (differential oracle):**
- **Date started:**

---

## Pass 0 — Claims before code

Docs read: `______`  ·  Implementation read yet? **no**

| # | Promise, in my own words | Source | Later verdict |
|---|--------------------------|--------|---------------|
| C1 | | | |
| C2 | | | |
| C3 | | | |
| C4 | | | |
| C5 | | | |

Things the docs are **silent** about (integrator ambiguity → finding candidates):

-
-

## Pass 1 — Authority matrix

Actor × function. Fill from code: allowed / denied / conditional-on-what.

| Actor \ Function | | | | |
|---|---|---|---|---|
| owner | | | | |
| recipient / beneficiary | | | | |
| manager / revoker | | | | |
| anyone | | | | |
| the contract itself | | | | |

Docs-vs-code disagreements:

-

## Pass 2 — Storage read/write table

| Function | Reads | Writes | Order notes |
|----------|-------|--------|-------------|
| | | | |
| | | | |
| | | | |

**Mutate-then-read check** — any function that reads a slot after writing it, where the read
wants the pre-write value?

-

## Pass 3 — Money ledger

| Path | Direction | Caller | Source/sink of funds | Accounting moved |
|------|-----------|--------|----------------------|------------------|
| | in / out | | | |
| | in / out | | | |

Conservation equation I expect to hold:

```
```

What could break it (donations, fee-on-transfer, rebasing, external funder, aggregate drift):

-

## Pass 4 — Timeline grid (predict BEFORE running)

|  | active | revoked | irrevocable / protected |
|--|--------|---------|-------------------------|
| `t < start` | | | |
| `t == start` | | | |
| `start < t < cliff` | | | |
| `t == cliff` | | | |
| `cliff < t < end` | | | |
| `t == end` | | | |
| `t > end` | | | |

Cliff semantics: **gate** an already-running slope, or **shift** the accrual start? Which do the
docs claim, and which does the code do?

Predicted vs actual after running:

| Cell | Predicted | Actual | Who was wrong |
|------|-----------|--------|---------------|
| | | | me / contract |

## Pass 5 — Rounding and casting

| Site | Division direction | Who benefits | Dust goes where |
|------|--------------------|--------------|-----------------|
| | | | |

Downcasts and whether reachable input can truncate:

-

## Pass 6 — Their test suite

Tautological tests found (expected value computed from the contract's own helper / post-state):

| Test | Why it cannot fail | Behaviour it locks in |
|------|--------------------|-----------------------|
| | | |

Where are their tests thickest? (look hardest there)

-

## Pass 7 — Invariants to encode

Derived from the cells above, not from a generic list.

| # | Invariant | From pass | Encoded? | Result |
|---|-----------|-----------|----------|--------|
| I1 | | | | |
| I2 | | | | |
| I3 | | | | |

Ghost variables needed (from Pass 3):

-

## Pass 8 — Candidates

| # | What breaks | Who loses what | Intentional? | My severity |
|---|-------------|----------------|--------------|-------------|
| | | | | |

## Verdict

- [ ] Clean / nothing custom worth fuzzing
- [ ] Finding(s) → `findings/<date>-<project>-<id>/`
- [ ] Disclosure path chosen (bounty in scope? → private report, no public PR)

What this target taught me (add to the pattern list in `docs/MANUAL_METHOD.md`):

-
