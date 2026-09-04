# PR boilerplate

Paste, fill, delete the rest. Keep it under a screen.

---

## What

One sentence. What this PR changes.

## Why

What breaks today, and who it affects. State plainly whether it is exploitable.

## Fix

One or two sentences. If you chose between two approaches, say which and offer the other.

## Testing

Test names and the pass output. Note whether existing tests were affected.

---

# Filled example

## What

Removes the payable `receive()` and `fallback()` from `TokenVesting`.

## Why

Neither is used and no function moves ETH out of the contract, so any ETH sent
here is unrecoverable. Not exploitable: there is no attacker path, only
accidental loss.

## Fix

Removed both functions so accidental transfers revert instead of locking funds.
Happy to add an owner sweep instead if you would rather keep the contract
payable.

## Testing

Added `test/foundry/Regressions.t.sol`.

```
[PASS] testRejectsEther()
```

No existing test asserts the old behaviour.

---

# Rules

1. Draft locally. Read it. Then post.
2. One concern per PR. Split unrelated fixes.
3. Never claim severity you have not proven. "Not exploitable" is a strength,
   not a weakness.
4. Offer the alternative fix. The maintainer decides.
5. No essays. If it needs an essay, it needs an issue instead.
