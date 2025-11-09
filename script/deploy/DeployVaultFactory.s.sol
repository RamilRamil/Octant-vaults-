// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.25;

import { Script } from "forge-std/Script.sol";
import { MultistrategyVaultFactory } from "src/factories/MultistrategyVaultFactory.sol";
import { MultistrategyVault } from "src/core/MultistrategyVault.sol";
import { console } from "forge-std/console.sol";

/**
 * @title DeployVaultFactory
 * @author Ramil Mustafin (https://github.com/RamilRamil)
 * @notice Deployment script for MultistrategyVaultFactory
 * @dev Deploys vault implementation and factory
 * 
 * USAGE:
 * ```bash
 * # Deploy to local network
 * forge script script/deploy/DeployVaultFactory.s.sol --rpc-url localhost --broadcast
 * 
 * # Deploy to Sepolia testnet
 * forge script script/deploy/DeployVaultFactory.s.sol --rpc-url sepolia --broadcast --verify
 * 
 * # Deploy to Ethereum mainnet
 * forge script script/deploy/DeployVaultFactory.s.sol --rpc-url mainnet --broadcast --verify
 * ```
 * 
 * ENVIRONMENT VARIABLES:
 * - PRIVATE_KEY (required): Private key for deployment
 * - VAULT_IMPL_ADDRESS (optional): Existing vault implementation address
 * - FACTORY_NAME (optional): Name for the factory (default: "Octant Vault Factory")
 * - GOVERNANCE_ADDRESS (optional): Governance address (default: deployer)
 */
contract DeployVaultFactory is Script {
    MultistrategyVault vaultImplementation;
    MultistrategyVaultFactory vaultFactory;
    string factoryName;
    address governance;

    function run() public virtual {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("=== Deploying MultistrategyVaultFactory ===");
        console.log("Deployer:", deployer);
        console.log("Network:", block.chainid);
        console.log("Balance:", deployer.balance);

        vm.startBroadcast(deployerPrivateKey);
        deployVaultFactory(deployer);
        vm.stopBroadcast();

        _logDeploymentSummary();
    }

    function deployVaultFactory(address deployer) internal returns (address) {
        // Check if vault implementation is already deployed
        address vaultImplAddress = vm.envOr("VAULT_IMPL_ADDRESS", address(0));
        
        if (vaultImplAddress == address(0)) {
            console.log("\n1. Deploying MultistrategyVault implementation...");
            vaultImplementation = new MultistrategyVault();
            console.log("   Vault implementation deployed at:", address(vaultImplementation));
        } else {
            vaultImplementation = MultistrategyVault(payable(vaultImplAddress));
            console.log("\n1. Using existing Vault implementation at:", vaultImplAddress);
        }

        // Get factory name from environment or use default
        factoryName = vm.envOr("FACTORY_NAME", string("Octant Vault Factory"));
        console.log("\n2. Factory name:", factoryName);

        // Get governance address from environment or use deployer
        governance = vm.envOr("GOVERNANCE_ADDRESS", deployer);
        console.log("   Governance address:", governance);

        // Deploy VaultFactory
        console.log("\n3. Deploying MultistrategyVaultFactory...");
        vaultFactory = new MultistrategyVaultFactory(factoryName, address(vaultImplementation), governance);
        console.log("   VaultFactory deployed at:", address(vaultFactory));

        return address(vaultFactory);
    }

    function _logDeploymentSummary() internal view {
        console.log("\n=== DEPLOYMENT SUMMARY ===");
        console.log("Network Chain ID:", block.chainid);
        console.log("\nVault Implementation:");
        console.log("- MultistrategyVault:", address(vaultImplementation));
        console.log("\nFactory:");
        console.log("- MultistrategyVaultFactory:", address(vaultFactory));
        console.log("- Factory Name:", factoryName);
        console.log("- Governance:", governance);
        console.log("- API Version:", vaultFactory.API_VERSION());
        console.log("- Max Fee BPS:", vaultFactory.MAX_FEE_BPS());
        console.log("\n=== Next Steps ===");
        console.log("1. Save factory address:", address(vaultFactory));
        console.log("2. Use factory to deploy vaults via DeployVault.s.sol");
        console.log("3. Configure protocol fees if needed");
        console.log("========================\n");
    }
}
