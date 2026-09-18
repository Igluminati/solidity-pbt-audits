# Title

`revoke` cannot claw back unvested tokens if vested payout reverts

## Body

### Problem

`revoke` always calls `release` for the currently vested slice before it frees unvested accounting. If that transfer fails (blacklist, paused token, rejecting receiver), the whole `revoke` reverts. Unvested tokens stay reserved and the owner cannot `withdraw` them.

### Reproduction

```solidity
// after cliff, beneficiary blacklisted / cannot receive
vesting.createVestingSchedule(alice, start, 0, 1000, 1, true, 1000);
vm.warp(start + 400); // 400 vested, 600 unvested
token.setBlacklist(alice, true);

vesting.revoke(id); // reverts TRANSFER_FAILED
// schedule.revoked == false
// vestingSchedulesTotalAmount still 1000
// getWithdrawableAmount excludes the 600 forever while blacklist holds
```

```bash
forge test --match-test test_poc_revokeBrickedByBlacklist -vv
# PoC: findings/2026-09-18-token-vesting-revoke-clawback-dos/RevokeReleaseCouplingPoC.t.sol
```

### Fix

Free unvested and set `revoked` even when the vested transfer fails. Pay vested best-effort, or leave it for a later `release` pull.
