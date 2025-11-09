# 🚀 Spark Strategy - Быстрый старт

## 📝 Описание

**SparkStrategy** - это yield-donating стратегия для Octant Hackathon 2025, которая зарабатывает доходность через Spark Protocol savings vaults (sUSDC) и автоматически отправляет прибыль на Dragon Router для пожертвования в public goods.

### Ключевые характеристики

- ✅ **Простая интеграция** - всего 3 основные функции
- ✅ **Протестированный протокол** - Spark Protocol (форк Aave v3 от MakerDAO)
- ✅ **Стабильная доходность** - ~4.5% APY на USDC
- ✅ **Автоматический donation** - прибыль минтится как shares на Dragon Router
- ✅ **ERC-4626 стандарт** - полная совместимость

## 🏗️ Архитектура

```
User → MultistrategyVault → SparkStrategy → Spark sUSDC Vault
                                   ↓
                            Profit → Dragon Router → Public Goods
```

### Поток средств

1. **Deposit:** Пользователь депозитит USDC → стратегия депозитит в Spark sUSDC vault
2. **Earn:** Spark vault генерирует доходность через lending markets
3. **Report:** При вызове `report()` прибыль минтится как shares на Dragon Router
4. **Withdraw:** Пользователь забирает средства → стратегия выводит из Spark vault

## 📦 Установка и настройка

### Предварительные требования

```bash
# Установите Foundry если еще не установлен
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Клонируйте репозиторий
git clone <your-repo>
cd OctantHackathon
```

### Установка зависимостей

```bash
forge install
```

### Настройка .env

Создайте файл `.env` в корне проекта:

```bash
# Required
PRIVATE_KEY=0x...

# RPC URLs
ETH_RPC_URL=https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_KEY

# Optional (defaults to deployer if not set)
DONATION_ADDRESS=0x...  # Dragon Router address
ENABLE_BURNING=false    # Loss protection via share burning
TOKENIZED_STRATEGY_ADDRESS=0x...  # If already deployed

# Etherscan verification
ETHERSCAN_API_KEY=YOUR_KEY
```

## 🚀 Deployment

### 1. Deploy на тестнете (Sepolia)

```bash
# Load environment variables
source .env

# Deploy (simulation first)
forge script script/deploy/DeploySparkStrategy.s.sol \
    --rpc-url $SEPOLIA_RPC_URL

# Deploy for real
forge script script/deploy/DeploySparkStrategy.s.sol \
    --rpc-url $SEPOLIA_RPC_URL \
    --broadcast

# Verify on Etherscan
forge verify-contract <DEPLOYED_ADDRESS> \
    src/strategies/yieldDonating/SparkStrategy.sol:SparkStrategy \
    --chain sepolia \
    --constructor-args $(cast abi-encode "constructor(address,address,string,address,address,address,address,bool,address)" ...)
```

### 2. Deploy на Mainnet

⚠️ **ВАЖНО:** Перед деплоем на mainnet убедитесь, что:
- Код полностью протестирован
- Все параметры проверены
- Dragon Router address правильный
- У вас достаточно ETH для gas

```bash
# Deploy
forge script script/deploy/DeploySparkStrategy.s.sol \
    --rpc-url $ETH_RPC_URL \
    --broadcast \
    --verify

# Сохраните адрес контракта!
export SPARK_STRATEGY=0x...
```

## 🧪 Тестирование

### Создание тестов

Создайте файл `test/SparkStrategy.t.sol`:

```solidity
// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.0;

import "forge-std/Test.sol";
import { SparkStrategy } from "src/strategies/yieldDonating/SparkStrategy.sol";

contract SparkStrategyTest is Test {
    SparkStrategy public strategy;
    
    address constant SPARK_VAULT = 0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE;
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    
    function setUp() public {
        // Fork mainnet
        vm.createFork(vm.envString("ETH_RPC_URL"));
        
        // Deploy strategy
        // ... deployment code ...
    }
    
    function testDeposit() public {
        // Test deposit functionality
    }
    
    function testWithdraw() public {
        // Test withdraw functionality
    }
    
    function testHarvest() public {
        // Test harvest and donation
    }
}
```

### Запуск тестов

```bash
# Run tests with mainnet fork
forge test --fork-url $ETH_RPC_URL -vvv

# Run specific test
forge test --match-test testDeposit -vvv

# Check gas usage
forge test --gas-report
```

## 📊 Мониторинг

### Проверка состояния стратегии

```bash
# Get total assets
cast call $SPARK_STRATEGY "totalAssets()(uint256)" --rpc-url $ETH_RPC_URL

# Get share balance in Spark vault
cast call $SPARK_STRATEGY "balanceOfShares()(uint256)" --rpc-url $ETH_RPC_URL

# Get vault asset value
cast call $SPARK_STRATEGY "balanceOfVaultAssets()(uint256)" --rpc-url $ETH_RPC_URL

# Get idle assets
cast call $SPARK_STRATEGY "balanceOfIdleAssets()(uint256)" --rpc-url $ETH_RPC_URL

# Get available deposit limit
cast call $SPARK_STRATEGY "availableDepositLimit(address)(uint256)" $YOUR_ADDRESS --rpc-url $ETH_RPC_URL
```

### Вызов функций управления

```bash
# Call report (keeper only)
cast send $SPARK_STRATEGY "report()(uint256,uint256)" \
    --private-key $PRIVATE_KEY \
    --rpc-url $ETH_RPC_URL

# Update donation address (management only)
cast send $TOKENIZED_STRATEGY "setDragonRouter(address)" $NEW_DRAGON_ROUTER \
    --private-key $PRIVATE_KEY \
    --rpc-url $ETH_RPC_URL

# Emergency shutdown (emergency admin only)
cast send $TOKENIZED_STRATEGY "shutdownStrategy()" \
    --private-key $PRIVATE_KEY \
    --rpc-url $ETH_RPC_URL
```

## 📋 Контракты и адреса

### Ethereum Mainnet

| Контракт | Адрес |
|----------|-------|
| USDC | `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48` |
| Spark sUSDC Vault | `0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE` |
| SparkStrategy | `TBD (после deployment)` |
| YieldDonatingTokenizedStrategy | `TBD (после deployment)` |

### Ссылки

- **Spark Protocol:** https://spark.fi/
- **Spark sUSDC Vault:** https://etherscan.io/address/0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE
- **Octant v2 Docs:** https://docs.v2.octant.build/
- **Hackathon Manual:** https://octantapp.notion.site/octant-defi-hackathon-2025-hacker-manual

## 🔧 Устранение неполадок

### Проблема: "Asset mismatch with Spark vault"

**Причина:** Адрес asset не совпадает с asset Spark vault.

**Решение:** Убедитесь, что используете правильный адрес USDC для вашей сети.

### Проблема: Deployment reverts

**Причина:** Недостаточно gas или неправильные параметры.

**Решение:**
1. Проверьте баланс ETH на адресе deployer
2. Убедитесь, что все адреса валидны (не zero address)
3. Проверьте, что TokenizedStrategy развернут

### Проблема: Тесты не проходят на форке

**Причина:** RPC URL неправильный или rate limited.

**Решение:**
1. Используйте платный RPC endpoint (Alchemy/Infura)
2. Добавьте задержки между запросами
3. Проверьте, что fork-block-number актуальный

## 🎯 Для хакатона

### Чек-лист для подачи

- [ ] ✅ SparkStrategy создана и скомпилирована
- [ ] Deployment скрипт готов
- [ ] Тесты написаны и проходят
- [ ] Контракты развернуты в testnet
- [ ] README заполнен
- [ ] 2-минутное видео записано
- [ ] Репозиторий публичный на GitHub
- [ ] Devfolio submission заполнена

### Демо для видео

1. **Покажите код** (30 сек)
   - Три ключевые функции: `_deployFunds`, `_freeFunds`, `_harvestAndReport`
   - Donation механизм через YieldDonatingTokenizedStrategy

2. **Покажите deployment** (30 сек)
   - Запустите deployment скрипт
   - Покажите адрес развернутого контракта

3. **Покажите транзакции** (60 сек)
   - Deposit транзакция
   - Report/harvest транзакция
   - Проверка donation на Dragon Router

## 📞 Поддержка

**Автор:** OctantHackathon2025 Team  
**GitHub:** https://github.com/...  
**Hackathon:** Octant DeFi Hackathon 2025  
**Дедлайн:** 9 ноября 2025, 23:59 UTC

---

**Удачи на хакатоне! 🚀**

