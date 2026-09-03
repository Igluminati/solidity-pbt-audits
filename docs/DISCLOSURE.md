# Disclosure and ethics

This repo is for **defensive** research: finding bugs in open-source smart contracts and reporting them responsibly.

## Rules

1. **Do not exploit** live contracts (no draining, frontrunning fixes, or selling exploits).
2. **Do not publish** critical PoCs, step-by-step attack paths, or mainnet addresses tied to an unfixed critical issue.
3. Prefer official channels: Immunefi / HackenProof / Code4rena / Cantina / project `SECURITY.md` / security@ email.
4. Give maintainers reasonable time to patch before public writeup (common window: 30–90 days; follow the program’s rules when a bounty exists).
5. If there is a **bounty program**, follow it exactly — public PRs or tweets can void rewards and endanger users.

## What to put in this repo

| Safe to commit publicly | Keep private until disclosed/fixed |
|-------------------------|-------------------------------------|
| Pipeline, checklists, templates | Full critical PoC against live TVL |
| Anonymized / fixed findings | Target private keys, internal notes with exploit steps |
| Post-mortem after patch | “How to steal from X today” writeups |

Use a **private** branch, private fork, or local-only folder for active hunts if needed. Promote to public `findings/` after the project confirms disclosure or the issue is fixed.

## Finding severity (rough)

- **Critical** — direct theft or irreversible loss of principal
- **High** — permanent freeze of user funds, broken accounting with loss path
- **Medium** — conditional loss, serious DoS, privilege issues with limited blast radius
- **Low / Informational** — gas, clarity, best practice, defense-in-depth

## When you “fix”

Ship a patch **to the maintainers** (private or PR per their preference). Do not “fix in production” by deploying competing contracts or migrating user funds yourself.
