# Solidity PBT Audits

Personal pipeline for auditing open-source Solidity with:

**property-based / invariant fuzzing → structural tests → mutation testing**

First target class: **token vesting**.

This is a research and portfolio repo. It is not affiliated with any protocol you audit unless a finding is publicly disclosed and credited.

## Why a separate repo?

| Home | Use |
|------|-----|
| **This repo** | Methodology, reusable checklists, Foundry templates, post-disclosure writeups |
| **Product repos** (e.g. FVC) | Production contracts and their own invariant suites |
| **Private forks of targets** | Scratch pads while hunting (fork alone ≠ GitHub contribution) |

Yes — a vulnerability / audit research repo can and should exist. Keep **live critical PoCs private** until disclosure is done; publish writeups after fix or coordinated release.

## Quick start

1. Read [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md) (first hunt walkthrough)
2. Read [docs/PIPELINE.md](docs/PIPELINE.md) and [docs/DISCLOSURE.md](docs/DISCLOSURE.md)
3. Use [checklists/VESTING.md](checklists/VESTING.md) on a target
4. Active Tier A target: [targets/yearn-vesting-escrow.md](targets/yearn-vesting-escrow.md) — fork [Igluminati/yearn-vesting-escrow](https://github.com/Igluminati/yearn-vesting-escrow)
5. Practice target: [targets/solvest.md](targets/solvest.md)
6. Log work under [findings/](findings/) (draft private; publish when safe)

## Repo layout

```
docs/           Pipeline + disclosure rules
checklists/     Reusable invariant lists by contract class
templates/      Foundry harness skeletons
targets/        Notes on repos under review (no secrets)
findings/       Reports (template + one folder per finding)
```

## Career note

- Forking does **not** increase your contribution graph.
- Merged upstream PRs, issues, and commits on *this* repo’s default branch do.
- Bounty payouts and public writeups matter more than green squares.
