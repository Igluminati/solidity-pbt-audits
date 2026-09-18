# Finding: revoke clawback DoS when vested payout fails

**Status:** `draft`

## Meta

- **Project:** AbdelStark / token-vesting-contracts (`erc20-token-vesting`)
- **Repo / commit:** https://github.com/AbdelStark/token-vesting-contracts @ `7776245a5b3edf18cb0ae73ca49d005004186d80`
- **Popularity:** ~203 stars, ~141 forks, npm `erc20-token-vesting`
- **Class:** vesting
- **Severity:** Medium (owner clawback DoS after cliff; unvested reserved forever while beneficiary cannot receive)
- **Date found:** 2026-09-18

## Summary

`revoke` always auto-calls `release` for currently vested tokens before freeing unvested accounting. If that transfer fails (USDC/USDT blacklist, paused token, rejecting receiver), the whole `revoke` reverts. Unvested tokens stay reserved in `vestingSchedulesTotalAmount` and cannot be withdrawn by the owner.

## Invariant violated

Revocation must always return unvested escrow to the grantor (or free it for `withdraw`), even when the vested slice cannot be paid out.

## Root cause

```solidity
uint256 vestedAmount = _computeReleasableAmount(vestingSchedule);
if (vestedAmount > 0) {
    release(vestingScheduleId, vestedAmount); // reverts => revoke aborts
}
uint256 unreleased = vestingSchedule.amountTotal - vestingSchedule.released;
vestingSchedulesTotalAmount = vestingSchedulesTotalAmount - unreleased;
vestingSchedule.revoked = true;
```

Clawback is coupled to a successful vested payout.

## Proof of concept

See `RevokeReleaseCouplingPoC.t.sol` (from `/tmp/tvc-hunt`):

```bash
cd /tmp/tvc-hunt && forge test --match-test test_poc_revokeBrickedByBlacklist -vv
```

After 40% vest with beneficiary blacklisted: `release` and `revoke` both revert `TRANSFER_FAILED`; schedule not revoked; full amount still reserved.

## Impact

Grantor cannot claw back unvested tokens once vesting has started and the beneficiary cannot receive transfers. Before cliff, revoke still works (no auto-release). Common with regulated/stablecoin blacklists.

## Recommended fix

Decouple clawback from payout: mark `revoked`, free unvested from `vestingSchedulesTotalAmount` first, then best-effort transfer vested (or leave vested as pull-only via `release`).

## Related (not this report)

Cliff+duration semantics (ramp from cliff so total lock is cliff+duration) already drafted separately under `2026-09-05-token-vesting-contracts`.
