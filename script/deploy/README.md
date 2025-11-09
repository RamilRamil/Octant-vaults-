# Deployment Scripts

Эта папка содержит все необходимые скрипты для деплоя Octant Spark Strategy и Vault системы.

## 📁 Структура файлов

### Скрипты деплоя

| Файл | Описание | Что деплоит |
|------|----------|-------------|
| `DeployAllStrategiesAndFactories.s.sol` | **Основной скрипт** | YieldDonatingTokenizedStrategy + SparkStrategyFactory |
| `DeployYieldDonatingStrategy.s.sol` | Только имплементация стратегии | YieldDonatingTokenizedStrategy |
| `DeploySparkStrategyFactory.s.sol` | Только фабрика | SparkStrategyFactory |
| `DeploySparkStrategy.s.sol` | Отдельная стратегия (без фабрики) | SparkStrategy instance |
| `DeployVaultFactory.s.sol` | Деплой vault системы | MultistrategyVault + MultistrategyVaultFactory |
| `DeployVault.s.sol` | Деплой отдельного vault | MultistrategyVault instance (через фабрику) |

### Документация

| Файл | Описание |
|------|----------|
| `DEPLOYMENT_ORDER.md` | **⭐ НАЧНИТЕ ЗДЕСЬ** - Краткая шпаргалка по деплою |
| `DEPLOYMENT_GUIDE.md` | Полное руководство со всеми деталями |
| `vault-deployment-guide.md` | Детальное руководство по vault системе |
| `README.md` | Этот файл |

## 🚀 Быстрый старт

### 1. Минимальная настройка

```bash
export PRIVATE_KEY=0x...
export RPC_URL=https://eth-mainnet.alchemyapi.io/v2/YOUR_KEY
```

### 2. Деплой стратегий

```bash
forge script script/deploy/DeployAllStrategiesAndFactories.s.sol \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify
```

**Вот и всё!** Теперь у вас задеплоены:
- ✅ YieldDonatingTokenizedStrategy
- ✅ SparkStrategyFactory

## 📖 Документация

### Для быстрого старта
👉 **[DEPLOYMENT_ORDER.md](./DEPLOYMENT_ORDER.md)** - начните с этого файла

### Для детального изучения
👉 **[DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)** - полное руководство

### Для работы с Vault
👉 **[vault-deployment-guide.md](./vault-deployment-guide.md)** - руководство по vault системе

## 🔄 Порядок деплоя

### Вариант 1: Быстрый (рекомендуется)
```
DeployAllStrategiesAndFactories.s.sol
```

### Вариант 2: Пошаговый
```
1. DeployYieldDonatingStrategy.s.sol
2. DeploySparkStrategyFactory.s.sol
3. (опционально) DeploySparkStrategy.s.sol
```

### Вариант 3: С Vault системой
```
1. DeployAllStrategiesAndFactories.s.sol
2. DeployVaultFactory.s.sol
3. DeployVault.s.sol
```

## 🔧 Переменные окружения

### Обязательные
```bash
export PRIVATE_KEY=0x...        # Приватный ключ для деплоя
export RPC_URL=https://...      # RPC endpoint
```

### Опциональные
См. [DEPLOYMENT_ORDER.md](./DEPLOYMENT_ORDER.md#-опциональные-переменные) для полного списка.

## 📊 Что задеплоится

```
┌─────────────────────────────────────────┐
│  DeployAllStrategiesAndFactories.s.sol  │
└───────────────┬─────────────────────────┘
                │
      ┌─────────┴──────────┐
      │                    │
      ▼                    ▼
┌──────────────┐    ┌─────────────┐
│   Strategy   │    │   Factory   │
│ (Implementation)  │  (Creator)  │
└──────────────┘    └─────────────┘
      │                    │
      │                    │ createStrategy()
      │                    ├──────────────┐
      │                    │              │
      │                    ▼              ▼
      │             ┌────────────┐  ┌────────────┐
      │             │ Strategy 1 │  │ Strategy 2 │
      │             └────────────┘  └────────────┘
      │
      └─ Используется как базовая имплементация
```

## ✅ Проверка после деплоя

```bash
# Получить адреса из логов деплоя
export TOKENIZED_STRATEGY_ADDRESS=0x...
export SPARK_FACTORY_ADDRESS=0x...

# Проверить имплементацию
cast call $TOKENIZED_STRATEGY_ADDRESS "asset()(address)"
# Ожидается: 0x0000000000000000000000000000000000000001

# Проверить фабрику
cast call $SPARK_FACTORY_ADDRESS "getStrategiesByDeployer(address)(tuple[])" $YOUR_ADDRESS
```

## 🌐 Поддерживаемые сети

- ✅ Ethereum Mainnet (chainId: 1)
- ✅ Sepolia Testnet (chainId: 11155111)
- ✅ Любая EVM-совместимая сеть (настройка в `foundry.toml`)

## 📝 Важные адреса

### Mainnet
- USDC: `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`
- Spark sUSDC Vault: `0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE`
- Default Donation Address: `0xde21F729137C5Af1b01d73aF1dC21eFfa2B8a0d6`

### Sepolia
- USDC: `0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238`

## 🆘 Troubleshooting

### Ошибка: "PRIVATE_KEY not set"
```bash
export PRIVATE_KEY=0x...
```

### Ошибка: "Failed to verify contract"
Добавьте `--etherscan-api-key`:
```bash
export ETHERSCAN_API_KEY=...
forge script ... --verify --etherscan-api-key $ETHERSCAN_API_KEY
```

### Ошибка: "Insufficient funds"
Убедитесь, что у deployer достаточно ETH для gas fees.

### Ошибка: "Contract already exists"
Контракты используют CREATE2. Если используете тот же PRIVATE_KEY и ту же сеть, получите тот же адрес.

## 🔗 Связанные документы

- [SPARK_STRATEGY_SUMMARY.md](../../SPARK_STRATEGY_SUMMARY.md) - Описание Spark Strategy
- [ARCHITECTURE.md](../../docs/ARCHITECTURE.md) - Архитектура проекта
- [GETTING_STARTED.md](../../docs/GETTING_STARTED.md) - Начало работы

## 📞 Контакты

- GitHub: [@RamilRamil](https://github.com/RamilRamil)
- Project: Octant Hackathon 2025

---

**Удачного деплоя! 🚀**

