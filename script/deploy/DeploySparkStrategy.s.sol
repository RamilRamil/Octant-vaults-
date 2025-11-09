// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.0;

import { Script, console } from "forge-std/Script.sol";
import { SparkStrategy } from "src/strategies/yieldDonating/SparkStrategy.sol";
import { YieldDonatingTokenizedStrategy } from "src/strategies/yieldDonating/YieldDonatingTokenizedStrategy.sol";

/**
 * @title Deploy Spark Strategy Script
 * @notice Deploys SparkStrategy for Octant Hackathon 2025
 * @dev Usage:
 *      forge script script/deploy/DeploySparkStrategy.s.sol --rpc-url $RPC_URL --broadcast
 */
contract DeploySparkStrategy is Script {
    // Ethereum Mainnet addresses
    address constant SPARK_SUSDC_VAULT = 0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE; // Spark sUSDC Vault
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48; // USDC token
    
    // Sepolia Testnet addresses (if needed)
    address constant USDC_SEPOLIA = 0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238; // USDC on Sepolia
    
    function run() external {
        // Get deployer from environment variable
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("=== Deploying Spark Strategy ===");
        console.log("Deployer:", deployer);
        console.log("Network:", block.chainid);
        
        // Configuration parameters
        address sparkVault;
        address asset;
        
        // Select addresses based on chain
        if (block.chainid == 1) {
            // Ethereum Mainnet
            sparkVault = SPARK_SUSDC_VAULT;
            asset = USDC;
            console.log("Network: Ethereum Mainnet");
        } else if (block.chainid == 11155111) {
            // Sepolia Testnet
            sparkVault = SPARK_SUSDC_VAULT; // Note: Update if Spark has testnet deployment
            asset = USDC_SEPOLIA;
            console.log("Network: Sepolia Testnet");
            console.log("WARNING: Spark vault might not exist on testnet!");
        } else {
            revert("Unsupported network");
        }
        
        // Strategy configuration
        string memory strategyName = "Octant Spark USDC Strategy";
        address management = deployer; // Can be changed later
        address keeper = deployer; // Can be changed later
        address emergencyAdmin = deployer; // Can be changed later
        
        // Donation configuration
        // Default donation address: 0xde21F729137C5Af1b01d73aF1dC21eFfa2B8a0d6
        address defaultDonationAddress = 0xde21F729137C5Af1b01d73aF1dC21eFfa2B8a0d6;
        address donationAddress = vm.envOr("DONATION_ADDRESS", defaultDonationAddress);
        bool enableBurning = vm.envOr("ENABLE_BURNING", false); // Loss protection
        
        // TokenizedStrategy implementation (must be deployed first)
        address tokenizedStrategyAddress = vm.envOr(
            "TOKENIZED_STRATEGY_ADDRESS",
            address(0)
        );
        
        console.log("\n=== Strategy Configuration ===");
        console.log("Spark Vault:", sparkVault);
        console.log("Asset (USDC):", asset);
        console.log("Strategy Name:", strategyName);
        console.log("Management:", management);
        console.log("Keeper:", keeper);
        console.log("Emergency Admin:", emergencyAdmin);
        console.log("Donation Address:", donationAddress);
        console.log("Enable Burning:", enableBurning);
        console.log("TokenizedStrategy:", tokenizedStrategyAddress);
        
        // Deploy TokenizedStrategy if not provided
        if (tokenizedStrategyAddress == address(0)) {
            console.log("\n=== Deploying YieldDonatingTokenizedStrategy ===");
            vm.startBroadcast(deployerPrivateKey);
            
            YieldDonatingTokenizedStrategy tokenizedStrategy = new YieldDonatingTokenizedStrategy();
            tokenizedStrategyAddress = address(tokenizedStrategy);
            
            console.log("YieldDonatingTokenizedStrategy deployed at:", tokenizedStrategyAddress);
            
            vm.stopBroadcast();
        }
        
        // Deploy SparkStrategy
        console.log("\n=== Deploying SparkStrategy ===");
        
        vm.startBroadcast(deployerPrivateKey);
        
        SparkStrategy strategy = new SparkStrategy(
            sparkVault,
            asset,
            strategyName,
            management,
            keeper,
            emergencyAdmin,
            donationAddress,
            enableBurning,
            tokenizedStrategyAddress
        );
        
        vm.stopBroadcast();
        
        // Log deployment info
        console.log("\n=== Deployment Successful! ===");
        console.log("SparkStrategy:", address(strategy));
        console.log("Asset (USDC):", asset);
        console.log("Spark Vault:", strategy.sparkVault());
        console.log("Available Deposit Limit:", strategy.availableDepositLimit(deployer));
        
        // Save deployment info
        console.log("\n=== Save These Addresses ===");
        console.log("export SPARK_STRATEGY=", vm.toString(address(strategy)));
        console.log("export TOKENIZED_STRATEGY=", vm.toString(tokenizedStrategyAddress));
        
        // Next steps
        console.log("\n=== Next Steps ===");
        console.log("1. Verify contract on Etherscan:");
        console.log("   forge verify-contract", vm.toString(address(strategy)), "src/strategies/yieldDonating/SparkStrategy.sol:SparkStrategy");
        console.log("\n2. Test deposit:");
        console.log("   Cast call to strategy.availableDepositLimit()");
        console.log("\n3. Configure keeper for automated harvests");
        console.log("\n4. Update management if needed using TokenizedStrategy.setManagement()");
    }
}

