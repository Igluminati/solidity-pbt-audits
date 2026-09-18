// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "../src/contracts/VestingPlans/TokenVestingPlans.sol";

contract MockERC20 is ERC20 {
    constructor() ERC20("T", "T") {}
    function mint(address to, uint256 a) external { _mint(to, a); }
}

contract FutureRevokeCliffE2E is Test {
    TokenVestingPlans vesting;
    MockERC20 token;
    address admin = address(0xA11CE);
    address beneficiary = address(0xBEEF);

    uint256 start;
    uint256 cliff;
    uint256 constant AMOUNT = 1_000e18;
    uint256 constant RATE = 10e18;
    uint256 constant PERIOD = 1 days;

    function setUp() public {
        vesting = new TokenVestingPlans("V", "V");
        token = new MockERC20();
        token.mint(address(this), AMOUNT);
        token.approve(address(vesting), AMOUNT);
        start = block.timestamp;
        cliff = start + 30 days;
        uint256 planId = vesting.createPlan(
            beneficiary, address(token), AMOUNT, start, cliff, RATE, PERIOD, admin, false
        );
        assertEq(planId, 1);
    }

    function test_futureRevoke_duringCliff_rugsNoticePeriodVesting() public {
        // Advance only 10 days into cliff
        vm.warp(start + 10 days);
        uint256 revokeTime = cliff + 10 days; // effective date after cliff

        // Intended vested-by-revokeTime (if cliff gated on revokeTime):
        uint256 periods = (revokeTime - start) / PERIOD; // 40
        uint256 shouldKeep = periods * RATE; // 400e18 for beneficiary
        uint256 shouldRevoke = AMOUNT - shouldKeep; // 600e18 to admin

        uint256 adminBefore = token.balanceOf(admin);
        vm.prank(admin);
        uint256[] memory ids = new uint256[](1);
        ids[0] = 1;
        vesting.futureRevokePlans(ids, revokeTime);

        uint256 adminGot = token.balanceOf(admin) - adminBefore;

        // BUG: admin receives ALL tokens (as if immediate revoke in cliff)
        assertEq(adminGot, AMOUNT, "admin swept entire escrow");
        assertTrue(adminGot > shouldRevoke, "admin got more than notice-period revoke should allow");
        // plan burned (balance==0 path)
        vm.expectRevert();
        vesting.ownerOf(1);
    }
}
