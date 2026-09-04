# Manual method: how to think about invariants

The fuzzer is not the auditor. You are.

Evidence from the first hunt: the Solvest invariant suite **passed**. The finding came from
reading `_revoke` by hand and asking "what does `total` mean now that `end` has already been
overwritten?" Fuzzing verifies properties you already authored. Authoring the right properties
is the scarce skill, and it is the one thing that must stay in your head.

This document is the manual pass. Work it with a worksheet open (`worksheets/_TEMPLATE.md`).

---

## The rule that keeps this yours

> **Write your answer in the worksheet before you ask the AI anything about that function.**

Then use AI to check, run, and disprove you. If the AI hands you the property first, you learned
nothing and you cannot defend the finding in a report or an interview.

Mark anything AI proposed as `[AI-suggested]` in the worksheet. Either verify it yourself and
rewrite it in your own words, or delete it. Never let an unverified suggestion silently become
your reasoning.

### Division of labour

| Task | Who |
|------|-----|
| Deciding which properties matter | **You** |
| Judging intended vs broken behaviour | **You** |
| Severity and impact call | **You** |
| Reading docs/code and forming the model | **You** |
| Fetching files, grep, dependency/version lookups | AI |
| Harness and handler boilerplate | AI |
| Running suites, longer fuzz campaigns | AI |
| Minimising a failing call sequence | AI |
| Formatting the report, diffing against a reference impl | AI |
| Explaining a language/EVM detail you then verify | AI |

---

## Pass 0 — Claims before code

Read only `README`, `docs/`, NatSpec. **No implementation yet.**

Write down, in your own words, every promise the contract makes. Each promise is a candidate
invariant. Number them; you will test them later.

Why first: once you have read the implementation, you will unconsciously adopt its behaviour as
the specification. The gap between *claim* and *code* is where findings live, and you can only
see the gap if you wrote the claim down before the code contaminated you.

Also note what the docs **don't** say. Silence about revoke semantics, rounding direction, or
who eats dust is where two integrators will disagree.

## Pass 1 — Authority matrix

Rows = actors (owner, recipient, manager/revoker, beneficiary, anyone, the contract itself).
Columns = every external/public function. Fill each cell from the **code** with allowed / denied
/ conditional.

Then diff the matrix against Pass 0. A cell where docs and code disagree is a finding candidate
before you have written a single test.

Watch for: role changes mid-life (`setReceiver`, ownership transfer), an actor who is also a
destination, and "permissionless" functions — check whether the caller can *redirect* value or
only *trigger* a fixed destination.

## Pass 2 — Storage read/write table

For each state-changing function, three columns: **reads**, **writes**, **order**.

Then ask the single question that found your first bug:

> Does this function read any storage slot *after* it wrote it, where the read expects the
> pre-write value?

Solvest: `vesting.end = castedEnd` then `_accrued(end, start, vesting.end, ...)`. The helper
compares `time >= end`, which the write had just made true, so it returned the full total.
dss-vest avoids this by copying `Award memory _award` first.

This class is invisible to a fuzzer unless you already suspected it, because the resulting state
is *self-consistent* — it just encodes the wrong economics.

## Pass 3 — Money ledger

Enumerate every path value enters and leaves. For each: who calls, what is the source of funds,
what accounting variable moves.

Write the conservation equation by hand, e.g.

```
tokens_in == balance + claimed_by_recipients + refunded_to_owner + authorized_emergency_out
```

Then ask what breaks it: can anyone transfer tokens **in** without touching accounting? Is the
obligation counter an aggregate that can drift from the sum of parts? Does the contract hold the
funds at all, or does it pull from a funder at claim time (then solvency is *someone else's*
balance and your invariant must say so).

## Pass 4 — Timeline grid, predicted by hand

Build a grid before running anything. Rows = ordered time points. Columns = lifecycle states.

|  | active | revoked | renounced / protected |
|--|--------|---------|-----------------------|
| `t < start` | | | |
| `t == start` | | | |
| `start < t < cliff` | | | |
| `t == cliff` | | | |
| `cliff < t < end` | | | |
| `t == end` | | | |
| `t > end` | | | |

Fill every cell with the claimable amount **you** expect, as a formula. Only then run a test that
prints the actual values.

- You predicted right → your model of the contract is sound; trust it in the next pass.
- You predicted wrong → either the contract is wrong or your model is. Resolve which. That
  investigation is the audit.

This predict-then-run loop is what builds calibration. Reading AI output builds nothing.

Cliff semantics deserve their own line: does the cliff **gate** an already-running linear slope
(lump unlock at cliff, Yearn/Solvest style), or does it **shift** the start of accrual? Both
exist in the wild. Assuming the wrong one is a real finding when the docs claim the other.

## Pass 5 — Rounding and casting

- Which direction does each integer division round, and does that favour the protocol or the user?
- Where does the dust accumulate, and can it be extracted?
- Every downcast (`uint48`, `uint128`) — can a reachable input truncate rather than revert?
- Share-based vesting (ERC-4626): every asset↔share conversion is a rounding boundary. Check
  that principal accounting cannot be made insolvent by rounding yield in the wrong direction.

## Pass 6 — Audit the existing test suite

Read their tests looking for **tautologies**: expected values computed by calling the contract's
own helper with post-state arguments. Those tests cannot fail, and they *lock in* whatever the
implementation does.

Solvest, verbatim:

```
uint256 expectedTotal = vest.getAccrued(vestingBefore.end, start, end, total);
```

With `oldEnd >= newEnd` this always returns `total`, so the suite asserted the bug as intended
behaviour. 57 green tests, bug shipped.

Heuristic: **a green suite is evidence about the authors' beliefs, not about correctness.** Where
their tests are thickest and most tautological, look hardest.

## Pass 7 — Now write the invariants and fuzz

Only now translate the worksheet into `invariant_*` functions and a handler. Ghost variables come
straight from your Pass 3 ledger. Structural unit tests come straight from Pass 4 cells you got
wrong or found ambiguous.

If the fuzzer finds nothing, that is not a clean bill of health. It means your properties held.
Go back to Pass 0 and ask which promise you never encoded.

## Pass 8 — Triage, in your own words

For each candidate: reproduce minimally, decide who loses what, decide whether it is intentional,
then pick severity yourself. If you cannot explain the impact in two sentences without the report
template in front of you, you do not understand it yet.

---

## Differential oracle

When a project says "improved version of X", **X is your specification**. Read X's equivalent
function by hand and diff the semantics, not the syntax.

Solvest → [Maker dss-vest](https://github.com/sky-ecosystem/dss-vest) `_yank`. That comparison is
what turned "this looks odd" into a defensible finding with an authority to cite.

Look for the oracle in: README lineage claims, the licence header, translation tables, and
`lib/` dependencies.

---

## Bug patterns worth memorising

Vesting-specific, ordered roughly by how often they actually appear:

1. **Mutate-then-read** — state written before a helper reads it (Solvest).
2. **Cliff gate vs cliff shift** — implementation disagrees with documented curve.
3. **`start` in the past** — allowed at creation, so a chunk unlocks instantly on day one.
4. **Revoke ordering** — does the beneficiary keep vested-but-unclaimed, or is it swept?
5. **Re-grant wipes history** — `modify`/`setTerms` resets a spent/claimed counter (FVC saw this).
6. **Aggregate drift** — total obligation counter diverges from the sum of live schedules.
7. **Balance vs obligation** — donated tokens, fee-on-transfer, or rebasing breaks a
   `balance == obligation` assumption; or the funder's balance, not the escrow's, is the real
   solvency constraint.
8. **Cast truncation** — reachable inputs silently downcast.
9. **View reverts on reachable state** — no funds lost, but the dashboard/integrator bricks.
10. **Permissionless claim redirect** — third party can trigger *and* choose the destination.
11. **Rounding dust extraction** — repeated small claims round in the claimant's favour.
12. **Cap/limit lowered below committed** — setter with no `>= alreadyCommitted` check (FVC's
    `setCap` finding).

Add to this list every time a hunt teaches you something. This file is the real asset in this
repo — the harnesses are disposable.

---

## Session shape that works

One target per sitting. Passes 0–2 by hand, no AI beyond fetching files (~45 min). Stop and
decide: is there custom logic worth fuzzing? If no, write the target note and walk away — a fast
"clean, nothing custom" is a successful session. If yes, Passes 3–6 by hand, then let AI build
the harness and run campaigns while you write the report.
