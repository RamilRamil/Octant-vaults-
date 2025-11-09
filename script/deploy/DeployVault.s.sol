// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.25;

import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";
import { MultistrategyVaultFactory } from "src/factories/MultistrategyVaultFactory.sol";
import { IMultistrategyVault } from "src/core/interfaces/IMultistrategyVault.sol";

/**
 * @title DeployVaults
 * @author Ramil Mustafin (https://github.com/RamilRamil)
 * @notice Deployment script for individual vaults using MultistrategyVaultFactory
 * @dev Supports single and multiple vault deployment
 * 
 * USAGE:
 * ```bash
 * # Deploy single vault
 * forge script script/deploy/DeployVault.s.sol --rpc-url <RPC_URL> --broadcast
 * 
 * # Deploy multiple vaults (2 vaults)
 * forge script script/deploy/DeployVault.s.sol:DeployVaults --sig "deployMultipleVaults(uint256)" 2 --rpc-url <RPC_URL> --broadcast
 * ```
 * 
 * ENVIRONMENT VARIABLES:
 * - PRIVATE_KEY (required): Private key for deployment
 * - FACTORY_ADDRESS (optional): MultistrategyVaultFactory address
 * - ASSET_ADDRESS (optional): Asset token address
 * - VAULT_NAME (optional): Vault name
 * - VAULT_SYMBOL (optional): Vault symbol
 * - ROLE_MANAGER (optional): Role manager address (default: deployer)
 * - PROFIT_MAX_UNLOCK_TIME (optional): Profit unlock time in seconds (default: 604800 = 7 days)
 */
contract DeployVaults is Script {
    MultistrategyVaultFactory vaultFactory;
    address public factoryAddress;

    // Vault parameters
    address public asset;
    string public vaultName;
    string public vaultSymbol;
    address public roleManager;
    uint256 public profitMaxUnlockTime;

    function run() public virtual {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("=== Deploying Vault ===");
        console.log("Deployer:", deployer);
        console.log("Network:", block.chainid);

        vm.startBroadcast(deployerPrivateKey);
        deployVault(deployer);
        vm.stopBroadcast();
    }

    function deployVault(address deployer) internal returns (address) {
        // Get factory address from environment
        factoryAddress = vm.envOr("FACTORY_ADDRESS", address(0));
        require(factoryAddress != address(0), "FACTORY_ADDRESS not set");
        
        vaultFactory = MultistrategyVaultFactory(factoryAddress);
        console.log("\nUsing VaultFactory at:", factoryAddress);

        // Check if factory is shutdown
        require(!vaultFactory.shutdown(), "VaultFactory is shutdown");

        // Get vault parameters from environment
        asset = vm.envAddress("ASSET_ADDRESS");
        vaultName = vm.envString("VAULT_NAME");
        vaultSymbol = vm.envString("VAULT_SYMBOL");
        roleManager = vm.envOr("ROLE_MANAGER", deployer);
        profitMaxUnlockTime = vm.envOr("PROFIT_MAX_UNLOCK_TIME", uint256(604800)); // 7 days default

        console.log("\nVault Configuration:");
        console.log("- Asset:", asset);
        console.log("- Name:", vaultName);
        console.log("- Symbol:", vaultSymbol);
        console.log("- Role Manager:", roleManager);
        console.log("- Profit Max Unlock Time:", profitMaxUnlockTime, "seconds");

        // Deploy vault through factory
        console.log("\nDeploying vault...");
        address vaultAddress = vaultFactory.deployNewVault(
            asset,
            vaultName,
            vaultSymbol,
            roleManager,
            profitMaxUnlockTime
        );

        console.log("\n=== Vault Deployed Successfully! ===");
        console.log("Vault address:", vaultAddress);

        // Verify vault
        _verifyVault(vaultAddress);

        return vaultAddress;
    }

    function _verifyVault(address vaultAddress) internal view {
        IMultistrategyVault vault = IMultistrategyVault(vaultAddress);
        
        console.log("\n=== Vault Verification ===");
        console.log("- API Version:", vault.apiVersion());
        console.log("- Asset matches:", vault.asset() == asset ? "YES" : "NO");
        console.log("- Role Manager matches:", vault.roleManager() == roleManager ? "YES" : "NO");
        console.log("- Profit Max Unlock Time matches:", vault.profitMaxUnlockTime() == profitMaxUnlockTime ? "YES" : "NO");
        console.log("========================\n");
    }

    function deployMultipleVaults(uint256 count) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("=== Deploying Multiple Vaults ===");
        console.log("Deployer:", deployer);
        console.log("Network:", block.chainid);
        console.log("Number of vaults:", count);

        vm.startBroadcast(deployerPrivateKey);

        // Get factory address
        factoryAddress = vm.envAddress("FACTORY_ADDRESS");
        vaultFactory = MultistrategyVaultFactory(factoryAddress);
        console.log("\nUsing VaultFactory at:", factoryAddress);

        // Check if factory is shutdown
        require(!vaultFactory.shutdown(), "VaultFactory is shutdown");

        // Get common parameters from environment
        roleManager = vm.envOr("ROLE_MANAGER", deployer);
        profitMaxUnlockTime = vm.envOr("PROFIT_MAX_UNLOCK_TIME", uint256(604800));

        console.log("\nCommon configuration:");
        console.log("- Role Manager:", roleManager);
        console.log("- Profit Max Unlock Time:", profitMaxUnlockTime, "seconds");

        // Deploy multiple vaults
        address[] memory deployedVaults = new address[](count);

        for (uint256 i = 0; i < count; i++) {
            console.log("\n--- Vault", i + 1, "---");
            
            // Get vault-specific parameters from environment with index suffix
            string memory assetKey = string.concat("ASSET_ADDRESS_", vm.toString(i + 1));
            string memory nameKey = string.concat("VAULT_NAME_", vm.toString(i + 1));
            string memory symbolKey = string.concat("VAULT_SYMBOL_", vm.toString(i + 1));

            asset = vm.envAddress(assetKey);
            vaultName = vm.envString(nameKey);
            vaultSymbol = vm.envString(symbolKey);

            console.log("Asset:", asset);
            console.log("Name:", vaultName);
            console.log("Symbol:", vaultSymbol);

            // Deploy vault through factory
            deployedVaults[i] = vaultFactory.deployNewVault(
                asset,
                vaultName,
                vaultSymbol,
                roleManager,
                profitMaxUnlockTime
            );

            console.log("Deployed at:", deployedVaults[i]);
        }

        vm.stopBroadcast();

        console.log("\n=== All Vaults Deployed Successfully! ===");
        for (uint256 i = 0; i < count; i++) {
            console.log("Vault", i + 1, ":", deployedVaults[i]);
        }
        console.log("========================\n");
    }
}
