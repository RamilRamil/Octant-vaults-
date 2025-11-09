# Руководство по началу работы

## Подготовка окружения

### 1. Установка Foundry

```bash
# Установка через foundryup
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Или через homebrew (macOS)
brew install foundry
```

Проверка установки:
```bash
forge --version
cast --version
anvil --version
```

### 2. Установка зависимостей

```bash
# Установка OpenZeppelin Contracts
forge install OpenZeppelin/openzeppelin-contracts

# Установка forge-std
forge install foundry-rs/forge-std

# Обновление зависимостей (если нужно)
forge update
```

### 3. Проверка конфигурации

Убедитесь, что `foundry.toml` настроен правильно:
- `solc = "0.8.20"` - версия компилятора
- `src = "contracts"` - директория с контрактами
- `test = "test"` - директория с тестами

## Структура проекта

Проект организован следующим образом:

```
OctantHackathon/
├── contracts/          # Смарт-контракты
│   ├── core/          # Ядро (капитал и доход)
│   ├── modules/        # Модульная система
│   ├── treasury/       # Управление через Safe
│   ├── risk/           # Управление рисками
│   ├── integrations/   # Интеграции с DeFi
│   ├── vaults/         # Реализации vault
│   └── strategies/     # Стратегии
├── test/               # Тесты
├── script/             # Скрипты развертывания
└── docs/               # Документация
```

## Первые шаги разработки

### 1. Компиляция проекта

```bash
forge build
```

После успешной компиляции вы увидите:
- Скомпилированные артефакты в `out/`
- Информацию о размере контрактов и газе

### 2. Запуск тестов

```bash
# Все тесты
forge test

# С подробным выводом
forge test -vvv

# Конкретный тест
forge test --match-test testDeposit

# Конкретный файл
forge test --match-path test/unit/Vault.t.sol
```

### 3. Работа с локальной нодой

```bash
# Запуск локальной ноды Anvil
anvil

# В другом терминале - работа с контрактами
cast <command> --rpc-url http://localhost:8545
```

## Порядок реализации

Рекомендуемый порядок реализации компонентов:

### Этап 1: Базовые интерфейсы

1. **Интерфейсы ядра** (`contracts/core/interfaces/`)
   - `ICapitalManager.sol` - управление капиталом
   - `IIncomeRouter.sol` - маршрутизация дохода
   - `IVaultCore.sol` - базовый интерфейс vault

2. **Интерфейсы модулей** (`contracts/modules/interfaces/`)
   - `IModule.sol` - базовый интерфейс модуля
   - `IStrategyModule.sol` - модуль стратегий
   - `IAssetModule.sol` - модуль активов
   - `IAuthModule.sol` - модуль аутентификации

### Этап 2: Базовая реализация

3. **Модульная система** (`contracts/modules/`)
   - `BaseModule.sol` - базовый класс
   - Реализации модулей

4. **Ядро системы** (`contracts/core/implementations/`)
   - `CapitalManager.sol` - управление капиталом
   - `IncomeRouter.sol` - маршрутизация дохода

### Этап 3: Интеграции

5. **Управление рисками** (`contracts/risk/`)
   - `RiskManager.sol`
   - `ExposureLimits.sol`

6. **Казначейство** (`contracts/treasury/`)
   - `SafeTreasury.sol`
   - `SafeManager.sol`

### Этап 4: Основной Vault

7. **OctantVault** (`contracts/vaults/`)
   - Интеграция всех компонентов
   - Реализация ERC-4626 интерфейса

### Этап 5: Интеграции с DeFi

8. **Адаптеры** (`contracts/integrations/`)
   - Aave, Morpho, Compound
   - По мере необходимости

## Тестирование

### Структура тестов

```
test/
├── unit/              # Юнит-тесты отдельных компонентов
├── integration/       # Интеграционные тесты
├── fixtures/         # Фикстуры для переиспользования
└── helpers/          # Вспомогательные функции
```

### Написание тестов

Пример базового теста:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {YourContract} from "../contracts/YourContract.sol";

contract YourContractTest is Test {
    YourContract public contract;

    function setUp() public {
        contract = new YourContract();
    }

    function testSomething() public {
        // Ваш тест
    }
}
```

### Fuzz тесты

```solidity
function testFuzz_Deposit(uint256 amount) public {
    // Fuzz тест автоматически проверяет различные значения
    vm.assume(amount > 0 && amount < type(uint256).max);
    // Ваш тест
}
```

## Работа с зависимостями

### Добавление новой зависимости

```bash
forge install <owner>/<repo>
```

Пример:
```bash
forge install OpenZeppelin/openzeppelin-contracts
```

### Использование в коде

```solidity
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@forge-std/Test.sol";
```

### Обновление зависимостей

```bash
forge update
```

## Развертывание

### Подготовка к развертыванию

1. Создайте `.env` файл:
```bash
cp .env.example .env
```

2. Заполните переменные:
```
RPC_URL=https://...
PRIVATE_KEY=0x...
ETHERSCAN_API_KEY=...
```

### Развертывание скриптом

```bash
# Симуляция
forge script script/deploy/DeployVault.s.sol \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY

# Реальное развертывание
forge script script/deploy/DeployVault.s.sol \
    --rpc-url $RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast
```

### Верификация контракта

```bash
forge verify-contract \
    <CONTRACT_ADDRESS> \
    <CONTRACT_NAME> \
    --chain <CHAIN_NAME> \
    --etherscan-api-key $ETHERSCAN_API_KEY
```

## Полезные команды

### Форматирование кода

```bash
forge fmt
```

### Генерация газа отчетов

```bash
forge test --gas-report
```

### Проверка покрытия тестами

```bash
forge coverage
```

### Интерактивная отладка

```bash
forge test --debug <test_function_name>
```

## Troubleshooting

### Проблемы с компиляцией

1. Проверьте версию Solidity в файлах
2. Убедитесь, что все зависимости установлены
3. Проверьте remappings в `foundry.toml`

### Проблемы с тестами

1. Убедитесь, что используете правильные cheatcodes
2. Проверьте `setUp()` функцию
3. Используйте `-vvv` для подробного вывода

### Проблемы с зависимостями

```bash
# Переустановка зависимостей
rm -rf lib/
forge install OpenZeppelin/openzeppelin-contracts
forge install foundry-rs/forge-std
```

## Следующие шаги

1. Изучите [структуру проекта](OCTANT_VAULT_STRUCTURE.md)
2. Прочитайте [сравнение ERC-4626 и Octant Vault](ERC4626_VS_OCTANT.md)
3. Начните с реализации базовых интерфейсов
4. Напишите первые тесты
5. Постепенно добавляйте функциональность

## Полезные ресурсы

- [Foundry Book](https://book.getfoundry.sh/)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts)
- [ERC-4626 Standard](https://ethereum.org/developers/docs/standards/tokens/erc-4626/)
- [Octant Documentation](https://docs.v2.octant.build/)

