// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";

// Strategy implementations
import { YieldDonatingTokenizedStrategy } from "src/strategies/yieldDonating/YieldDonatingTokenizedStrategy.sol";

// Factory contracts
import { SparkStrategyFactory } from "src/factories/yieldDonating/SparkStrategyFactory.sol";

/**
 * @title DeployAllStrategiesAndFactories
 * @author Ramil Mustafin (https://github.com/RamilRamil)
 * @notice Deployment script for Octant V2 Spark Strategy contracts
 * @dev Deploys YieldDonatingTokenizedStrategy implementation and SparkStrategyFactory
 * 
 * USAGE:
 * ```bash
 * # Deploy to local network
 * forge script script/deploy/DeployAllStrategiesAndFactories.s.sol --rpc-url localhost --broadcast
 * 
 * # Deploy to Sepolia testnet
 * forge script script/deploy/DeployAllStrategiesAndFactories.s.sol --rpc-url sepolia --broadcast --verify
 * 
 * # Deploy to Ethereum mainnet
 * forge script script/deploy/DeployAllStrategiesAndFactories.s.sol --rpc-url mainnet --broadcast --verify
 * ```
 */
contract DeployAllStrategiesAndFactories is Script {
    // Deployment salts for deterministic addresses
    bytes32 public constant YIELD_DONATING_SALT = keccak256("OCTANT_YIELD_DONATING_STRATEGY_V1");
    bytes32 public constant SPARK_FACTORY_SALT = keccak256("OCTANT_SPARK_STRATEGY_FACTORY_V1");

    // Deployed addresses
    address public yieldDonatingStrategy;
    address public sparkFactory;

    function run() public {
        // Load private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("=== Deploying Octant Strategies and Factories ===");
        console.log("Deployer:", deployer);
        console.log("Network:", block.chainid);
        console.log("Balance:", deployer.balance);

        vm.startBroadcast(deployerPrivateKey);

        // Deploy YieldDonatingTokenizedStrategy
        console.log("\n1. Deploying YieldDonatingTokenizedStrategy...");
        YieldDonatingTokenizedStrategy strategy = new YieldDonatingTokenizedStrategy{ salt: YIELD_DONATING_SALT }();
        yieldDonatingStrategy = address(strategy);
        console.log("   YieldDonatingTokenizedStrategy deployed at:", yieldDonatingStrategy);

        // Deploy SparkStrategyFactory
        console.log("\n2. Deploying SparkStrategyFactory...");
        SparkStrategyFactory factory = new SparkStrategyFactory{ salt: SPARK_FACTORY_SALT }();
        sparkFactory = address(factory);
        console.log("   SparkStrategyFactory deployed at:", sparkFactory);

        vm.stopBroadcast();

        // Log deployment summary
        _logDeploymentSummary();
    }

    function _logDeploymentSummary() internal view {
        console.log("\n=== DEPLOYMENT SUMMARY ===");
        console.log("Network Chain ID:", block.chainid);
        console.log("\nTokenized Strategy Implementation:");
        console.log("- YieldDonatingTokenizedStrategy:", yieldDonatingStrategy);
        console.log("\nFactory Contracts:");
        console.log("- SparkStrategyFactory:", sparkFactory);
        console.log("\n=== Next Steps ===");
        console.log("1. Save these addresses for future reference");
        console.log("2. Use SparkStrategyFactory to deploy strategy instances");
        console.log("3. Verify contracts on block explorer if not done automatically");
        console.log("========================\n");
    }
}
