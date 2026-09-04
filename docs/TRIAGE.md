# Triage: from invariant violation to finding

A red fuzz run is a **lead**, not a finding. This is the manual gate sequence that turns one into
the other, or kills it. Run it by hand, one sheet per candidate
(`findings/_template/TRIAGE.md`).

Order matters. Each gate is cheap and kills candidates that would waste the expensive gates
below it, and two of them are the gates people skip.

---

## The gates

```
counterexample from fuzz / manual read
        │
 G0  reproduce deterministically ──── can't ──────→ discard (flaky harness)
        │
 G1  is my HARNESS lying? ─────────── yes ────────→ fix harness, re-run
        │                                            (most common false positive)
 G2  is my INVARIANT implied by spec? no ─────────→ discard, correct the checklist
        │
 G3  minimise to smallest sequence ── can't ──────→ park, keep hunting
        │
 G4  precondition cost ───────────────────────────→ NOT a discard gate.
        │                                            record who must act + what
        │                                            config must hold. feeds severity.
        │
 G5  intended? (ranked evidence) ──── yes ────────→ document in target note,
        │                                            or report as spec/doc defect
        │
 G6  impact class + profitability ─── none ───────→ informational
        │
 G7  is the code DEPLOYED, and does
     live state meet the preconditions? no ───────→ library defect
        │                                            (real, lower urgency)
        │
 G8  severity, assigned by me
        │
 G9  route ──────────────────────────────────────→ bounty in scope? private report
                                                    else? public PR / issue
                                                    else? writeup only
```

Compared to the naive tree, the two changes that matter:

- **A harness-integrity gate before everything.** Your invariant can be correct and your
  counterexample still fake.
- **"Requires a privileged caller" is not a discard.** It is a severity input. The naive rule
  "unreachable without admin → discard" would have thrown away your Solvest finding, because
  `revoke` is `owner`-or-`manager` only. See the worked example below.

---

## G0 — Reproduce deterministically

Turn the fuzz sequence into a standalone test with hardcoded values and a fixed order. No
`bound`, no randomness, no reliance on a seed.

If it only fails under the fuzzer, you have a harness or state-pollution problem, not a bug.

## G1 — Is my harness lying?

The highest-volume source of false positives. Check every one:

| Check | Why it bites |
|-------|--------------|
| Does the handler hold privileges the real deployment wouldn't? | Your Solvest handler **is** the owner. Any "owner can do X" result is an artifact until you argue the real owner could too. |
| Are ghost variables accounted on every path, including reverts? | A `try/catch` that skips a ghost update silently breaks conservation invariants. |
| Are inputs bounded to reachable ranges? | Unbounded `total`/`duration` produce reverts or overflow states no deployment can create. |
| Is `vm.prank` scoped to exactly one call? | Leaked pranks attribute calls to the wrong actor. |
| Do actors overlap in a way the real system forbids? | e.g. recipient == revoker when the contract requires them distinct. |
| Are you asserting on a state the contract documents as invalid? | Uninitialised proxies, id `0`, revoked-then-reused slots. |

Rule: **before you believe a violation, try to reproduce it with the handler's privileges
removed.** If you can't, the finding is "privileged action does the wrong thing" — which is
still a finding, but a different one, and it changes the report.

## G2 — Is my invariant implied by the spec?

Cite the source. Ranked:

1. Explicit doc/README statement, or a claimed reference implementation it deviates from
2. NatSpec on the function
3. Economic necessity (solvency, conservation — these need no permission slip)
4. Your own intuition about how vesting "should" work

If your only source is (4), you may be auditing your preferences. Either find a stronger source
or downgrade the candidate to a question for the maintainer.

Link back to a numbered claim from Pass 0 of the worksheet. If you can't, that's a signal the
invariant was reverse-engineered from the code rather than the spec.

## G3 — Minimise

Smallest ordered sequence, concrete numbers, one assertion. This is what proves reachability and
what a maintainer will actually read. Ollie's PoC is four lines for a reason.

Minimisation is also where half of remaining false positives die: you discover the violation
needed two contradictory preconditions.

## G4 — Precondition cost (not a discard gate)

Record, don't judge yet:

| Dimension | Options |
|-----------|---------|
| Who must act | anyone / any user with a position / recipient / manager / owner / deployer |
| Trust of that role | EOA / multisig / timelock / DAO / unknown |
| Config required | default / non-default but documented / exotic |
| Token assumptions | standard ERC-20 / fee-on-transfer / rebasing / non-standard decimals |
| Cost to reach | gas only / capital at risk / must wait N time / needs a specific ordering |

The important distinction inside privileged paths:

- **Role does what it's allowed to do, and you don't like the centralisation** → informational.
- **Role does something *outside its intended scope*, or the mechanism does the opposite of what
  its name promises** → real finding, even though it's privileged.

Solvest is the second kind. A `manager` is authorised to *cancel*; the bug lets that same call
*accelerate to full payout*. That's privilege escalation inside the role.

## G5 — Intended behaviour?

Evidence standard, strongest first:

1. Docs state the behaviour explicitly
2. NatSpec states it
3. A **non-tautological** test asserts it
4. A code comment claims it
5. Nothing — you're inferring from the code

Two traps:

- **A tautological test is not evidence of intent.** Solvest's `testRevokeAfterCliffAndBeforeEnd`
  computed its expectation from the contract's own helper with post-state args, so it asserted
  whatever the code did. That's a test that documents a bug, not an intention.
- **"Improved version of X" makes X the spec.** A deviation from the claimed reference beats a
  code comment. Cite the reference.

If it genuinely is intended but contradicts the docs, that's still reportable — as a
documentation/spec defect, which integrators lose money to.

## G6 — Impact class and profitability

Name the class:

| Class | Meaning |
|-------|---------|
| Theft | attacker ends up with value that wasn't theirs |
| Mis-routing | value reaches the wrong legitimate party |
| Permanent freeze | value unrecoverable by anyone |
| Temporary freeze | recoverable, but blocked for a period |
| Accounting corruption | internal state diverges from reality; loss path may be indirect |
| DoS / griefing | attacker pays to deny service, no gain |
| Informational | no value or availability effect |

Then answer three things in one sentence each: **who loses, who gains, what does it cost the
actor.** If gain < cost, say so — an unprofitable attack is a lower severity, and claiming
otherwise is how reports get closed as invalid.

"Mis-routing" is the class people forget, and it's exactly where vesting bugs land: nobody
"steals," but the grantor loses claw-back rights they were promised.

## G7 — Deployment reality

Two separate questions:

1. **Is this code deployed?** Look for `deployments/`, addresses in the repo, a README
   deployment table, a published npm/pip package, forks in production.
2. **Does live on-chain state satisfy your preconditions?** A revoke bug is theoretical if every
   live instance has `revoker == address(0)`. Check with an RPC read before you claim impact.

Outcomes: deployed + preconditions met → urgent, bounty-shaped. Not deployed but widely copied →
**library defect**: real, worth a PR, low urgency. Neither → practice.

Never inflate severity by skipping this. Maintainers check it in thirty seconds and it destroys
your credibility for every later report.

## G8 — Severity, assigned by you

State it as a sentence, not a word: *"<class> affecting <party>, requiring <precondition>, on
<deployed/undeployed> code."* Then pick the label. If a bounty program covers the target, map to
**their** severity table, not a generic one — programs define impacts narrowly and pay against
their own list.

## G9 — Route

| Situation | Route |
|-----------|-------|
| Bounty program, asset in scope | Private report on the platform. **No public PR, no PoC in a public branch.** |
| `SECURITY.md` / security contact, no bounty | Private disclosure; offer the patch |
| Live funds, no response path | Established disclosure channels; do not publish a working exploit |
| OSS library, no bounty, not deployed | Public PR with fix + PoC (the Ollie shape) |
| Intended-but-undocumented | Issue or docs PR |
| Informational | Target note; batch into a writeup later |

Route is decided by G7 + scope, not by how excited you are.

---

## Worked example: Solvest revoke clawback

Running the real find through the gates, including where the earlier write-up was sloppy.

| Gate | Outcome |
|------|---------|
| G0 | Deterministic PoC: 365-day vest of 365e18, cliff 30d, revoke at cliff+100d. Passes standalone. |
| G1 | Handler **is** the owner — but irrelevant here, the PoC calls `revoke` directly as owner, which is the intended caller. No harness artifact. |
| G2 | Source is (1): README claims "improved version of dss-vest"; dss-vest `_yank` snapshots `Award memory` and computes `tot` from accrued under the **old** `fin`. Strong. |
| G3 | Minimal: `create` → `warp` → `revoke` → `claim`. Four calls. |
| G4 | Requires `owner`, or `manager` on a non-`protected` vesting. Config: default. Cost: gas only. |
| G5 | Not intended. Their only covering test is **tautological**, so it is not evidence of intent, and the dss-vest deviation outweighs it. |
| G6 | **Mis-routing.** Beneficiary gains the unvested remainder; the grantor/treasury loses its claw-back. Also: a `manager` authorised only to cancel can force full acceleration — privilege escalation in-role. Attacker cost: gas. |
| G7 | **No `deployments/` dir, no addresses in the repo.** Not deployed as far as the repo shows → library defect, not a live incident. |
| G8 | *Mis-routing of unvested principal affecting the grantor, requiring an owner or manager call, on undeployed library code.* → **Medium as a library defect; High if deployed with an untrusted manager.** Low urgency. |
| G9 | No bounty, no `SECURITY.md`, not deployed → **public PR with fix + PoC.** |

The earlier report asserted "Medium" without recording G4 or G7. The label survives, but the
reasoning didn't exist, and the strongest framing — *manager can accelerate instead of cancel* —
only appeared once G6 forced the who-gains/who-loses question. **That framing is the finding.**
Lead the PR with it.
