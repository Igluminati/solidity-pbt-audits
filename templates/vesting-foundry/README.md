# Vesting Foundry template

Drop this into a **private fork** of the target (or a workspace that vendors the target `src/`).

## Layout to create in the fork

```
test-fuzz/
  VestingHandler.sol    # random ops + ghosts
  VestingInvariants.t.sol
```

## Handler responsibilities

- Bound amounts, cliffs, durations, time warps
- Track ghosts: `mintedIn`, `released`, `refunded`
- `try/catch` on calls that may legitimately revert
- Restrict actors (beneficiary vs owner)

## Invariant test responsibilities

- Wire `targetContract(handler)`
- Assert checklist items as `invariant_*` functions
- Prefer fail-on-revert off for handlers; assert state, not “all calls succeed”

## Adaptation checklist

1. Point imports at the target’s vesting contract
2. Match function names (`createVestingSchedule` vs `create` vs …)
3. Match revoke/refund semantics to the project’s spec
4. If no revoke/modify, delete those handler ops
5. Run: `forge test --match-path test-fuzz/* -vv`

## Note

Do not commit mainnet private keys or `.env` with RPC URLs that embed secrets into this portfolio repo. Keep secrets in the private fork only.
