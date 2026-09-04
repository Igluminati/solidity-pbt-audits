# Target shortlist — vesting class

Metadata verified 2026-09-04 via `gh api`. Re-check before starting: activity moves.

Pick by what you want out of the session, not by star count.

## Best for learning the manual method

Solidity + Foundry + small + custom math. You can hold the whole thing in your head.

| Repo | ★ / forks | Last push | Tooling | Why this one |
|------|-----------|-----------|---------|--------------|
| [ZeframLou/vested-erc20](https://github.com/ZeframLou/vested-erc20) | 241 / 21 | 2022-02-21 | Foundry, `src/` | Unusual design: a **wrapper ERC-20** that vests an underlying. Forces you to write invariants about wrapper supply vs underlying balance rather than copying your schedule checklist. Dead repo, so treat it as pure practice — a PR is unlikely to merge. |
| [daomaker/tokens-vesting-contract](https://github.com/daomaker/tokens-vesting-contract) | 14 / 15 | 2022-02-11 | Hardhat | Single `TokensVesting.sol`, classic create/release/revoke. Good second rep of the same checklist to see how much transfers. |

## Best contribution odds

Alive, real users, and a maintainer who answers.

| Repo | ★ / forks | Last push | Tooling | Why this one |
|------|-----------|-----------|---------|--------------|
| [AbdelStark/token-vesting-contracts](https://github.com/AbdelStark/token-vesting-contracts) | 203 / **141** | 2024-12-17 | Foundry + Hardhat, `SECURITY.md`, `audits/` | **141 forks** — this is the template people copy into production. A finding here propagates. Has prior audits, so easy bugs are gone; aim at the edges the audits skipped (re-grant accounting, cast boundaries). |
| [sablier-labs/evm-monorepo](https://github.com/sablier-labs/evm-monorepo) | 352 / 81 | 2026-08-01 | Foundry monorepo, `SECURITY.md` | Highest real-world signal in Solidity. **Scope down hard** — only the `lockup/` package, one contract. They also ship `AGENTS.md`/`CLAUDE.md`, so maintainers are AI-literate and will spot slop instantly. Bring a real PoC or don't open it. |
| [hedgey-finance/Locked_VestingTokenPlans](https://github.com/hedgey-finance/Locked_VestingTokenPlans) | 10 / 7 | 2025-02-11 | Hardhat, `audits/`, `technical documentation/` | Low stars but it is a **live token-unlock product**. Has written technical docs — which means Pass 0 has real material and doc-vs-code gaps are findable. |

## Hardest accounting (do these third)

| Repo | ★ / forks | Last push | Tooling | Why this one |
|------|-----------|-----------|---------|--------------|
| [maple-labs/revenue-distribution-token](https://github.com/maple-labs/revenue-distribution-token) | 175 / 32 | 2023-10-25 | Foundry, **ships `invariant-test.sh`** | They already invariant-test, so read *their* properties first and ask what they did **not** encode. Best repo here for levelling up property authoring; worst for a quick win. |
| [yearn/yearn-vesting-escrow](https://github.com/yearn/yearn-vesting-escrow) | 69 / 26 | 2026-07-24 | **Vyper 0.4.3** + Titanoboa | On mainnet, README says unaudited, Yearn pays via Immunefi/Sherlock. Highest expected value — but different language and toolchain, and money means **private disclosure, no public PR**. Worksheet ready: `worksheets/yearn-vesting-escrow.md`. |

## Parked

| Repo | Why not |
|------|---------|
| [MerlinEgalite/solvest](https://github.com/MerlinEgalite/solvest) | Practice target, already mined (revoke clawback). Fix is written locally; PR optional. |
| `RequestNetwork/RequestVesting` | **Archived.** |
| `Bonfida/token-vesting` | Solana / Rust — different stack. |
| Fresh 0★ `token-vesting` repos | Homework projects. No users, no merge value. |

## Selection filter

Before committing a session to a target, all of these should be true:

- [ ] There is **custom** schedule/revoke/accounting logic (not a thin OpenZeppelin wrapper)
- [ ] Someone would care if it broke (users, TVL, or many forks)
- [ ] There is a disclosure path (`SECURITY.md`, bounty program, or a responsive maintainer)
- [ ] You can read the whole in-scope surface in one sitting
- [ ] If a bounty covers it → you have checked scope **before** writing a public PoC

Fail two or more and it is practice, not a hunt. That is fine — just label it that way in the
target note so you don't confuse effort with progress.
