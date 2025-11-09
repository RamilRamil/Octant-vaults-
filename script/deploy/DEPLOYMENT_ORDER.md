# Порядок деплоя контрактов Octant Spark Strategy

## 📋 Краткая инструкция

### Вариант 1: Быстрый деплой (рекомендуется для начала)

Один скрипт деплоит всё необходимое:

```bash
export PRIVATE_KEY=0x...
forge script script/deploy/DeployAllStrategiesAndFactories.s.sol --rpc-url $RPC_URL --broadcast --verify
```

**Что задеплоится:**
1. ✅ YieldDonatingTokenizedStrategy (базовая имплементация)
2. ✅ SparkStrategyFactory (фабрика для создания стратегий)

---

### Вариант 2: Пошаговый деплой

Если нужен больший контроль:

#### Шаг 1: Деплой базовой имплементации
```bash
forge script script/deploy/DeployYieldDonatingStrategy.s.sol --rpc-url $RPC_URL --broadcast --verify
# Сохраните адрес: TOKENIZED_STRATEGY_ADDRESS
```

#### Шаг 2: Деплой фабрики стратегий
```bash
forge script script/deploy/DeploySparkStrategyFactory.s.sol --rpc-url $RPC_URL --broadcast --verify
# Сохраните адрес: SPARK_FACTORY_ADDRESS
```

#### Шаг 3 (опционально): Деплой отдельной стратегии
```bash
export TOKENIZED_STRATEGY_ADDRESS=0x...  # Из шага 1
export DONATION_ADDRESS=0xde21F729137C5Af1b01d73aF1dC21eFfa2B8a0d6
forge script script/deploy/DeploySparkStrategy.s.sol --rpc-url $RPC_URL --broadcast --verify
```

---

### Вариант 3: Полный деплой с Vault (для продакшена)

#### Шаг 1-2: Деплой стратегий (см. Вариант 1 или 2)

#### Шаг 3: Деплой VaultFactory
```bash
export FACTORY_NAME="Octant Vault Factory"
export GOVERNANCE_ADDRESS=0x...  # Адрес governance (или deployer)
forge script script/deploy/DeployVaultFactory.s.sol --rpc-url $RPC_URL --broadcast --verify
# Сохраните: VAULT_FACTORY_ADDRESS
```

#### Шаг 4: Деплой Vault
```bash
export FACTORY_ADDRESS=0x...  # Из шага 3
export ASSET_ADDRESS=0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48  # USDC на mainnet
export VAULT_NAME="Octant USDC Vault"
export VAULT_SYMBOL="octUSDC"
export ROLE_MANAGER=0x...
forge script script/deploy/DeployVault.s.sol --rpc-url $RPC_URL --broadcast --verify
```

---

## 📝 Обязательные переменные окружения

```bash
export PRIVATE_KEY=0x...        # ОБЯЗАТЕЛЬНО: приватный ключ для деплоя
export RPC_URL=https://...      # ОБЯЗАТЕЛЬНО: RPC endpoint
```

## 🔧 Опциональные переменные

### Для DeploySparkStrategy.s.sol:
```bash
export DONATION_ADDRESS=0x...           # По умолчанию: 0xde21F729137C5Af1b01d73aF1dC21eFfa2B8a0d6
export ENABLE_BURNING=false             # По умолчанию: false
export TOKENIZED_STRATEGY_ADDRESS=0x... # Если уже задеплоена
```

### Для DeployVaultFactory.s.sol:
```bash
export VAULT_IMPL_ADDRESS=0x...   # Если уже есть имплементация
export FACTORY_NAME="..."         # По умолчанию: "Octant Vault Factory"
export GOVERNANCE_ADDRESS=0x...   # По умолчанию: deployer
```

### Для DeployVault.s.sol:
```bash
export FACTORY_ADDRESS=0x...           # ОБЯЗАТЕЛЬНО
export ASSET_ADDRESS=0x...             # ОБЯЗАТЕЛЬНО
export VAULT_NAME="..."                # ОБЯЗАТЕЛЬНО
export VAULT_SYMBOL="..."              # ОБЯЗАТЕЛЬНО
export ROLE_MANAGER=0x...              # По умолчанию: deployer
export PROFIT_MAX_UNLOCK_TIME=604800   # По умолчанию: 604800 (7 дней)
```

---

## 🎯 Какой вариант выбрать?

| Сценарий | Рекомендация |
|----------|--------------|
| **Хочу быстро протестировать** | Вариант 1 |
| **Нужен контроль над каждым шагом** | Вариант 2 |
| **Продакшен с несколькими стратегиями** | Вариант 3 |
| **Одна стратегия без фабрики** | Вариант 2, только Шаг 3 |

---

## 🔍 Проверка деплоя

После деплоя проверьте контракты:

```bash
# Проверить YieldDonatingTokenizedStrategy
cast call $TOKENIZED_STRATEGY_ADDRESS "asset()(address)"
# Должен вернуть: 0x0000000000000000000000000000000000000001

# Проверить SparkStrategyFactory
cast call $SPARK_FACTORY_ADDRESS "getStrategiesByDeployer(address)(tuple[])" $YOUR_ADDRESS

# Проверить Vault
cast call $VAULT_ADDRESS "apiVersion()(string)"
cast call $VAULT_ADDRESS "asset()(address)"
```

---

## 📚 Дополнительная информация

- Полное руководство: [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)
- Руководство по Vault: [vault-deployment-guide.md](./vault-deployment-guide.md)
- Документация по Spark Strategy: [../SPARK_STRATEGY_SUMMARY.md](../../SPARK_STRATEGY_SUMMARY.md)

---

## ⚠️ Важные замечания

1. **CREATE2**: Все контракты деплоятся через CREATE2 для детерминированных адресов
2. **Верификация**: Добавляйте `--verify` для автоматической верификации на Etherscan
3. **Gas**: Убедитесь, что у deployer достаточно ETH для gas
4. **Сети**: Убедитесь, что используете правильную сеть (mainnet/sepolia)
5. **Адреса**: 
   - USDC Mainnet: `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`
   - Spark sUSDC Vault: `0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE`

---

## 🚀 Готовые команды для копирования

### Mainnet деплой (всё сразу)
```bash
export PRIVATE_KEY=0x...
export RPC_URL=https://eth-mainnet.alchemyapi.io/v2/YOUR_KEY

# Деплой стратегий
forge script script/deploy/DeployAllStrategiesAndFactories.s.sol \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY

# Опционально: деплой vault
forge script script/deploy/DeployVaultFactory.s.sol \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

### Sepolia тестнет (для тестов)
```bash
export PRIVATE_KEY=0x...
export RPC_URL=https://sepolia.infura.io/v3/YOUR_KEY

forge script script/deploy/DeployAllStrategiesAndFactories.s.sol \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY
```

