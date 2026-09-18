# Getting started: first hunt

## 0. Portfolio repo (methodology)

```bash
cd ~/Desktop/solidity-pbt-audits
# already on GitHub: https://github.com/Igluminati/solidity-pbt-audits
```

## 1. Target fork (where you actually fuzz)

```bash
cd ~/Projects/solvest          # already forked → Igluminati/solvest
git submodule update --init --recursive
forge test
```

## 2. Scope (30–60 min)

Read `src/Vest.sol`, `MintVest.sol`, `TransferVest.sol`.  
Fill/update `targets/solvest.md` in the portfolio repo.

## 3. Port properties → Foundry invariants

On the **fork**, add e.g.:

```
test-fuzz/
  VestHandler.sol
  VestInvariants.t.sol
```

Handler randomizes: `create`, `warp`, `claim`, `revoke`, protect/restrict, `setReceiver`.  
Assert checklist items as `invariant_*` (see `checklists/VESTING.md`).

Copy ideas from your FVC `contracts/test-fuzz/VestingInvariants.t.sol` — same ghosts idea, different API.

## 4. Run the fuzzer

```bash
forge test --match-path 'test-fuzz/*' -vv
# longer campaigns:
forge test --match-path 'test-fuzz/*' --fuzz-runs 10000
```

## 5. When something breaks

1. Minimize the failing call sequence  
2. Write a structural unit test that pins it  
3. Severity + report using `findings/_template/`  
4. **Do not** open a public fix PR first if funds/bounty risk — follow `docs/DISCLOSURE.md`  
5. After disclosure/fix: publish writeup in `solidity-pbt-audits` and optionally PR upstream

## 6. What increases GitHub contributions

| Action | Counts? |
|--------|---------|
| Fork only | No |
| Commits on your fork / portfolio repo | Yes (your repos) |
| Merged PR / accepted issue upstream | Yes (on their repo) |

## Current first target

**solvest** — see `targets/solvest.md`
