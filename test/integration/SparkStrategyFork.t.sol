// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import { Test } from "forge-std/Test.sol";
import { console } from "forge-std/console.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { SparkStrategy } from "src/strategies/yieldDonating/SparkStrategy.sol";
import { YieldDonatingTokenizedStrategy } from "src/strategies/yieldDonating/YieldDonatingTokenizedStrategy.sol";

/**
 * @title SparkStrategyForkTest
 * @notice Fork tests for SparkStrategy using real Mainnet contracts
 * @dev Run with: forge test --match-contract SparkStrategyForkTest --fork-url $MAINNET_RPC_URL -vvv
 */
contract SparkStrategyForkTest is Test {
    // Mainnet addresses
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant SPARK_VAULT = 0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE;
    address constant USDC_WHALE = 0x55FE002aefF02F77364de339a1292923A15844B8;
    address constant DONATION_ADDRESS = 0xde21F729137C5Af1b01d73aF1dC21eFfa2B8a0d6;

    // Contracts
    SparkStrategy public strategy;
    YieldDonatingTokenizedStrategy public tokenizedStrategy;
    IERC20 public usdc;

    // Test accounts
    address public alice;
    address public bob;
    address public management;
    address public keeper;

    // Test amounts
    uint256 constant INITIAL_BALANCE = 100_000e6; // 100k USDC
    uint256 constant DEPOSIT_AMOUNT = 10_000e6; // 10k USDC
    uint256 constant SMALL_DEPOSIT = 1_000e6; // 1k USDC

    function setUp() public {
        // Create test accounts
        alice = makeAddr("alice");
        bob = makeAddr("bob");
        management = makeAddr("management");
        keeper = makeAddr("keeper");

        // Set fork at specific block for consistency
        vm.createSelectFork(vm.envString("MAINNET_RPC_URL"));
        
        console.log("=== Fork Test Setup ===");
        console.log("Block number:", block.number);
        console.log("Chain ID:", block.chainid);

        // Deploy YieldDonatingTokenizedStrategy
        tokenizedStrategy = new YieldDonatingTokenizedStrategy();
        console.log("TokenizedStrategy deployed at:", address(tokenizedStrategy));

        // Deploy SparkStrategy
        strategy = new SparkStrategy(
            SPARK_VAULT,
            USDC,
            "Test Spark USDC Strategy",
            management,
            keeper,
            management, // emergencyAdmin
            DONATION_ADDRESS,
            false, // enableBurning
            address(tokenizedStrategy)
        );
        console.log("SparkStrategy deployed at:", address(strategy));

        usdc = IERC20(USDC);

        // Fund test accounts with USDC from whale
        vm.startPrank(USDC_WHALE);
        usdc.transfer(alice, INITIAL_BALANCE);
        usdc.transfer(bob, INITIAL_BALANCE);
        vm.stopPrank();

        console.log("Alice USDC balance:", usdc.balanceOf(alice));
        console.log("Bob USDC balance:", usdc.balanceOf(bob));
        console.log("======================\n");
    }

    /*//////////////////////////////////////////////////////////////
                            DEPOSIT TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Deposit() public {
        vm.startPrank(alice);
        
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        uint256 shares = strategy.deposit(DEPOSIT_AMOUNT, alice);
        
        vm.stopPrank();

        assertGt(shares, 0, "Should receive shares");
        assertEq(strategy.balanceOf(alice), shares, "Alice should have shares");
        assertEq(strategy.totalAssets(), DEPOSIT_AMOUNT, "Total assets should equal deposit");
        
        console.log("Deposited:", DEPOSIT_AMOUNT);
        console.log("Shares received:", shares);
    }

    function test_MultipleDeposits() public {
        // Alice deposits
        vm.startPrank(alice);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        uint256 aliceShares = strategy.deposit(DEPOSIT_AMOUNT, alice);
        vm.stopPrank();

        // Bob deposits
        vm.startPrank(bob);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        uint256 bobShares = strategy.deposit(DEPOSIT_AMOUNT, bob);
        vm.stopPrank();

        assertGt(aliceShares, 0, "Alice should have shares");
        assertGt(bobShares, 0, "Bob should have shares");
        assertEq(strategy.totalAssets(), DEPOSIT_AMOUNT * 2, "Total assets should equal both deposits");
        
        console.log("Alice shares:", aliceShares);
        console.log("Bob shares:", bobShares);
        console.log("Total assets:", strategy.totalAssets());
    }

    function test_DepositRevertsWithoutApproval() public {
        vm.startPrank(alice);
        
        vm.expectRevert();
        strategy.deposit(DEPOSIT_AMOUNT, alice);
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                           WITHDRAW TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Withdraw() public {
        // Setup: Alice deposits
        vm.startPrank(alice);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        strategy.deposit(DEPOSIT_AMOUNT, alice);
        
        uint256 balanceBefore = usdc.balanceOf(alice);
        
        // Withdraw half
        uint256 withdrawAmount = DEPOSIT_AMOUNT / 2;
        strategy.withdraw(withdrawAmount, alice, alice);
        
        vm.stopPrank();

        uint256 balanceAfter = usdc.balanceOf(alice);
        
        assertEq(balanceAfter - balanceBefore, withdrawAmount, "Should receive withdrawn amount");
        assertApproxEqRel(strategy.totalAssets(), DEPOSIT_AMOUNT - withdrawAmount, 0.01e18, "Total assets should decrease");
        
        console.log("Withdrawn:", withdrawAmount);
        console.log("Remaining assets:", strategy.totalAssets());
    }

    function test_WithdrawAll() public {
        // Setup: Alice deposits
        vm.startPrank(alice);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        uint256 shares = strategy.deposit(DEPOSIT_AMOUNT, alice);
        
        uint256 balanceBefore = usdc.balanceOf(alice);
        
        // Redeem all shares
        strategy.redeem(shares, alice, alice);
        
        vm.stopPrank();

        uint256 balanceAfter = usdc.balanceOf(alice);
        
        assertApproxEqRel(balanceAfter - balanceBefore, DEPOSIT_AMOUNT, 0.01e18, "Should receive approximately all deposit back");
        assertEq(strategy.balanceOf(alice), 0, "Alice should have no shares left");
        
        console.log("Redeemed shares:", shares);
        console.log("Received USDC:", balanceAfter - balanceBefore);
    }

    /*//////////////////////////////////////////////////////////////
                         YIELD GENERATION TESTS
    //////////////////////////////////////////////////////////////*/

    function test_YieldAccrual() public {
        // Alice deposits
        vm.startPrank(alice);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        strategy.deposit(DEPOSIT_AMOUNT, alice);
        vm.stopPrank();

        uint256 assetsBefore = strategy.totalAssets();
        console.log("Assets before time passage:", assetsBefore);

        // Simulate time passage (7 days)
        skip(7 days);
        vm.roll(block.number + 50400); // ~7 days of blocks

        // Trigger report to realize gains
        vm.prank(keeper);
        strategy.report();

        uint256 assetsAfter = strategy.totalAssets();
        console.log("Assets after time passage:", assetsAfter);

        // Assets should have increased (or at least stayed same)
        assertGe(assetsAfter, assetsBefore, "Assets should not decrease");
        
        if (assetsAfter > assetsBefore) {
            console.log("Yield generated:", assetsAfter - assetsBefore);
        }
    }

    function test_YieldDistribution() public {
        // Multiple users deposit
        vm.prank(alice);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        vm.prank(alice);
        uint256 aliceShares = strategy.deposit(DEPOSIT_AMOUNT, alice);

        vm.prank(bob);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        vm.prank(bob);
        uint256 bobShares = strategy.deposit(DEPOSIT_AMOUNT, bob);

        // Time passes
        skip(7 days);

        // Both should be able to withdraw proportionally
        vm.prank(alice);
        uint256 aliceAssets = strategy.redeem(aliceShares, alice, alice);
        
        vm.prank(bob);
        uint256 bobAssets = strategy.redeem(bobShares, bob, bob);

        // Should receive approximately equal amounts (since equal deposits)
        assertApproxEqRel(aliceAssets, bobAssets, 0.001e18, "Alice and Bob should receive similar amounts");
        
        console.log("Alice received:", aliceAssets);
        console.log("Bob received:", bobAssets);
    }

    /*//////////////////////////////////////////////////////////////
                          DONATION TESTS
    //////////////////////////////////////////////////////////////*/

    function test_DonationMechanism() public {
        // Setup: Deposit
        vm.startPrank(alice);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        strategy.deposit(DEPOSIT_AMOUNT, alice);
        vm.stopPrank();

        uint256 donationBalanceBefore = usdc.balanceOf(DONATION_ADDRESS);

        // Simulate yield generation
        skip(7 days);

        // Trigger report
        vm.prank(keeper);
        strategy.report();

        uint256 donationBalanceAfter = usdc.balanceOf(DONATION_ADDRESS);
        uint256 donated = donationBalanceAfter - donationBalanceBefore;

        console.log("Donation balance before:", donationBalanceBefore);
        console.log("Donation balance after:", donationBalanceAfter);
        console.log("Amount donated:", donated);

        // If yield was generated, donation should have occurred
        if (strategy.totalAssets() > DEPOSIT_AMOUNT) {
            assertGt(donated, 0, "Should have donated yield");
        }
    }

    /*//////////////////////////////////////////////////////////////
                         MANAGEMENT TESTS
    //////////////////////////////////////////////////////////////*/

    function test_OnlyManagementCanSetDonationAddress() public {
        address newDonationAddress = makeAddr("newDonation");

        vm.prank(alice);
        vm.expectRevert();
        strategy.setDonationAddress(newDonationAddress);

        vm.prank(management);
        strategy.setDonationAddress(newDonationAddress);

        assertEq(strategy.donationAddress(), newDonationAddress, "Donation address should be updated");
    }

    function test_OnlyKeeperCanReport() public {
        // Setup
        vm.prank(alice);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        vm.prank(alice);
        strategy.deposit(DEPOSIT_AMOUNT, alice);

        skip(1 days);

        // Alice cannot report
        vm.prank(alice);
        vm.expectRevert();
        strategy.report();

        // Keeper can report
        vm.prank(keeper);
        strategy.report();
    }

    /*//////////////////////////////////////////////////////////////
                         EMERGENCY TESTS
    //////////////////////////////////////////////////////////////*/

    function test_EmergencyWithdraw() public {
        // Setup
        vm.prank(alice);
        usdc.approve(address(strategy), DEPOSIT_AMOUNT);
        vm.prank(alice);
        strategy.deposit(DEPOSIT_AMOUNT, alice);

        // Emergency admin can trigger emergency withdraw
        vm.prank(management);
        strategy.emergencyWithdraw(DEPOSIT_AMOUNT / 2);

        // Strategy should have less in Spark
        assertLt(strategy.totalAssets(), DEPOSIT_AMOUNT, "Assets should be partially withdrawn");
        
        console.log("Assets after emergency withdraw:", strategy.totalAssets());
    }

    /*//////////////////////////////////////////////////////////////
                           STRESS TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_Deposit(uint256 amount) public {
        amount = bound(amount, 1e6, INITIAL_BALANCE); // 1 USDC to max balance

        vm.startPrank(alice);
        usdc.approve(address(strategy), amount);
        uint256 shares = strategy.deposit(amount, alice);
        vm.stopPrank();

        assertGt(shares, 0, "Should receive shares");
        assertApproxEqRel(strategy.totalAssets(), amount, 0.01e18, "Total assets should match deposit");
    }

    function testFuzz_DepositAndWithdraw(uint256 depositAmount, uint256 withdrawAmount) public {
        depositAmount = bound(depositAmount, 1e6, INITIAL_BALANCE);
        withdrawAmount = bound(withdrawAmount, 1e6, depositAmount);

        // Deposit
        vm.startPrank(alice);
        usdc.approve(address(strategy), depositAmount);
        strategy.deposit(depositAmount, alice);

        // Withdraw
        strategy.withdraw(withdrawAmount, alice, alice);
        vm.stopPrank();

        assertApproxEqRel(
            strategy.totalAssets(),
            depositAmount - withdrawAmount,
            0.01e18,
            "Remaining assets should be correct"
        );
    }

    /*//////////////////////////////////////////////////////////////
                            VIEW TESTS
    //////////////////////////////////////////////////////////////*/

    function test_ViewFunctions() public {
        assertEq(strategy.asset(), USDC, "Asset should be USDC");
        assertEq(strategy.sparkVault(), SPARK_VAULT, "Spark vault should be set");
        assertEq(strategy.donationAddress(), DONATION_ADDRESS, "Donation address should be set");
        assertEq(strategy.management(), management, "Management should be set");
        assertEq(strategy.keeper(), keeper, "Keeper should be set");

        console.log("All view functions return expected values");
    }

    function test_AvailableDepositLimit() public {
        uint256 limit = strategy.availableDepositLimit(alice);
        assertGt(limit, 0, "Should have deposit limit available");
        
        console.log("Available deposit limit:", limit);
    }

    /*//////////////////////////////////////////////////////////////
                            HELPERS
    //////////////////////////////////////////////////////////////*/

    function _dealUSDC(address to, uint256 amount) internal {
        deal(USDC, to, amount);
    }
}

