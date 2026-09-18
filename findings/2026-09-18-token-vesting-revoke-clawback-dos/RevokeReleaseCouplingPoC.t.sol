// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MockERC20} from "solmate/test/utils/mocks/MockERC20.sol";
import {TokenVesting} from "../src/TokenVesting.sol";

/// @notice USDC-style blacklist: transfers *to* a flagged address revert.
contract BlacklistToken is MockERC20 {
    mapping(address => bool) public blacklisted;

    constructor() MockERC20("BL", "BL", 18) {}

    function setBlacklist(address a, bool v) external {
        blacklisted[a] = v;
    }

    function transfer(address to, uint256 amount) public override returns (bool) {
        require(!blacklisted[to], "blacklisted");
        return super.transfer(to, amount);
    }

    function transferFrom(address from, address to, uint256 amount)
        public
        override
        returns (bool)
    {
        require(!blacklisted[to], "blacklisted");
        return super.transferFrom(from, to, amount);
    }
}

/// @dev PoC: after the cliff, a blacklisted (or otherwise non-payable) beneficiary
///      makes `revoke` revert, so unvested tokens cannot be clawed back.
///
/// Run from /tmp/tvc-hunt:
///   forge test --match-test test_poc_revokeBrickedByBlacklist -vv
contract RevokeReleaseCouplingPoC is Test {
    address internal constant ALICE = address(0xA11CE);

    function test_poc_revokeBrickedByBlacklist() public {
        BlacklistToken token = new BlacklistToken();
        TokenVesting vesting = new TokenVesting(address(token));
        token.mint(address(vesting), 1000e18);

        uint256 start = 1_000_000;
        vm.warp(start);
        vesting.createVestingSchedule(ALICE, start, 0, 1000, 1, true, 1000);
        bytes32 id = vesting.computeVestingScheduleIdForAddressAndIndex(ALICE, 0);

        // 40% vested, 60% still unvested
        vm.warp(start + 400);
        token.setBlacklist(ALICE, true);

        // release path fails (SafeTransferLib → TRANSFER_FAILED)
        vm.prank(ALICE);
        vm.expectRevert("TRANSFER_FAILED");
        vesting.release(id, 400);

        // revoke must auto-release vested first → same failure → no clawback
        vm.expectRevert("TRANSFER_FAILED");
        vesting.revoke(id);

        assertFalse(vesting.getVestingSchedule(id).revoked);
        assertEq(vesting.getVestingSchedulesTotalAmount(), 1000);
        // 600 unvested stay reserved forever while blacklist holds
        assertEq(vesting.getWithdrawableAmount(), 1000e18 - 1000);
    }

    function test_poc_durationOverflowBricksSchedule() public {
        MockERC20 token = new MockERC20("T", "T", 18);
        TokenVesting vesting = new TokenVesting(address(token));
        uint256 amount = 1000e18;
        token.mint(address(vesting), amount);

        uint256 start = 1_000_000;
        vm.warp(start);
        // cliff + duration overflows uint256 → _computeReleasableAmount panics
        uint256 duration = type(uint256).max - start + 1;
        vesting.createVestingSchedule(ALICE, start, 0, duration, 1, true, amount);
        bytes32 id = vesting.computeVestingScheduleIdForAddressAndIndex(ALICE, 0);

        try vesting.computeReleasableAmount(id) {
            assertTrue(false, "expected overflow");
        } catch {}
        try vesting.revoke(id) {
            assertTrue(false, "expected overflow");
        } catch {}

        assertEq(vesting.getVestingSchedulesTotalAmount(), amount);
    }
}
