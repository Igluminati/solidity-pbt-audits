# Hedgey PR draft: futureRevokePlans during cliff

## Title

`futureRevokePlans` during cliff ignores `revokeTime` and claws back the full escrow

## Body

When `TimelockLibrary.balanceAtTime` is called from `futureRevokePlans`, the cliff is gated on wall-clock `currentTime` while unlock math uses `redemptionTime` (`revokeTime`). If `block.timestamp < cliff` and `revokeTime > cliff`, the library treats the entire plan as locked, so `_revokePlan` sends 100% to the vesting admin and burns the NFT. That matches an immediate revoke, not "revoked effectively at `revokeTime`" (NatSpec).

Admin can already full-revoke via `revokePlans` during cliff. This only breaks deferred-revoke semantics.

### Reproduction

```solidity
// amount=1000e18, rate=10e18, period=1 days, cliff=start+30 days
vesting.createPlan(beneficiary, token, amount, start, cliff, rate, period, admin, false);
vm.warp(start + 10 days);                    // still in cliff
uint256 revokeTime = cliff + 10 days;         // after cliff
vm.prank(admin);
vesting.futureRevokePlans([1], revokeTime);
// admin token balance += 1000e18; ownerOf(1) reverts (burned)
// expected if deferred: admin ~= 600e18, plan remains with ~= 400e18
```

```bash
forge test -vv --match-contract FutureRevokeCliffE2E
# or, in the Hedgey clone:
npx hardhat test test/hunt/vestingHunt.js --config test/hunt/hardhat.hunt.config.js
# H1 = full sweep before cliff
# H1b = same revokeTime after cliff keeps a vested slice
```

### Fix

Gate start/cliff on `redemptionTime` (the as-of time), not `currentTime`:

```solidity
if (start > redemptionTime || cliffDate > redemptionTime || redemptionTime <= start)
```

Happy to switch to NatSpec + `require` instead if you prefer to keep the current gate.
