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

1. Read [docs/MANUAL_METHOD.md](docs/MANUAL_METHOD.md) — the manual reasoning passes; do these by hand
2. Read [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md), [docs/PIPELINE.md](docs/PIPELINE.md), [docs/DISCLOSURE.md](docs/DISCLOSURE.md)
3. Pick from [targets/SHORTLIST.md](targets/SHORTLIST.md), copy [worksheets/_TEMPLATE.md](worksheets/_TEMPLATE.md), fill it before writing tests
4. On a violation, run [docs/TRIAGE.md](docs/TRIAGE.md) with a copy of [findings/_template/TRIAGE.md](findings/_template/TRIAGE.md)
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
