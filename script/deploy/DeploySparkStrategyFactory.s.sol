// SPDX-License-Identifier: MIT
pragma solidity >=0.8.25;

import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";
import { SparkStrategyFactory } from "src/factories/yieldDonating/SparkStrategyFactory.sol";

/**
 * @title DeploySparkStrategyFactory
 * @author Ramil Mustafin (https://github.com/RamilRamil)
 * @notice Deployment script for SparkStrategyFactory
 * @dev This deploys the factory that can create SparkStrategy instances
 * 
 * USAGE:
 * ```bash
 * # Deploy to local network
 * forge script script/deploy/DeploySparkStrategyFactory.s.sol:DeploySparkStrategyFactory --rpc-url localhost --broadcast
 * 
 * # Deploy to Sepolia testnet
 * forge script script/deploy/DeploySparkStrategyFactory.s.sol:DeploySparkStrategyFactory --rpc-url sepolia --broadcast --verify
 * 
 * # Deploy to Ethereum mainnet
 * forge script script/deploy/DeploySparkStrategyFactory.s.sol:DeploySparkStrategyFactory --rpc-url mainnet --broadcast --verify
 * ```
 */
contract DeploySparkStrategyFactory is Script {
    // Salt for deterministic deployment
    bytes32 public constant DEPLOYMENT_SALT = keccak256("OCTANT_SPARK_STRATEGY_FACTORY_V1");

    function run() external returns (address) {
        // Load private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        // Begin deployment with the private key context
        vm.startBroadcast(deployerPrivateKey);

        console.log("Deployer address:", vm.addr(deployerPrivateKey));
        console.log("Deploying SparkStrategyFactory with CREATE2...");

        // Deploy the factory deterministically using create2
        SparkStrategyFactory factory = new SparkStrategyFactory{ salt: DEPLOYMENT_SALT }();
        address factoryAddress = address(factory);

        // Log deployment information
        console.log("SparkStrategyFactory deployed at:", factoryAddress);

        vm.stopBroadcast();

        return factoryAddress;
    }
}

