// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {StdUtils} from "forge-std/StdUtils.sol";
import {Vm} from "forge-std/Vm.sol";
import {MockERC20} from "solmate/test/utils/mocks/MockERC20.sol";

import {TokenVesting} from "../../src/TokenVesting.sol";

/// @dev Drives TokenVesting as its owner. Does not inherit Test so forge-std
///      helpers are not picked up as fuzz targets.
contract VestingHandler is StdUtils {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    TokenVesting public immutable vesting;
    MockERC20 public immutable token;

    address public constant ALICE = address(0xA11CE);
    address public constant BOB = address(0xB0B);

    /// @dev Every token that has ever entered the vesting contract.
    uint256 public ghostFundedIn;

    constructor(TokenVesting vesting_, MockERC20 token_) {
        vesting = vesting_;
        token = token_;
    }

    function _actor(uint256 seed) internal pure returns (address) {
        return seed % 2 == 0 ? ALICE : BOB;
    }

    /// @dev Only way tokens enter the system, so conservation is checkable.
    function fund(uint256 amount) external {
        amount = bound(amount, 1e18, 1_000_000e18);
        token.mint(address(vesting), amount);
        ghostFundedIn += amount;
    }

    function createSchedule(uint256 seed) external {
        uint256 withdrawable = vesting.getWithdrawableAmount();
        if (withdrawable == 0) return;
        _create(_actor(seed), seed, bound(seed >> 8, 1, withdrawable));
    }

    function _create(address beneficiary, uint256 seed, uint256 amount) internal {
        uint256 duration = bound(seed >> 16, 1, 4 * 365 days);
        uint256 cliff = bound(seed >> 32, 0, duration); // contract requires duration >= cliff
        uint256 slice = bound(seed >> 48, 1, 30 days);
        uint256 start = block.timestamp + bound(seed >> 64, 0, 30 days);
        bool revocable = (seed & 1) == 0;

        try vesting.createVestingSchedule(beneficiary, start, cliff, duration, slice, revocable, amount) {}
        catch {}
    }

    function release(uint256 idSeed, uint256 amountSeed) external {
        uint256 n = vesting.getVestingSchedulesCount();
        if (n == 0) return;
        bytes32 id = vesting.getVestingIdAtIndex(idSeed % n);
        TokenVesting.VestingSchedule memory s = vesting.getVestingSchedule(id);
        if (s.revoked || s.beneficiary == address(0)) return;

        uint256 releasable;
        try vesting.computeReleasableAmount(id) returns (uint256 r) {
            releasable = r;
        } catch {
            return;
        }
        if (releasable == 0) return;

        vm.prank(s.beneficiary);
        try vesting.release(id, bound(amountSeed, 1, releasable)) {} catch {}
    }

    function revoke(uint256 idSeed) external {
        uint256 n = vesting.getVestingSchedulesCount();
        if (n == 0) return;
        try vesting.revoke(vesting.getVestingIdAtIndex(idSeed % n)) {} catch {}
    }

    function withdraw(uint256 amountSeed) external {
        uint256 withdrawable = vesting.getWithdrawableAmount();
        if (withdrawable == 0) return;
        try vesting.withdraw(bound(amountSeed, 1, withdrawable)) {} catch {}
    }

    function warp(uint256 secs) external {
        vm.warp(block.timestamp + bound(secs, 1 hours, 120 days));
    }
}

contract VestingInvariants is Test {
    MockERC20 internal token;
    TokenVesting internal vesting;
    VestingHandler internal handler;

    function setUp() public {
        token = new MockERC20("Test", "TST", 18);
        vesting = new TokenVesting(address(token));
        handler = new VestingHandler(vesting, token);
        vesting.transferOwnership(address(handler));

        vm.warp(365 days);
        targetContract(address(handler));
    }

    /// Obligations must never exceed what the contract actually holds.
    function invariant_A_solvency() public {
        assertLe(
            vesting.getVestingSchedulesTotalAmount(),
            token.balanceOf(address(vesting)),
            "aggregate obligation exceeds balance"
        );
    }

    /// The aggregate counter must equal the sum of live per-schedule obligations.
    function invariant_B_aggregateReconciles() public {
        uint256 sum;
        uint256 n = vesting.getVestingSchedulesCount();
        for (uint256 i = 0; i < n; i++) {
            TokenVesting.VestingSchedule memory s = vesting.getVestingSchedule(vesting.getVestingIdAtIndex(i));
            if (!s.revoked) sum += s.amountTotal - s.released;
        }
        assertEq(sum, vesting.getVestingSchedulesTotalAmount(), "aggregate does not match live obligations");
    }

    /// No schedule can pay out more than it promised.
    function invariant_C_releasedLeTotal() public {
        uint256 n = vesting.getVestingSchedulesCount();
        for (uint256 i = 0; i < n; i++) {
            TokenVesting.VestingSchedule memory s = vesting.getVestingSchedule(vesting.getVestingIdAtIndex(i));
            assertLe(s.released, s.amountTotal, "released exceeds amountTotal");
        }
    }

    /// Tokens are neither created nor destroyed: the vesting contract is the only mint sink.
    function invariant_D_conservation() public {
        uint256 held = token.balanceOf(address(vesting)) + token.balanceOf(handler.ALICE())
            + token.balanceOf(handler.BOB()) + token.balanceOf(address(handler));
        assertEq(held, handler.ghostFundedIn(), "tokens created or destroyed");
    }

    /// Nothing is claimable before the cliff timestamp.
    function invariant_E_nothingBeforeCliff() public {
        uint256 n = vesting.getVestingSchedulesCount();
        for (uint256 i = 0; i < n; i++) {
            bytes32 id = vesting.getVestingIdAtIndex(i);
            TokenVesting.VestingSchedule memory s = vesting.getVestingSchedule(id);
            if (s.revoked) continue; // view reverts on revoked; tracked separately
            if (block.timestamp < s.cliff) {
                assertEq(vesting.computeReleasableAmount(id), 0, "claimable before cliff");
            }
        }
    }

    /// Integrator-facing views must not revert on any reachable schedule.
    function invariant_F_viewsNeverRevert() public {
        uint256 n = vesting.getVestingSchedulesCount();
        for (uint256 i = 0; i < n; i++) {
            bytes32 id = vesting.getVestingIdAtIndex(i);
            try vesting.computeReleasableAmount(id) {}
            catch {
                revert("computeReleasableAmount reverted on a live schedule");
            }
        }
    }
}
