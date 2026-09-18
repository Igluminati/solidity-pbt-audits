// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";
import "../src/TimelockLibrary.sol";

/// PoC: balanceAtTime gates cliff on `currentTime` but accrues using `redemptionTime`.
/// If redemptionTime is past the cliff while currentTime is still before it (futureRevoke),
/// OR redemptionTime is before cliff while currentTime is after it (partialRedeem),
/// cliff semantics break.
contract CliffBugTest is Test {
    uint256 constant START = 1_000_000;
    uint256 constant CLIFF = START + 30 days;
    uint256 constant AMOUNT = 1_000e18;
    uint256 constant RATE = 10e18; // per period
    uint256 constant PERIOD = 1 days;

    function test_futureRevoke_duringCliff_shouldHonorFutureCliffCrossing() public pure {
        // Admin calls futureRevokePlans while still in cliff, with revokeTime AFTER cliff.
        // Intended (per NatSpec): revoke "effectively at" revokeTime → some tokens should count as vested.
        // Actual: cliffDate > currentTime short-circuits → ALL locked → beneficiary loses vested-by-revokeTime amount.
        uint256 now_ = START + 10 days; // still in cliff
        uint256 revokeTime = CLIFF + 10 days; // 10 days after cliff

        (uint256 unlocked, uint256 locked, ) = TimelockLibrary.balanceAtTime(
            START, CLIFF, AMOUNT, RATE, PERIOD, now_, revokeTime
        );

        // What accrual from start→revokeTime would be if cliff gated on redemptionTime:
        uint256 periods = (revokeTime - START) / PERIOD;
        uint256 expectedUnlocked = periods * RATE; // 40 days * 10e18/day = 400e18
        if (expectedUnlocked > AMOUNT) expectedUnlocked = AMOUNT;

        // BUG: library returns 0 unlocked because currentTime < cliff
        assertEq(unlocked, 0, "library treats all as locked during cliff regardless of future revokeTime");
        assertEq(locked, AMOUNT);

        // Demonstrate the intended semantics diverge:
        assertTrue(expectedUnlocked > 0, "sanity: post-cliff revokeTime should unlock something");
        assertTrue(unlocked != expectedUnlocked, "BUG CONFIRMED: future effective time ignored while in cliff");
    }

    function test_partialRedeem_preCliffTimestamp_afterCliffPassed_leaksAccrual() public pure {
        // After cliff has passed, beneficiary calls partialRedeemPlans with redemptionTime in (start, cliff).
        // Intended: nothing redeemable before cliff.
        // Actual: cliff check uses currentTime (past cliff), then accrues from start→redemptionTime → pre-cliff unlock!
        uint256 now_ = CLIFF + 1 days; // cliff passed
        uint256 redemptionTime = START + 15 days; // still BEFORE cliff

        (uint256 unlocked, , ) = TimelockLibrary.balanceAtTime(
            START, CLIFF, AMOUNT, RATE, PERIOD, now_, redemptionTime
        );

        uint256 periods = (redemptionTime - START) / PERIOD; // 15
        uint256 leaked = periods * RATE; // 150e18

        assertEq(unlocked, leaked, "BUG: pre-cliff redemptionTime unlocks tokens once wall-clock past cliff");
        assertTrue(unlocked > 0);
    }

    function test_normalRedeem_atNow_afterCliff_ok() public pure {
        uint256 now_ = CLIFF + 5 days;
        (uint256 unlocked, , ) = TimelockLibrary.balanceAtTime(
            START, CLIFF, AMOUNT, RATE, PERIOD, now_, now_
        );
        uint256 periods = (now_ - START) / PERIOD;
        assertEq(unlocked, periods * RATE);
    }
}
