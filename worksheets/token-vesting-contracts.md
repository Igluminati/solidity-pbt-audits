# Worksheet — AbdelStark/token-vesting-contracts

Worked example of `docs/MANUAL_METHOD.md`, done end to end. Commit `7776245`.
Read this one to see the shape of a session; do the next target yourself before
reading its worksheet.

**Verdict: no exploitable vulnerability. Core accounting is sound. Five quality
defects, all Low or Informational.** Recording a clean core is a successful
session, not a failed one.

---

## Pass 0 — Claims, recorded before opening the code

The README is thin. Two real promises:

- **C1** "release its token balance gradually like a typical vesting scheme,
  with a cliff and vesting period"
- **C2** "The vesting schedules are optionally revocable by the owner"
- **C3** (context, not a claim) ships as npm `erc20-token-vesting`; 203 stars,
  141 forks. Whatever is in here propagates.

Silent on: what happens to unvested tokens on revoke, who may withdraw
uncommitted tokens, rounding direction, and — the one that mattered — whether
`duration` is measured from `start` or from the cliff.

Consequence for Pass 7: almost every property I write is going to be justified
by economic necessity rather than by documentation. That weakens every
"deviation" claim in advance, and it is exactly why the triage below lands
where it does.

## Pass 1 — Authority matrix

| Action | owner | beneficiary | anyone |
|---|---|---|---|
| `createVestingSchedule` | yes | no | no |
| `revoke` | yes, if `revocable` and not already revoked | no | no |
| `withdraw` | yes | no | no |
| `release` | yes, for any schedule | yes, own schedule | no |

Owner-triggered `release` pays `vestingSchedule.beneficiary`, never
`msg.sender`. That is a trigger, not a redirect, so it is fine. The distinction
is worth pausing on every time: a privileged actor who can *move someone else's
money to themselves* is a finding; one who can only *make the transfer happen
earlier* usually is not.

`withdraw` sends to `msg.sender` under `onlyOwner`, so `msg.sender == owner`.
The comment about a `WITHDRAWER_ROLE` is a leftover; behaviour is equivalent.

## Pass 2 — Storage read/write and mutate-then-read

This is the pass that caught the Solvest bug, so `revoke` got the closest read.
It does mutate then read:

```solidity
uint256 vestedAmount = _computeReleasableAmount(vestingSchedule);
if (vestedAmount > 0) release(vestingScheduleId, vestedAmount); // writes .released
uint256 unreleased = vestingSchedule.amountTotal - vestingSchedule.released;
vestingSchedulesTotalAmount -= unreleased;
```

`vestingSchedule` is a **storage** pointer, so the third line sees the
`released` that `release()` just increased. Here that is the correct value:
`unreleased` should be everything still owed after paying out the vested part.
Net effect on the aggregate is `vestedAmount + (total - released - vestedAmount)
= total - released`, which removes exactly the outstanding obligation. Correct.

Same shape as the Solvest bug, opposite outcome. The pattern is a place to look,
not a verdict.

`createVestingSchedule` reads `getWithdrawableAmount()` before it writes
`vestingSchedulesTotalAmount`. Right order.

## Pass 3 — Money ledger

`vestingSchedulesTotalAmount <= token.balanceOf(this)` at every mutator:

- create: guarded by `getWithdrawableAmount() >= _amount`, then total rises by
  the same amount. Preserved.
- release: total and balance both fall by `amount`. Preserved.
- revoke: total falls, balance falls by the auto-released part only. Preserved.
- withdraw: guarded, balance falls. Preserved.

Holds by hand, and Pass 7 could not break it either.

## Pass 4 — Timeline, predicted then run

Predicted from the code before running anything:

```
cliff  = _start + _cliff            (absolute timestamp)
vested = 0                                   for t <  cliff
vested = amountTotal * floorToSlice(t-cliff) / duration
                                             for cliff <= t < cliff + duration
vested = amountTotal                         for t >= cliff + duration
```

The ramp is measured from the **cliff**, and the end is **cliff + duration**.
`start` does nothing except position the cliff. So a "6 month cliff, 12 month
duration" grant runs 18 months and pays nothing at month 6.

Ran it, using their own test's numbers (`test/foundry/BehaviourPoC.t.sol`):

| t | observed | what the parameter names suggest |
|---|---|---|
| start + 6mo (the cliff) | 0 | ~493e18 (6/12 of the way through a 12mo vest) |
| start + 12mo ("end") | **506.849315068493150684e18** | 1000e18, fully vested |
| start + 18mo | 1000e18 | already done six months earlier |

Prediction matched exactly. See triage below for why this still is not a
vulnerability.

## Pass 5 — Rounding and casting

Everything is `uint256`; no casts to audit. Slice rounding floors
`timeFromStart` to a slice boundary before the division, so accrual is always
rounded **down** — in the contract's favour, which is the safe direction. No
`vestedAmount - released` underflow is reachable, because `vestedSeconds` is
monotone in `t`, so `vestedAmount` never decreases and `released` never exceeds
the `vestedAmount` observed when it was written.

`keccak256(abi.encodePacked(holder, index))` packs `address` + `uint256`, both
fixed width, so there is no ambiguous-encoding collision. A real bug class,
correctly avoided here.

## Pass 6 — Their test suite

The Foundry suite is one empty function:

```solidity
function testCreateVestingSchedule() public {}
```

All real coverage is the Hardhat/JS suite, and most of it uses `cliff = 0`,
which is precisely the configuration where the Pass 4 finding disappears.

The best artefact in the whole session is in
`test/TokenVesting.js`, in the test named *"Should vest tokens correctly with a
6-months cliff and 12-months duration"*:

```js
// set time to the cliff (6 months)
await tokenVesting.setCurrentTime(baseTime + cliff);

// check that vested amount is equal to the total amount at the cliff
expect(await tokenVesting.computeReleasableAmount(vestingScheduleId)).to.be.equal(0);
```

The comment says *total amount*; the assertion says `0`. Someone predicted a
value, got a different one, and edited the assertion to match the contract
while leaving the comment behind. That is the retrofitting reflex caught in the
act, preserved in the file. Two lines further down the same test defines
`endOfVesting = baseTime + cliff + duration` and calls it "18 months" — for a
schedule created with a 12-month `duration`.

Lesson: read the comments against the assertions. Where they disagree, the
comment is usually the author's real expectation and the assertion is what the
code made them accept.

## Pass 7 — Invariants and fuzzing

`test/foundry/VestingInvariants.t.sol`. 64 runs x 100 depth = **6,400 calls, 0
reverts**. Handler is the owner; tokens enter only by minting into the vesting
contract, so conservation is checkable and non-tautological.

| Invariant | Result |
|---|---|
| A — `vestingSchedulesTotalAmount <= balanceOf(vesting)` | pass |
| B — aggregate equals sum of live per-schedule obligations | pass |
| C — `released <= amountTotal` | pass |
| D — conservation across vesting + beneficiaries + owner | pass |
| E — nothing claimable before the cliff | pass |
| F — integrator views never revert on a reachable schedule | **fail** |

F broke on `fund -> createSchedule -> revoke`, shrunk from 17 calls to 3, which
is the same defect Pass 2 had already flagged by reading. The fuzzer confirmed
it rather than discovered it — the usual and healthy outcome when the reading
passes were done properly.

A through D holding across 6,400 calls is the real result here: the money
handling is correct.

---

## Triage

Gates from `docs/TRIAGE.md`.

### 1. `duration` is measured from the cliff, not from `start` — Low

- **G1 harness artifact?** No. Reproduced against the contract directly.
- **G2 invariant source?** Weak. Nothing states which convention applies.
- **G3 intent?** **Contradictory, and this decides it.** For the gate reading:
  `require(_duration >= _cliff)` is only meaningful if the cliff must land
  inside the vesting window, which is not true under the implemented semantics,
  where the two are independent axes; and the NatSpec calls `_duration` "the
  period in which the tokens will vest" when the actual period is
  `cliff + duration`. For the shift reading: their own test encodes
  `cliff + duration` and names it 18 months.
- **Attacker?** None. No one gains; the beneficiary is simply paid a slower
  schedule than the parameter names imply.

Not a vulnerability. It is an API-clarity defect with a real economic
consequence, multiplied by 141 forks and an npm package. Route as an issue plus
a NatSpec/README patch, and say plainly which convention the author intended.
Resisting the urge to write "beneficiaries receive 50% less than expected —
High" is the whole exercise.

### 2. ETH is permanently locked — Low

`receive()` and `fallback()` are both `payable`; nothing anywhere reads
`address(this).balance` or sends ETH. Confirmed: 1 ETH in, owner `withdraw()`
runs, 1 ETH still there. No attacker, user-error triggered, permanent.

Best fix is deletion of both functions — the contract has no use for ETH, and
removing them makes accidental sends revert instead of vanish. Small, obviously
correct diff.

### 3. `computeReleasableAmount` reverts on revoked schedules — Informational

The external view carries `onlyIfVestingScheduleNotRevoked`, but the internal
`_computeReleasableAmount` it wraps already returns `0` for revoked schedules.
The modifier is redundant and turns a well-defined `0` into a revert, breaking
dashboards and integrators that iterate schedules. Drop the modifier.

### 4. `getLastVestingScheduleForHolder` underflows — Informational

`holdersVestingCount[holder] - 1` panics for a holder with no schedules.

### 5. `_beneficiary` is never checked against zero — Informational

Owner-only misconfiguration, and solmate's `SafeTransferLib` will not stop the
transfer.

---

## What to reuse

- The two test files are the portable artefacts. The handler shape (owner-driven
  handler, single mint sink, ghost-tracked funding) drops onto any
  `createSchedule / release / revoke / withdraw` vesting contract with small
  edits.
- Pass 6 paid for itself here. Comment-versus-assertion disagreement is a
  cheap, high-yield signal and it is the first thing to grep for on the next
  target.
- Time spent: the reading passes found every one of the five defects. Pass 7
  confirmed one and proved the important negative — that the accounting is
  sound. Both halves are worth having.
