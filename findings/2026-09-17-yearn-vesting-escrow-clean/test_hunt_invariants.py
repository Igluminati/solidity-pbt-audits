"""
Yearn vesting-escrow v0.4.0 hunt notes (local only; untracked).
Run from repo root:
  cd /home/steak/Projects/yearn-vesting-escrow
  ./.venv/bin/pytest /tmp/yearn-hunt/test_hunt_invariants.py -q
"""
from pathlib import Path
import warnings

import boa
import pytest
from hypothesis import given, settings, strategies as st, assume

CONTRACTS = Path("/home/steak/Projects/yearn-vesting-escrow/contracts")
ZERO = "0x0000000000000000000000000000000000000000"
SCALE = 10**18


@pytest.fixture(scope="module")
def setup():
    owner = boa.env.generate_address("owner")
    recipient = boa.env.generate_address("recipient")
    yield_r = boa.env.generate_address("yield_r")
    boa.env.set_balance(owner, 10**30)
    token = boa.load(CONTRACTS / "test/MockToken.vy", sender=owner)
    vault = boa.load(CONTRACTS / "test/MockERC4626.vy", token.address, sender=owner)
    factory = boa.load(
        CONTRACTS / "VestingEscrowFactory.vy",
        boa.load(CONTRACTS / "VestingEscrowSimple.vy", sender=owner).address,
        boa.load(CONTRACTS / "VestingEscrow4626.vy", sender=owner).address,
        sender=owner,
    )
    return owner, recipient, yield_r, token, vault, factory


def _at(name, addr):
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", UserWarning)
        return boa.load_partial(CONTRACTS / f"{name}.vy").at(addr)


@settings(deadline=None, max_examples=100)
@given(
    amount=st.integers(1, 10**18),
    duration=st.integers(2, 50_000),
    cliff=st.integers(0, 50_000),
    claim_bps=st.integers(0, 10_000),
    revoke_bps=st.integers(0, 9_999),
)
def test_simple_revoke_preserves_vested_and_empties_escrow(setup, amount, duration, cliff, claim_bps, revoke_bps):
    assume(cliff <= duration)
    owner, recipient, _, token, _, factory = setup
    start = boa.env.evm.patch.timestamp + 20
    token.mint(owner, amount, sender=owner)
    token.approve(factory.address, amount, sender=owner)
    addr = factory.deploy_vesting_contract(
        token.address, recipient, amount, duration, start, cliff, True, owner, sender=owner
    )
    esc = _at("VestingEscrowSimple", addr)

    # optional partial claim
    mid = start + duration // 3
    boa.env.time_travel(seconds=max(0, mid - boa.env.evm.patch.timestamp))
    c = esc.claimable() * claim_bps // 10_000
    if c:
        esc.claim(recipient, c, sender=recipient)

    t_rev = start + duration * revoke_bps // 10_000
    assume(t_rev < start + duration)
    if t_rev > boa.env.evm.patch.timestamp:
        boa.env.time_travel(seconds=t_rev - boa.env.evm.patch.timestamp)
    assume(boa.env.evm.patch.timestamp < start + duration)

    ts = boa.env.evm.patch.timestamp
    if ts < start + cliff:
        vested = 0
    else:
        vested = amount * (ts - start) // duration
    unvested = amount - vested
    claimed = esc.total_claimed()
    owner_before = token.balanceOf(owner)

    esc.revoke(owner, sender=owner)

    assert esc.disabled_at() == ts
    assert esc.revoker() == ZERO
    assert token.balanceOf(owner) - owner_before == unvested
    left = vested - claimed
    assert esc.claimable() == left
    assert token.balanceOf(addr) == left
    assert esc.locked() == 0
    if left:
        esc.claim(recipient, left, sender=recipient)
    assert token.balanceOf(addr) == 0


def test_permissionless_cannot_redirect(setup):
    owner, recipient, _, token, _, factory = setup
    other = boa.env.generate_address("other")
    amount = 10**18
    start = boa.env.evm.patch.timestamp + 20
    duration = 1000
    token.mint(owner, amount, sender=owner)
    token.approve(factory.address, amount, sender=owner)
    addr = factory.deploy_vesting_contract(
        token.address, recipient, amount, duration, start, 0, True, owner, sender=owner
    )
    esc = _at("VestingEscrowSimple", addr)
    boa.env.time_travel(seconds=duration // 2 + 20)
    with boa.reverts():
        esc.claim(other, 2**256 - 1, sender=owner)
    claimed = esc.claim(recipient, 2**256 - 1, sender=owner)
    assert claimed > 0
    assert token.balanceOf(other) == 0


def test_yield_claim_does_not_undercut_principal_reserve(setup):
    owner, recipient, yield_r, token, vault, factory = setup
    P = 10**18
    start = boa.env.evm.patch.timestamp + 20
    duration = 1000
    vault.mint(owner, P * 3, sender=owner)
    vault.approve(factory.address, P, sender=owner)
    addr = factory.deploy_erc4626_vesting(
        vault.address, recipient, P, P, duration, start, 0, True, owner, yield_r, sender=owner
    )
    esc = _at("VestingEscrow4626", addr)
    vault.set_assets_per_share(13 * SCALE // 10, sender=owner)
    y = esc.claim_yield(sender=owner)
    assert y > 0
    rem = esc.principal_assets() - esc.claimed_principal_assets()
    assert vault.convertToAssets(vault.balanceOf(addr)) >= rem


def test_disabled_at_computed_before_write_on_revoke(setup):
    """Solvest class: unvested must use block.timestamp, not a post-write disabled_at read."""
    owner, recipient, _, token, _, factory = setup
    amount = 10**18
    start = boa.env.evm.patch.timestamp + 20
    duration = 1000
    token.mint(owner, amount, sender=owner)
    token.approve(factory.address, amount, sender=owner)
    addr = factory.deploy_vesting_contract(
        token.address, recipient, amount, duration, start, 0, True, owner, sender=owner
    )
    esc = _at("VestingEscrowSimple", addr)
    assert esc.disabled_at() == 0
    boa.env.time_travel(seconds=duration // 2 + 20)
    ts = boa.env.evm.patch.timestamp
    vested = amount * (ts - start) // duration
    esc.revoke(owner, sender=owner)
    assert esc.disabled_at() == ts
    assert esc.claimable() == vested
