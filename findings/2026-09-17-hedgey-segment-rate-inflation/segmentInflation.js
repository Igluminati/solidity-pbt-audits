/**
 * Isolated PoC: TimelockLibrary.calculateSegmentRates can inflate unlock vs original schedule.
 * VestingPlans have no segment — this hits LockupPlans (same library).
 *
 * Run: npx hardhat test test/hunt/segmentInflation.js --config hardhat.hunt.config.js
 */
const { expect } = require('chai');
const { ethers } = require('hardhat');
const { time } = require('@nomicfoundation/hardhat-network-helpers');
const { BigNumber } = require('ethers');

const DAY = BigNumber.from(86400);
const E18 = (n) => ethers.utils.parseEther(String(n));

describe('PoC: segment unlock inflation (TimelockLibrary)', function () {
  it('segmented plans unlock more than unsegmented twin at same timestamp', async () => {
    const [admin, bene] = await ethers.getSigners();
    const Lock = await ethers.getContractFactory('TokenLockupPlans');
    const Token = await ethers.getContractFactory('Token');

    const amount = E18(1000);
    const rate = E18(17);
    const period = DAY;
    const warp = DAY.mul(45);

    // --- Control plan (unsegmented) ---
    const lockA = await Lock.deploy('A', 'A');
    const tokenA = await Token.deploy(E18(1_000_000_000), 'TA', 'TA');
    await tokenA.approve(lockA.address, ethers.constants.MaxUint256);
    const startA = BigNumber.from(await time.latest()).add(5);
    await time.increaseTo(startA);
    await lockA.createPlan(bene.address, tokenA.address, amount, startA, startA, rate, period);

    // --- Segmented twin (fresh deploy, same params) ---
    const lockB = await Lock.deploy('B', 'B');
    const tokenB = await Token.deploy(E18(1_000_000_000), 'TB', 'TB');
    await tokenB.approve(lockB.address, ethers.constants.MaxUint256);
    const startB = BigNumber.from(await time.latest()).add(5);
    await time.increaseTo(startB);
    await lockB.createPlan(bene.address, tokenB.address, amount, startB, startB, rate, period);

    // Segment 90% off → parent keeps 10%
    const segAmt = amount.mul(9).div(10);
    await lockB.connect(bene).segmentPlan(1, [segAmt]);

    const p1 = await lockB.plans(1);
    const p2 = await lockB.plans(2);
    console.log('original rate', rate.toString());
    console.log('plan1 amount/rate', p1.amount.toString(), p1.rate.toString());
    console.log('plan2 amount/rate', p2.amount.toString(), p2.rate.toString());
    console.log('rate sum', p1.rate.add(p2.rate).toString());

    // Warp both by the same duration from their starts
    await time.increase(warp);
    const t = await time.latest();

    const ctrl = await lockA.planBalanceOf(1, t, t);
    const b1 = await lockB.planBalanceOf(1, t, t);
    const b2 = await lockB.planBalanceOf(2, t, t);
    const segUnlocked = b1.balance.add(b2.balance);

    console.log('control unlocked', ctrl.balance.toString());
    console.log('segmented unlocked', segUnlocked.toString());
    console.log('extra', segUnlocked.sub(ctrl.balance).toString());

    // Concrete bug: segmented twin unlocks strictly more
    expect(segUnlocked).to.be.gt(ctrl.balance);
  });
});
