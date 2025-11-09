// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.0;

import { BaseHealthCheck } from "src/strategies/periphery/BaseHealthCheck.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { IERC20 } from "@openzeppelin/contracts/interfaces/IERC20.sol";
import { IERC4626 } from "@openzeppelin/contracts/interfaces/IERC4626.sol";

/**
 * @title SparkStrategy
 * @author Ramil Mustafin (https://github.com/RamilRamil)
 * @notice Yield-donating strategy that earns yield from Spark Protocol savings vaults
 * @dev Deposits assets into Spark Protocol ERC-4626 vaults to earn yield, which is donated via
 *      BaseHealthCheck's profit minting mechanism
 *
 *      YIELD FLOW:
 *      1. Deposits assets into Spark savings vault (e.g., sUSDC, sDAI)
 *      2. Vault generates yield from Spark lending markets
 *      3. On report, profit is minted as shares to donation address (Dragon Router)
 *
 *      SPARK PROTOCOL:
 *      - Spark is a lending protocol fork of Aave v3 by MakerDAO
 *      - Savings vaults (sUSDC, sDAI) are ERC-4626 wrappers around Spark lending
 *      - sUSDC vault: 0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE (Mainnet)
 *      - sDAI vault: 0x83F20F44975D03b1b09e64809B757c47f942BEeA (Mainnet)
 *
 *      LOSS HANDLING:
 *      - Accepts 100% loss on withdrawals to prevent revert cascades
 *      - MultistrategyVault performs actual loss validation via updateDebt
 *
 * @custom:security Spark vault convertToAssets must be manipulation-resistant
 * @custom:example sUSDC Vault (4.50% APY): 0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE
 */
contract SparkStrategy is BaseHealthCheck {
    using SafeERC20 for IERC20;

    /// @notice Address of the Spark savings vault this strategy deposits into
    /// @dev Must implement IERC4626 and use the same asset as this strategy
    address public immutable sparkVault;

    /**
     * @notice Initializes the Spark strategy
     * @dev Validates asset matches Spark vault's asset and approves max allowance
     * @param _sparkVault Address of the Spark savings vault (e.g., sUSDC at 0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE)
     * @param _asset Address of the underlying asset (e.g., USDC at 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48)
     * @param _name Strategy display name (e.g., "Octant Spark USDC Strategy")
     * @param _management Address with management permissions
     * @param _keeper Address authorized to call report() and tend()
     * @param _emergencyAdmin Address authorized for emergency shutdown
     * @param _donationAddress Address receiving minted profit shares (Dragon Router)
     * @param _enableBurning True to enable loss protection via share burning
     * @param _tokenizedStrategyAddress Address of YieldDonatingTokenizedStrategy implementation contract
     */
    constructor(
        address _sparkVault,
        address _asset,
        string memory _name,
        address _management,
        address _keeper,
        address _emergencyAdmin,
        address _donationAddress,
        bool _enableBurning,
        address _tokenizedStrategyAddress
    )
        BaseHealthCheck(
            _asset,
            _name,
            _management,
            _keeper,
            _emergencyAdmin,
            _donationAddress,
            _enableBurning,
            _tokenizedStrategyAddress
        )
    {
        // Validate that the Spark vault uses the same asset as this strategy
        require(IERC4626(_sparkVault).asset() == _asset, "Asset mismatch with Spark vault");
        
        // Approve Spark vault to spend strategy's assets
        IERC20(_asset).forceApprove(_sparkVault, type(uint256).max);
        
        sparkVault = _sparkVault;
    }

    /**
     * @notice Returns maximum additional assets that can be deposited
     * @dev Queries Spark vault's maxDeposit and subtracts idle balance
     * @return limit Maximum additional deposit amount in asset base units
     */
    function availableDepositLimit(address /*_owner*/) public view override returns (uint256) {
        // Get max deposit limit from Spark vault
        uint256 vaultLimit = IERC4626(sparkVault).maxDeposit(address(this));
        
        // Subtract idle balance to get available capacity
        uint256 idleBalance = IERC20(asset).balanceOf(address(this));
        
        return vaultLimit > idleBalance ? vaultLimit - idleBalance : 0;
    }

    /**
     * @notice Returns maximum assets withdrawable without expected loss
     * @dev Sums idle balance and Spark vault's maxWithdraw
     * @return limit Maximum withdrawal amount in asset base units
     */
    function availableWithdrawLimit(address /*_owner*/) public view override returns (uint256) {
        return IERC20(asset).balanceOf(address(this)) + IERC4626(sparkVault).maxWithdraw(address(this));
    }

    /**
     * @dev Deposits idle assets into Spark savings vault
     * @param _amount Amount of assets to deploy in asset base units
     */
    function _deployFunds(uint256 _amount) internal override {
        // Deposit assets into Spark vault and receive shares (e.g., sUSDC)
        IERC4626(sparkVault).deposit(_amount, address(this));
    }

    /**
     * @dev Withdraws assets from Spark savings vault
     * @param _amount Amount of assets to withdraw in asset base units
     * @custom:security Accepts 100% loss to prevent revert cascades
     *                  MultistrategyVault enforces actual loss limits via updateDebt
     */
    function _freeFunds(uint256 _amount) internal override {
        // Withdraw assets from Spark vault by burning shares
        // Note: We use maxRedeem to handle cases where vault may have temporary illiquidity
        uint256 shares = IERC4626(sparkVault).balanceOf(address(this));
        uint256 maxRedeemable = IERC4626(sparkVault).maxRedeem(address(this));
        
        // Convert amount to shares needed
        uint256 sharesToRedeem = IERC4626(sparkVault).convertToShares(_amount);
        
        // Redeem minimum of requested shares and available shares
        if (sharesToRedeem > shares) sharesToRedeem = shares;
        if (sharesToRedeem > maxRedeemable) sharesToRedeem = maxRedeemable;
        
        if (sharesToRedeem > 0) {
            IERC4626(sparkVault).redeem(sharesToRedeem, address(this), address(this));
        }
    }

    /**
     * @dev Emergency withdrawal after strategy shutdown
     * @param _amount Amount of assets to withdraw in asset base units
     */
    function _emergencyWithdraw(uint256 _amount) internal override {
        _freeFunds(_amount);
    }

    /**
     * @dev Reports current total assets under management
     * @return _totalAssets Sum of Spark vault value and idle assets in asset base units
     */
    function _harvestAndReport() internal view override returns (uint256 _totalAssets) {
        // Get strategy's share balance in the Spark vault
        uint256 shares = IERC4626(sparkVault).balanceOf(address(this));
        
        // Convert shares to asset value
        uint256 vaultAssets = IERC4626(sparkVault).convertToAssets(shares);
        
        // Include idle funds held by the strategy
        uint256 idleAssets = IERC20(asset).balanceOf(address(this));
        
        // Total assets = deployed + idle
        _totalAssets = vaultAssets + idleAssets;
        
        return _totalAssets;
    }

    /**
     * @notice Returns the current share balance in Spark vault
     * @dev Useful for monitoring and debugging
     * @return Balance of Spark vault shares (e.g., sUSDC) held by this strategy
     */
    function balanceOfShares() external view returns (uint256) {
        return IERC4626(sparkVault).balanceOf(address(this));
    }

    /**
     * @notice Returns the current asset value of shares in Spark vault
     * @dev Useful for monitoring and debugging
     * @return Asset value of Spark vault shares held by this strategy
     */
    function balanceOfVaultAssets() external view returns (uint256) {
        uint256 shares = IERC4626(sparkVault).balanceOf(address(this));
        return IERC4626(sparkVault).convertToAssets(shares);
    }

    /**
     * @notice Returns the idle asset balance held by strategy
     * @dev Useful for monitoring and debugging
     * @return Asset balance not deployed to Spark vault
     */
    function balanceOfIdleAssets() external view returns (uint256) {
        return IERC20(asset).balanceOf(address(this));
    }
}

