# Triage sheet: <candidate>

One sheet per candidate. Fill by hand with `docs/TRIAGE.md` open. Survives all gates → write
`REPORT.md` in the same folder.

- **Target / commit:**
- **Invariant or observation that flagged it:**
- **Date:**

---

## G0 — Reproduce deterministically

- [ ] Standalone test, hardcoded values, fixed order, no randomness

Test name / path:

Fails without the fuzzer? **yes / no** → if no, **stop**, fix the harness.

## G1 — Is my harness lying?

| Check | Verdict |
|-------|---------|
| Handler holds privileges a real deployment wouldn't | |
| Ghost variables updated on every path incl. reverts | |
| Inputs bounded to reachable ranges | |
| `vm.prank` scoped to one call | |
| Actors overlap in a forbidden way | |
| Asserting on a documented-invalid state | |

Reproduced with handler privileges removed? **yes / no / n-a because the privileged caller is the
intended caller**

## G2 — Is my invariant implied by the spec?

Evidence level: **1 doc / 2 NatSpec / 3 economic necessity / 4 my intuition**

Exact source (quote or link):

Maps to worksheet claim **C__**. If it maps to nothing, why do I still believe it?

## G3 — Minimise

Smallest sequence:

```
1.
2.
3.
```

Concrete numbers, expected vs actual:

| | expected | actual |
|--|----------|--------|
| | | |

## G4 — Precondition cost

| Dimension | Value |
|-----------|-------|
| Who must act | |
| Trust level of that role | |
| Config required | |
| Token assumptions | |
| Cost to reach | |

Is the role acting **within** its intended scope, or **beyond** it?

## G5 — Intended?

Evidence for "intended": **1 docs / 2 NatSpec / 3 non-tautological test / 4 comment / 5 nothing**

Any covering test — is it tautological? (expectation computed from the contract's own helper)

Claimed reference implementation, and does this deviate from it?

Verdict: **not intended / intended-and-documented / intended-but-undocumented (→ spec defect)**

## G6 — Impact class and profitability

Class: **theft / mis-routing / permanent freeze / temporary freeze / accounting corruption /
DoS-griefing / informational**

- Who loses:
- Who gains:
- Cost to the actor:
- Profitable? **yes / no**

Strongest one-sentence framing of the bug:

## G7 — Deployment reality

- Deployed? evidence checked: `deployments/` · addresses in repo · README table · package registry · production forks
- Live state satisfies the preconditions? how verified:

Verdict: **live incident / library defect / practice only**

## G8 — Severity, in my words

> *<class> affecting <party>, requiring <precondition>, on <deployed/undeployed> code.*

Label: **critical / high / medium / low / informational**  ·  Urgency: **now / normal / low**

If a bounty covers this, which impact on **their** table does it map to?

## G9 — Route

- [ ] Private bounty report (asset confirmed in scope) — no public PoC
- [ ] Private disclosure via `SECURITY.md` / contact
- [ ] Public PR with fix + PoC
- [ ] Issue / docs PR
- [ ] Target note only

Reason for this route:

---

## Outcome

- [ ] Discarded at gate ___ — why:
- [ ] Informational
- [ ] Proceed → `REPORT.md`
