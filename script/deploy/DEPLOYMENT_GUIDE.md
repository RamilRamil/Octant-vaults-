# Deployment Guide for Octant Spark Strategy

This guide explains how to deploy the Octant Spark Strategy contracts for the Octant V2 protocol.

## Overview

The deployment scripts deploy the following contracts:

### Tokenized Strategy Implementation
1. **YieldDonatingTokenizedStrategy** - Base implementation for productive assets with discrete harvesting

### Factory Contracts
1. **SparkStrategyFactory** - Factory for deploying Spark yield donating strategies

### Vault System (Optional)
1. **MultistrategyVault** - Vault implementation for managing multiple strategies
2. **MultistrategyVaultFactory** - Factory for deploying vault instances

## Prerequisites

1. **Foundry/Forge**: Install from [getfoundry.sh](https://getfoundry.sh/)
2. **Private Key**: Have a funded account for deployment
3. **RPC URL**: Access to an Ethereum node (Infura, Alchemy, etc.)
4. **Environment Setup**: 
   - Set `PRIVATE_KEY` environment variable
   - Optionally set other parameters via environment variables

## Supported Chains

The deployment scripts support any EVM-compatible chain. Tested on:
- **Ethereum Mainnet** (chainId: 1)
- **Sepolia Testnet** (chainId: 11155111)
- Other networks can be configured in `foundry.toml`

## Deployment Process

### Method 1: Deploy All at Once (Recommended)

Deploy both YieldDonatingTokenizedStrategy and SparkStrategyFactory in one transaction:

```bash
# Set environment variables
export PRIVATE_KEY=0x...
export ETH_RPC_URL=https://eth-mainnet.alchemyapi.io/v2/YOUR_API_KEY

# Deploy
forge script script/deploy/DeployAllStrategiesAndFactories.s.sol \
  --rpc-url $ETH_RPC_URL \
  --broadcast \
  --verify
```

### Method 2: Deploy Step by Step

#### Step 1: Deploy YieldDonatingTokenizedStrategy

```bash
forge script script/deploy/DeployYieldDonatingStrategy.s.sol \
  --rpc-url $ETH_RPC_URL \
  --broadcast \
  --verify
```

#### Step 2: Deploy SparkStrategyFactory

```bash
forge script script/deploy/DeploySparkStrategyFactory.s.sol \
  --rpc-url $ETH_RPC_URL \
  --broadcast \
  --verify
```

#### Step 3: Deploy Individual SparkStrategy (Optional)

If you need a strategy instance right away:

```bash
# Set optional parameters
export DONATION_ADDRESS=0xde21F729137C5Af1b01d73aF1dC21eFfa2B8a0d6
export ENABLE_BURNING=false
export TOKENIZED_STRATEGY_ADDRESS=0x... # From step 1

forge script script/deploy/DeploySparkStrategy.s.sol \
  --rpc-url $ETH_RPC_URL \
  --broadcast \
  --verify
```

### Method 3: Deploy Vault System (Optional)

If you want to deploy vaults for managing multiple strategies:

#### Step 1: Deploy VaultFactory

```bash
# Optional environment variables
export VAULT_IMPL_ADDRESS=0x...  # If you have existing implementation
export FACTORY_NAME="Octant Vault Factory"
export GOVERNANCE_ADDRESS=0x...  # Defaults to deployer

forge script script/deploy/DeployVaultFactory.s.sol \
  --rpc-url $ETH_RPC_URL \
  --broadcast \
  --verify
```

#### Step 2: Deploy Vault

```bash
export FACTORY_ADDRESS=0x...  # From previous step
export ASSET_ADDRESS=0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48  # USDC
export VAULT_NAME="Octant USDC Vault"
export VAULT_SYMBOL="octUSDC"
export ROLE_MANAGER=0x...  # Address to manage vault roles
export PROFIT_MAX_UNLOCK_TIME=604800  # 7 days

forge script script/deploy/DeployVault.s.sol \
  --rpc-url $ETH_RPC_URL \
  --broadcast \
  --verify
```

## Deployment Addresses

All contracts are deployed deterministically using CREATE2, which means they will have the same address when deployed from the same deployer account.

### Deployment Salts
- **YieldDonatingTokenizedStrategy**: `keccak256("OCTANT_YIELD_DONATING_STRATEGY_V1")`
- **SparkStrategyFactory**: `keccak256("OCTANT_SPARK_STRATEGY_FACTORY_V1")`

### CREATE2 Factory
All scripts use Solidity's built-in `CREATE2` via the `salt` parameter in deployment.

## Deployment Order Summary

### Quick Start (Minimal Setup)
1. **DeployAllStrategiesAndFactories.s.sol** - Deploys everything needed for Spark Strategy
   - YieldDonatingTokenizedStrategy (implementation)
   - SparkStrategyFactory (factory)

### Full Setup (With Vaults)
1. **DeployAllStrategiesAndFactories.s.sol** - Deploy strategies and factories
2. **DeployVaultFactory.s.sol** - Deploy vault system
3. **DeployVault.s.sol** - Deploy individual vaults
4. Use SparkStrategyFactory to create strategy instances

## What Each Script Does

### DeployAllStrategiesAndFactories.s.sol
- Deploys `YieldDonatingTokenizedStrategy` with CREATE2 (deterministic address)
- Deploys `SparkStrategyFactory` with CREATE2 (deterministic address)
- Outputs both addresses for reference

### DeployYieldDonatingStrategy.s.sol
- Deploys only the `YieldDonatingTokenizedStrategy` implementation
- Verifies that constructor sets asset to `address(1)`
- Computes and logs expected CREATE2 address

### DeploySparkStrategyFactory.s.sol
- Deploys only the `SparkStrategyFactory`
- Factory can then be used to create multiple strategy instances

### DeploySparkStrategy.s.sol
- Deploys a complete `SparkStrategy` instance (not via factory)
- Optionally deploys `YieldDonatingTokenizedStrategy` if not provided
- Configures all strategy parameters (management, keeper, donation address, etc.)
- Best for one-off deployments or testing

### DeployVaultFactory.s.sol
- Deploys `MultistrategyVault` implementation (if not exists)
- Deploys `MultistrategyVaultFactory`
- Sets governance and factory name
- Outputs all addresses

### DeployVault.s.sol
- Uses existing `MultistrategyVaultFactory` to deploy vaults
- Supports single or multiple vault deployment
- Each vault is a minimal proxy (EIP-1167) to save gas
- Configures asset, role manager, and profit unlock parameters

