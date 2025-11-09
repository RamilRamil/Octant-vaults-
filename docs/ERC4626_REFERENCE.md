# ERC-4626: Краткий справочник

## Что такое ERC-4626?

ERC-4626 (Tokenized Vault Standard) — стандарт Ethereum для унифицированного интерфейса токенизированных хранилищ активов (vaults). Обеспечивает совместимость между различными DeFi-протоколами.

## Основной интерфейс

```solidity
interface IERC4626 is IERC20 {
    // Информация об активе
    function asset() external view returns (address assetTokenAddress);
    function totalAssets() external view returns (uint256 totalManagedAssets);
    
    // Конвертация
    function convertToShares(uint256 assets) external view returns (uint256 shares);
    function convertToAssets(uint256 shares) external view returns (uint256 assets);
    
    // Лимиты
    function maxDeposit(address receiver) external view returns (uint256 maxAssets);
    function maxMint(address receiver) external view returns (uint256 maxShares);
    function maxWithdraw(address owner) external view returns (uint256 maxAssets);
    function maxRedeem(address owner) external view returns (uint256 maxShares);
    
    // Предпросмотр
    function previewDeposit(uint256 assets) external view returns (uint256 shares);
    function previewMint(uint256 shares) external view returns (uint256 assets);
    function previewWithdraw(uint256 assets) external view returns (uint256 shares);
    function previewRedeem(uint256 shares) external view returns (uint256 assets);
    
    // Действия
    function deposit(uint256 assets, address receiver) external returns (uint256 shares);
    function mint(uint256 shares, address receiver) external returns (uint256 assets);
    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256 shares);
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets);
    
    // События
    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);
}
```

## Ключевые концепции

### Assets vs Shares

- **Assets** — базовый актив (например, USDC, DAI)
- **Shares** — токены vault, представляющие долю пользователя

Пример:
```
Пользователь депонирует 1000 USDC → получает 950 shares
Позже выкупает 950 shares → получает 1050 USDC (прибыль 50 USDC)
```

### Deposit vs Mint

```solidity
// Deposit: указываете количество активов
vault.deposit(1000 USDC, receiver) → возвращает количество shares

// Mint: указываете желаемое количество shares
vault.mint(950 shares, receiver) → возвращает необходимое количество активов
```

### Withdraw vs Redeem

```solidity
// Withdraw: указываете количество активов для вывода
vault.withdraw(1000 USDC, receiver, owner) → возвращает сожженные shares

// Redeem: указываете количество shares для сжигания
vault.redeem(950 shares, receiver, owner) → возвращает полученные активы
```

## Правила округления (CRITICAL!)

### Deposit/Mint (пользователь вносит)
- **Округление в пользу vault** (вверх)
- Пользователь может получить чуть меньше shares
- Защита от атак дефляции

### Withdraw/Redeem (пользователь выводит)
- **Округление в пользу пользователя** (вниз)
- Vault отдает чуть больше активов
- Честность по отношению к пользователям

```solidity
// Пример правильной реализации
function convertToShares(uint256 assets) public view returns (uint256) {
    uint256 supply = totalSupply();
    return supply == 0 ? assets : (assets * supply) / totalAssets(); // Округление вниз
}

function convertToAssets(uint256 shares) public view returns (uint256) {
    uint256 supply = totalSupply();
    return supply == 0 ? shares : (shares * totalAssets()) / supply; // Округление вниз
}
```

## Типичные уязвимости и защита

### 1. Атака инфляции (Inflation Attack)

**Проблема:** Злоумышленник манипулирует соотношением assets/shares при первом депозите.

**Защита:**
```solidity
constructor() {
    // "Virtual shares" - начальный минимум
    _mint(address(0), 1e6); // Заблокировать минимальное количество shares
}
```

### 2. Reentrancy

**Проблема:** Злоумышленник повторно вызывает функцию до обновления состояния.

**Защита:**
```solidity
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

function deposit(uint256 assets, address receiver) 
    external 
    nonReentrant 
    returns (uint256 shares) 
{
    // ...
}
```

### 3. Некорректные токены

**Проблема:** Токены с fee-on-transfer или rebasing нарушают учет.

**Защита:**
```solidity
function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
    uint256 balanceBefore = asset.balanceOf(address(this));
    asset.transferFrom(msg.sender, address(this), assets);
    uint256 balanceAfter = asset.balanceOf(address(this));
    
    // Используем фактически полученное количество
    uint256 actualAssets = balanceAfter - balanceBefore;
    shares = convertToShares(actualAssets);
    // ...
}
```

## Минимальная реализация

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract SimpleVault is ERC20, ReentrancyGuard {
    using SafeERC20 for IERC20;
    
    IERC20 public immutable asset;
    
    constructor(IERC20 _asset) ERC20("Vault Shares", "vSHARE") {
        asset = _asset;
    }
    
    function totalAssets() public view returns (uint256) {
        return asset.balanceOf(address(this));
    }
    
    function convertToShares(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : (assets * supply) / totalAssets();
    }
    
    function convertToAssets(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : (shares * totalAssets()) / supply;
    }
    
    function deposit(uint256 assets, address receiver) 
        external 
        nonReentrant 
        returns (uint256 shares) 
    {
        shares = convertToShares(assets);
        asset.safeTransferFrom(msg.sender, address(this), assets);
        _mint(receiver, shares);
        
        emit Deposit(msg.sender, receiver, assets, shares);
    }
    
    function withdraw(uint256 assets, address receiver, address owner) 
        external 
        nonReentrant 
        returns (uint256 shares) 
    {
        shares = convertToShares(assets);
        
        if (msg.sender != owner) {
            _spendAllowance(owner, msg.sender, shares);
        }
        
        _burn(owner, shares);
        asset.safeTransfer(receiver, assets);
        
        emit Withdraw(msg.sender, receiver, owner, assets, shares);
    }
    
    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);
}
```

## Тестирование

### Обязательные тесты

```solidity
// 1. Базовый flow
function testDepositWithdraw() public {
    vault.deposit(1000e18, user);
    uint256 shares = vault.balanceOf(user);
    vault.redeem(shares, user, user);
}

// 2. Математика конвертации
function testConversion() public {
    uint256 assets = 1000e18;
    uint256 shares = vault.convertToShares(assets);
    assertEq(vault.convertToAssets(shares), assets);
}

// 3. Округление
function testRounding() public {
    // Deposit должен округлять в пользу vault
    // Withdraw должен округлять в пользу пользователя
}

// 4. Нулевые значения
function testZeroDeposit() public {
    vm.expectRevert();
    vault.deposit(0, user);
}

// 5. Первый депозит
function testFirstDeposit() public {
    uint256 shares = vault.deposit(1000e18, user);
    assertGt(shares, 0);
}
```

### Fuzz тесты

```solidity
function testFuzz_Deposit(uint256 assets) public {
    assets = bound(assets, 1, 1e30);
    vault.deposit(assets, user);
}

function testFuzz_Conversion(uint256 assets) public {
    assets = bound(assets, 1, 1e30);
    uint256 shares = vault.convertToShares(assets);
    assertApproxEqRel(vault.convertToAssets(shares), assets, 0.01e18);
}
```

## Инструменты и ресурсы

### Библиотеки

- **OpenZeppelin Contracts** - `IERC4626.sol`, `ERC4626.sol`
  ```bash
  forge install OpenZeppelin/openzeppelin-contracts
  ```

- **Solmate** - газ-оптимизированная реализация
  ```bash
  forge install transmissions11/solmate
  ```

### Тестовые наборы

- **a16z ERC4626 Tests** - comprehensive test suite
  ```bash
  forge install a16z/erc4626-tests
  ```

### Статический анализ

```bash
# Slither
slither . --filter-paths "lib|test"

# Mythril
myth analyze contracts/Vault.sol
```

## Best Practices

### ✅ DO

- Использовать проверенные библиотеки (OpenZeppelin)
- Реализовывать все функции интерфейса
- Добавлять защиту от reentrancy
- Тестировать граничные случаи
- Следовать правилам округления
- Документировать особенности реализации

### ❌ DON'T

- Не доверять входным параметрам
- Не забывать про комиссии токенов
- Не пропускать проверки на нулевые значения
- Не игнорировать overflow/underflow
- Не использовать сложную математику без тестов
- Не деплоить без аудита

## Команды Foundry

```bash
# Компиляция
forge build

# Тесты
forge test
forge test -vvv                    # Подробный вывод
forge test --match-test testDeposit # Конкретный тест
forge test --gas-report            # Отчет по газу

# Покрытие
forge coverage

# Форк-тестирование
forge test --fork-url $RPC_URL

# Развертывание
forge script script/Deploy.s.sol --rpc-url $RPC_URL --broadcast

# Верификация
forge verify-contract $ADDRESS $CONTRACT --chain $CHAIN
```

## Полезные ссылки

- [EIP-4626 Specification](https://eips.ethereum.org/EIPS/eip-4626)
- [OpenZeppelin ERC4626](https://docs.openzeppelin.com/contracts/4.x/erc4626)
- [Solmate ERC4626](https://github.com/transmissions11/solmate/blob/main/src/mixins/ERC4626.sol)
- [Foundry Book](https://book.getfoundry.sh/)
- [ERC4626 Security Best Practices](https://github.com/OpenZeppelin/openzeppelin-contracts/blob/master/contracts/token/ERC20/extensions/ERC4626.sol)

## Отличия от Octant Vault

Для понимания дополнительных возможностей Octant Vault см. [ERC4626_VS_OCTANT.md](./ERC4626_VS_OCTANT.md)

**Octant добавляет:**
- 🔧 Модульную архитектуру
- 💰 Разделение капитала и дохода  
- 🔐 Управление через Safe
- 📊 Систему управления рисками
- 🔗 Интеграции с DeFi-протоколами

---

**Этот документ содержит минимум необходимой информации для работы с ERC-4626. Для полной архитектуры проекта см. [ARCHITECTURE.md](./ARCHITECTURE.md)**

