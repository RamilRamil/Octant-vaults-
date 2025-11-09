# Integration Tests

Этот каталог содержит интеграционные тесты для Octant Spark Strategy, использующие fork mainnet.

## 📋 Тесты

### SparkStrategyFork.t.sol

Полный набор fork тестов для `SparkStrategy`, включающий:

#### 🔹 Deposit Tests
- `test_Deposit` - базовый депозит
- `test_MultipleDeposits` - множественные депозиты от разных пользователей
- `test_DepositRevertsWithoutApproval` - проверка требования approve

#### 🔹 Withdraw Tests
- `test_Withdraw` - частичный вывод средств
- `test_WithdrawAll` - полный вывод (redeem)

#### 🔹 Yield Generation Tests
- `test_YieldAccrual` - накопление доходности
- `test_YieldDistribution` - распределение доходности между пользователями

#### 🔹 Donation Tests
- `test_DonationMechanism` - механизм донатов

#### 🔹 Management Tests
- `test_OnlyManagementCanSetDonationAddress` - права управления
- `test_OnlyKeeperCanReport` - права keeper

#### 🔹 Emergency Tests
- `test_EmergencyWithdraw` - экстренный вывод

#### 🔹 Fuzz Tests
- `testFuzz_Deposit` - фаззинг депозитов
- `testFuzz_DepositAndWithdraw` - фаззинг депозитов и выводов

#### 🔹 View Tests
- `test_ViewFunctions` - проверка view функций
- `test_AvailableDepositLimit` - проверка лимитов

## 🚀 Запуск тестов

### Локально с Anvil

```bash
# Терминал 1: Запустите Anvil с форком
anvil --fork-url https://eth-mainnet.alchemyapi.io/v2/YOUR_KEY

# Терминал 2: Запустите тесты
forge test --match-contract SparkStrategyForkTest --rpc-url http://127.0.0.1:8545 -vvv
```

### Напрямую с форком (без Anvil)

```bash
# Установите переменную окружения
export MAINNET_RPC_URL=https://eth-mainnet.alchemyapi.io/v2/YOUR_KEY

# Запустите все тесты
forge test --match-contract SparkStrategyForkTest --fork-url $MAINNET_RPC_URL -vvv
```

### Запуск конкретного теста

```bash
# Один тест
forge test --match-test test_Deposit --fork-url $MAINNET_RPC_URL -vvv

# Тесты по категории (например, все withdraw тесты)
forge test --match-test "test_Withdraw" --fork-url $MAINNET_RPC_URL -vvv

# Все fuzz тесты
forge test --match-test "testFuzz_" --fork-url $MAINNET_RPC_URL -vvv
```

### Уровни вербозности

```bash
# -v     Основной вывод
# -vv    Больше деталей + логи
# -vvv   Trace для упавших тестов
# -vvvv  Trace для всех тестов
# -vvvvv Максимальный debug
```

## 📊 Газ репорты

```bash
# Создать газ репорт
forge test --match-contract SparkStrategyForkTest --fork-url $MAINNET_RPC_URL --gas-report

# Сохранить в файл
forge test --match-contract SparkStrategyForkTest --fork-url $MAINNET_RPC_URL --gas-report > gas-report.txt
```

## 🔍 Coverage

```bash
# Запустить с coverage
forge coverage --match-contract SparkStrategyForkTest --fork-url $MAINNET_RPC_URL

# Создать HTML репорт
forge coverage --match-contract SparkStrategyForkTest --fork-url $MAINNET_RPC_URL --report lcov
genhtml lcov.info -o coverage
open coverage/index.html
```

## 🎯 Быстрые команды

### Все в одном (с локальным Anvil)

```bash
# В одном терминале
anvil --fork-url $MAINNET_RPC_URL &
sleep 2
forge test --match-contract SparkStrategyForkTest --rpc-url http://127.0.0.1:8545 -vvv
```

### Скрипт для копирования

Создайте `run-tests.sh`:

```bash
#!/bin/bash

export MAINNET_RPC_URL=${MAINNET_RPC_URL:-"https://eth.llamarpc.com"}

echo "🧪 Running Spark Strategy Fork Tests"
echo "RPC: $MAINNET_RPC_URL"
echo ""

forge test \
  --match-contract SparkStrategyForkTest \
  --fork-url $MAINNET_RPC_URL \
  -vvv
```

## ⚙️ Конфигурация

Убедитесь, что в `foundry.toml` есть:

```toml
[profile.default]
fuzz_runs = 256
ffi = false

[rpc_endpoints]
mainnet = "${MAINNET_RPC_URL}"
```

## 🔧 Troubleshooting

### Ошибка: "Missing environment variable MAINNET_RPC_URL"

```bash
export MAINNET_RPC_URL=https://eth-mainnet.alchemyapi.io/v2/YOUR_KEY
```

### Ошибка: "Failed to get account"

Используйте более надежный RPC endpoint:
- Alchemy: `https://eth-mainnet.alchemyapi.io/v2/YOUR_KEY`
- Infura: `https://mainnet.infura.io/v3/YOUR_KEY`
- Public: `https://eth.llamarpc.com`

### Тесты падают с timeout

Увеличьте timeout в `foundry.toml`:

```toml
[profile.default]
timeout = 300  # 5 minutes
```

### Недостаточно USDC у whale

Тесты используют реальный whale адрес. Если баланс изменился, обновите константу `USDC_WHALE` в тесте на другой крупный холдер.

## 📝 Добавление новых тестов

Шаблон для нового теста:

```solidity
function test_YourNewTest() public {
    // Setup
    vm.startPrank(alice);
    usdc.approve(address(strategy), DEPOSIT_AMOUNT);
    strategy.deposit(DEPOSIT_AMOUNT, alice);
    vm.stopPrank();

    // Action
    // ... ваш тестовый код ...

    // Assertions
    assertEq(expected, actual, "Error message");
}
```

## 🎓 Полезные ресурсы

- [Foundry Book - Fork Testing](https://book.getfoundry.sh/forge/fork-testing)
- [Foundry Cheatcodes](https://book.getfoundry.sh/cheatcodes/)
- [Testing Best Practices](https://book.getfoundry.sh/tutorials/best-practices)

## 📞 Контакты

Вопросы по тестам? Откройте issue или свяжитесь с командой.

