Raising this as a question rather than a bug report, because the fix is either a one-line documentation change or a breaking behaviour change, and which one it is depends on what you intended. Opening it separately from #107 for that reason.

### The behaviour

`_computeReleasableAmount` measures the linear ramp from the cliff rather than from `start`:

```solidity
uint256 timeFromStart = currentTime - vestingSchedule.cliff;
...
} else if (currentTime >= vestingSchedule.cliff + vestingSchedule.duration) {
    return vestingSchedule.amountTotal - vestingSchedule.released;
}
```

Since `cliff` is stored as the absolute timestamp `_start + _cliff`, a schedule effectively runs from `start + _cliff` to `start + _cliff + _duration`. The `_start` parameter only positions the cliff; it never anchors the ramp. Total lock-up is therefore `_cliff + _duration`, not `_duration`.

Using the parameters from your own test — 6-month cliff, 12-month duration, 1000 tokens, 1-second slice:

| time | releasable |
|---|---|
| `start + 6mo` (the cliff) | 0 |
| `start + 12mo` | 506.849315068493150684 |
| `start + 18mo` | 1000 |

So a grant described as "6-month cliff, 12-month duration" is about 50.7% vested at month 12 and completes at month 18.

### Why I think it may be unintentional

Under the implemented semantics, cliff length and ramp length are independent, so this constraint has no purpose:

```solidity
require(_duration >= _cliff, "TokenVesting: duration must be >= cliff");
```

It only means something if the cliff is meant to fall *inside* the vesting window — that is, the convention used by OpenZeppelin's `VestingWallet`, `dss-vest` and most other implementations, where the ramp runs `start → start + duration` and the cliff gates access to the portion already accrued. Under that reading, the schedule above would unlock roughly 493 tokens at the 6-month cliff and finish at month 12.

The NatSpec points the same way — `@param _duration duration in seconds of the period in which the tokens will vest` — whereas the period in which tokens actually vest is `_cliff + _duration`.

There's also a hint in `test/TokenVesting.js`, in "Should vest tokens correctly with a 6-months cliff and 12-months duration":

```js
// set time to the cliff (6 months)
await tokenVesting.setCurrentTime(baseTime + cliff);

// check that vested amount is equal to the total amount at the cliff
expect(await tokenVesting.computeReleasableAmount(vestingScheduleId)).to.be.equal(0);
```

The comment says "total amount" while the assertion expects `0`, which reads like the expectation was written first and then reconciled against observed behaviour. Most of the other tests use `cliff = 0`, where the two conventions coincide, so the difference isn't otherwise exercised.

### Why it seems worth settling

The repo has ~141 forks and is published as `erc20-token-vesting`, so anyone configuring a grant from the parameter names alone will schedule a longer lock-up than they intend and deliver nothing at the cliff. That's the kind of difference that surfaces as a dispute with a grantee rather than as a bug report.

### Possible resolutions

1. **Behaviour is intended.** Then a note in the README and the `_start`/`_cliff`/`_duration` NatSpec stating that vesting ends at `start + cliff + duration`, plus dropping or explaining the `_duration >= _cliff` requirement. I'm happy to open that PR.
2. **The conventional reading was intended.** Then `timeFromStart` should be measured from `start` with the cliff acting as a gate. That is breaking for anything already deployed, so it would want a major version and a migration note — again happy to help if you want to go that way.

Either way I'd rather you make the call than guess at it. For context, I found this while porting an invariant testing setup onto vesting implementations; the core accounting held up across 6,400 fuzzed calls, and this is the only substantive question it raised.
