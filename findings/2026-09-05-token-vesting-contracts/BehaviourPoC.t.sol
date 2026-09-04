// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.19;

import {Test, stdError} from "forge-std/Test.sol";
import {MockERC20} from "solmate/test/utils/mocks/MockERC20.sol";
import {TokenVesting} from "../../src/TokenVesting.sol";

/// @dev Characterisation tests: each one records observed behaviour of the
///      current implementation, with the value a caller reading the NatSpec
///      would have predicted noted alongside.
contract BehaviourPoC is Test {
    MockERC20 internal token;
    TokenVesting internal vesting;

    address internal constant ALICE = address(0xA11CE);

    uint256 internal constant SIX_MONTHS = 15552000; // 180d, as in their own test
    uint256 internal constant TWELVE_MONTHS = 31536000; // 365d, as in their own test
    uint256 internal constant AMOUNT = 1000e18;

    function setUp() public {
        token = new MockERC20("Test", "TST", 18);
        vesting = new TokenVesting(address(token));
        token.mint(address(vesting), AMOUNT);
        vm.warp(1_000_000);
    }

    function _createSixMonthCliffTwelveMonthDuration() internal returns (bytes32 id, uint256 start) {
        start = block.timestamp;
        vesting.createVestingSchedule(ALICE, start, SIX_MONTHS, TWELVE_MONTHS, 1, true, AMOUNT);
        id = vesting.computeVestingScheduleIdForAddressAndIndex(ALICE, 0);
    }

    /// The stated schedule is "6 month cliff, 12 month duration". At the end of
    /// month 12 the beneficiary is only ~50% vested, and full vesting lands at
    /// month 18, because the linear ramp is measured from the cliff rather than
    /// from `start`.
    function test_durationIsMeasuredFromCliffNotStart() public {
        (bytes32 id, uint256 start) = _createSixMonthCliffTwelveMonthDuration();

        // At the cliff: a caller expecting the usual "cliff unlocks the elapsed
        // portion" convention would predict 1000 * 180/365 = 493e18.
        vm.warp(start + SIX_MONTHS);
        assertEq(vesting.computeReleasableAmount(id), 0, "at cliff");

        // At start + duration, i.e. the end of the stated 12-month vest.
        vm.warp(start + TWELVE_MONTHS);
        uint256 atStatedEnd = vesting.computeReleasableAmount(id);
        assertLt(atStatedEnd, AMOUNT, "not fully vested at start+duration");
        emit log_named_decimal_uint("vested at start+duration", atStatedEnd, 18);

        // Full vesting only at start + cliff + duration = month 18.
        vm.warp(start + SIX_MONTHS + TWELVE_MONTHS - 1);
        assertLt(vesting.computeReleasableAmount(id), AMOUNT, "still short one second before");
        vm.warp(start + SIX_MONTHS + TWELVE_MONTHS);
        assertEq(vesting.computeReleasableAmount(id), AMOUNT, "fully vested only at cliff+duration");
    }

    /// `computeReleasableAmount` carries `onlyIfVestingScheduleNotRevoked`, so it
    /// reverts for a revoked schedule instead of returning the 0 that the
    /// internal `_computeReleasableAmount` already produces for that case.
    function test_computeReleasableAmountRevertsAfterRevoke() public {
        (bytes32 id,) = _createSixMonthCliffTwelveMonthDuration();
        vesting.revoke(id);

        vm.expectRevert();
        vesting.computeReleasableAmount(id);

        // The internal path disagrees: the schedule is flagged revoked, for
        // which _computeReleasableAmount returns 0 rather than reverting.
        assertTrue(vesting.getVestingSchedule(id).revoked, "schedule is revoked");
    }

    /// A holder with no schedules underflows on `holdersVestingCount[holder] - 1`.
    function test_getLastVestingScheduleForHolderUnderflows() public {
        vm.expectRevert(stdError.arithmeticError);
        vesting.getLastVestingScheduleForHolder(address(0xDEAD));
    }

    /// The contract accepts ETH through both `receive` and `fallback` but
    /// exposes no path that moves ETH out, so any ETH sent is unrecoverable.
    function test_etherIsPermanentlyLocked() public {
        vm.deal(address(this), 1 ether);
        (bool ok,) = address(vesting).call{value: 1 ether}("");
        assertTrue(ok, "contract accepts ETH");
        assertEq(address(vesting).balance, 1 ether, "ETH sits in the contract");

        // withdraw() is the only owner-facing exit and it moves ERC20 only.
        vesting.withdraw(vesting.getWithdrawableAmount());
        assertEq(address(vesting).balance, 1 ether, "ETH still stuck after owner withdraw");
    }

    /// `_beneficiary` is never checked against the zero address.
    function test_scheduleCanBeCreatedForZeroAddress() public {
        vesting.createVestingSchedule(address(0), block.timestamp, 0, TWELVE_MONTHS, 1, true, AMOUNT);
        assertEq(vesting.getVestingSchedulesCountByBeneficiary(address(0)), 1, "zero-address schedule created");
    }
}
