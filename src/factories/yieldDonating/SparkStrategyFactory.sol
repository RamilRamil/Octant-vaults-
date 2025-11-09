// SPDX-License-Identifier: AGPL-3.0-or-later
pragma solidity >=0.8.25;

import { BaseStrategyFactory } from "../BaseStrategyFactory.sol";
import { SparkStrategy } from "../../strategies/yieldDonating/SparkStrategy.sol";

/**
 * @title SparkStrategyFactory
 * @author Ramil Mustafin (https://github.com/RamilRamil)
 * @custom:security-contact security@golem.foundation
 * @notice Factory for deploying Spark Protocol yield donating strategies
 * @dev Inherits deterministic deployment from BaseStrategyFactory
 */
contract SparkStrategyFactory is BaseStrategyFactory {
    /// @notice Emitted when a new SparkStrategy is deployed
    /// @param deployer Address that deployed the strategy
    /// @param donationAddress Dragon router address that receives profit shares
    /// @param strategyAddress Deployed strategy address
    /// @param vaultTokenName Strategy share token name
    event StrategyDeploy(
        address indexed deployer,
        address indexed donationAddress,
        address indexed strategyAddress,
        string vaultTokenName
    );

    /**
     * @notice Deploys a new Spark strategy for the Yield Donating Vault
     * @dev Uses deterministic deployment based on strategy parameters to prevent duplicates
     * @param _sparkVault Address of the Spark savings vault (e.g., sUSDC)
     * @param _asset Address of the underlying asset (e.g., USDC)
     * @param _name Strategy share token name
     * @param _management Management address (can update params)
     * @param _keeper Keeper address (calls report)
     * @param _emergencyAdmin Emergency admin address
     * @param _donationAddress Dragon router address (receives profit shares)
     * @param _enableBurning True to enable burning shares during loss protection
     * @param _tokenizedStrategyAddress TokenizedStrategy implementation address
     * @return strategyAddress Deployed SparkStrategy address
     */
    function createStrategy(
        address _sparkVault,
        address _asset,
        string memory _name,
        address _management,
        address _keeper,
        address _emergencyAdmin,
        address _donationAddress,
        bool _enableBurning,
        address _tokenizedStrategyAddress
    ) external returns (address strategyAddress) {
        // Generate deterministic hash from all strategy parameters
        bytes32 parameterHash = keccak256(
            abi.encode(
                _sparkVault,
                _asset,
                _name,
                _management,
                _keeper,
                _emergencyAdmin,
                _donationAddress,
                _enableBurning,
                _tokenizedStrategyAddress
            )
        );

        bytes memory bytecode = abi.encodePacked(
            type(SparkStrategy).creationCode,
            abi.encode(
                _sparkVault,
                _asset,
                _name,
                _management,
                _keeper,
                _emergencyAdmin,
                _donationAddress,
                _enableBurning,
                _tokenizedStrategyAddress
            )
        );

        // Deploy using parameter hash to prevent duplicates
        strategyAddress = _deployStrategy(bytecode, parameterHash);

        emit StrategyDeploy(msg.sender, _donationAddress, strategyAddress, _name);

        // Record the deployment
        _recordStrategy(_name, _donationAddress, strategyAddress);
    }
}

