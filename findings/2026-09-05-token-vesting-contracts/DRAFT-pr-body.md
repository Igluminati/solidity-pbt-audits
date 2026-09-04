Three small, independent fixes to `TokenVesting`, each with a regression test. None of these is exploitable — there is no attacker path in any of them — so I'm raising it as a normal PR rather than through `SECURITY.md`. I have no exploitable findings to report privately.

I came to the contract while porting a property-based/invariant testing setup onto vesting implementations. The accounting held up well: an invariant campaign of 6,400 calls over `createVestingSchedule / release / revoke / withdraw` with random time warps could not break solvency (`vestingSchedulesTotalAmount <= balanceOf(this)`), aggregate reconciliation against the sum of live per-schedule obligations, `released <= amountTotal`, or overall token conservation. The items below are the peripheral ones.

### 1. ETH sent to the contract is unrecoverable

`receive()` and `fallback()` are both `payable`, but nothing in the contract reads `address(this).balance` or sends ETH — `withdraw` moves ERC20 only. Any ETH that arrives is permanently stuck.

I've removed both functions rather than adding a recovery path, since the contract has no use for ETH and removing them makes an accidental transfer revert instead of silently swallowing the funds. Happy to switch to an owner-only sweep instead if you'd prefer to keep the contract payable.

### 2. `computeReleasableAmount` reverts on revoked schedules

The external view carries `onlyIfVestingScheduleNotRevoked`, but the internal `_computeReleasableAmount` it wraps already handles that case:

```solidity
if ((currentTime < vestingSchedule.cliff) || vestingSchedule.revoked) {
    return 0;
}
```

So the modifier only converts a well-defined `0` into a revert. The practical cost is that anything iterating schedules — a dashboard, an indexer, a batch claim helper — starts reverting as soon as one schedule is revoked, even though the answer for that schedule is unambiguous. Removed the modifier so the external view agrees with the internal one.

### 3. `getLastVestingScheduleForHolder` underflows for a holder with no schedules

`holdersVestingCount[holder] - 1` panics under checked arithmetic when the count is `0`, so callers get an opaque `Panic(0x11)` instead of a named error. Added an explicit `require` with a message consistent with the rest of the contract.

### Testing

Added `test/foundry/Regressions.t.sol` covering all three, which also gives the Forge suite some real coverage — `test/foundry/TokenVesting.t.sol` currently holds a single empty `testCreateVestingSchedule()`.

```
[PASS] testComputeReleasableAmountReturnsZeroAfterRevoke()
[PASS] testGetLastVestingScheduleForHolderRevertsWhenNone()
[PASS] testGetLastVestingScheduleForHolderReturnsMostRecent()
[PASS] testRejectsEther()
```

No existing test asserts any of the three old behaviours, so nothing in the current suite should change; CI runs both Foundry and Hardhat here and will confirm.

Separately, I've opened an issue about the cliff/duration semantics, which is a behaviour question for you rather than something I should patch unilaterally.

If the invariant suite would be useful to you as a follow-up PR, I'm glad to contribute it.
