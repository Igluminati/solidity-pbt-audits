# Audit pipeline

Method proven on a live Solidity system (vesting + sale) that held real capital. Reuse the same lens on open-source GitHub targets.

## Stages

```
1. Select target
2. Scope read (30–60 min)
3. Port properties from checklist
4. Property-based / invariant fuzz
5. Structural / edge tests
6. Mutation (optional — harden the suite)
7. Triage → severity → disclose
8. Optional fix PR (only when appropriate)
9. Writeup (after disclosure / fix)
```

### 1. Select target

- Class first (start: **vesting**).
- Prefer: real users/TVL, recent commits, security contact or bounty, readable custom logic.
- Skip: abandoned mirrors, pure OZ wrappers with no custom math (unless you have a specific angle).

Search ideas: `TokenVesting`, `createVestingSchedule`, `releasableAmount`, `cliff`, `vesting` + Solidity.

### 2. Scope read

Map in a short note under `targets/<name>.md`:

- create / release / revoke / modify / emergency
- who holds tokens; who is owner
- upgradeability / proxies
- fee-on-transfer or rebasing token assumptions

Exit early if there is nothing to property-test.

### 3. Port properties

Copy the class checklist (e.g. `checklists/VESTING.md`). Rename to match the target’s API. Do not invent a new theory every repo — adapt the same solvency / time / access / conservation rules.

### 4. Property-based / invariant fuzz

Foundry `invariant_*` (or Echidna/Medusa):

- Handler: create → time-warp → release → revoke → modify
- Ghosts: minted in, released, refunded, outstanding obligation vs balance
- Fail = invariant false under random call sequences

### 5. Structural tests

When the fuzzer trips or something smells wrong, pin it:

- before cliff / at cliff / after duration
- `start` in the past
- modify after partial release
- revoke mid-cliff
- multiple schedules per beneficiary
- wrong caller on `release`
- create/modify that over-allocates vs balance

### 6. Mutation (optional)

Mutate the target (or a known-buggy copy) and confirm your suite would catch the bug. This improves **your harness**, not the first-pass hunt.

### 7. Triage

Full gate sequence: **[docs/TRIAGE.md](TRIAGE.md)** — reproduce, check the harness, validate the
invariant, minimise, price the preconditions, test intent, name the impact class, check whether
the code is deployed, then assign severity and route.

Two gates that are easy to skip and expensive to get wrong: **is my harness lying** (before
believing any violation), and **"requires a privileged caller" is a severity input, not a
discard**.

### 8. Fix on Git?

| Situation | Do you open a public fix PR? |
|-----------|------------------------------|
| Bug bounty (Immunefi, etc.) | **No** — private report first |
| Security email / contact | Private report; patch only if they ask |
| No bounty, active OSS, non-critical | Issue + optional PR after/with disclosure |
| Critical + live funds | Private disclosure; no public PoC race |

Default: **find → prove → disclose**. Fix PR is optional and secondary.

### 9. Git workflow (what actually counts)

```
upstream project
  → fork (private OK)              # fork ≠ contribution
  → clone; add harness in YOUR fork
  → commit PoC/tests on your fork  # counts on YOUR default branch
  → disclose privately if severe
  → open Issue and/or PR upstream when safe
  → if PR merges → contribution on THEIR repo
  → publish writeup here under findings/ when safe
```

Also commit methodology improvements to **this** repo — that builds a visible portfolio without leaking undisclosed bugs.

## Cadence suggestion

- 1 vesting target scoped per session
- Stop at “no custom logic” quickly
- One finding writeup quality > ten shallow forks
