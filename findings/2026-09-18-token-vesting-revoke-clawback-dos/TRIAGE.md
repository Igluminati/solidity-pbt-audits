# Triage

- **Intentional?** Unlikely. Paying vested on revoke is intentional; bricking clawback when payout fails is not.
- **Already reported?** No matching open/closed issue on AbdelStark/token-vesting-contracts for revoke + transfer failure.
- **Career value:** Popular template (200+ stars, 140+ forks, npm). Merged PR preferred over issue-only.
- **OZ VestingWalletCliff:** No comparable new bug found (design acknowledged in v5.1 audit). Confidential vesting is experimental / already patched for known items.
- **Weaker OZ community note (not leading):** `ERC4626Fees` defaults fee recipient to `address(0)` and only skips `address(this)`; nonzero fees + default recipient DoS exit path. Placeholder by design; weaker than this revoke finding.
