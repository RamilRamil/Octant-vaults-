# Octant Hackathon - Spark Strategy MVP

## 🎯 Описание проекта

Реализация стратегии для Octant v2, интегрирующейся со Spark Protocol (sUSDC) для получения доходности и автоматического донейта в public goods.

**Базовый сценарий:** "Hello, Public Goods" - простая и надежная интеграция с Spark Savings USDC.

## 🏗️ Архитектура

```
Пользователь → Vault → SparkStrategy → Spark sUSDC Vault
                            ↓
                       Доход → Octant (донейт 50%)
```

### Ключевые компоненты

1. **BaseStrategy** - Абстрактная базовая стратегия с:
   - Управлением депозитами/выводами
   - Harvest функциональностью
   - Emergency withdraw
   - Reentrancy защитой

2. **SparkStrategy** - Конкретная реализация для Spark Protocol:
   - Интеграция с sUSDC (ERC-4626)
   - Автоматический донейт процента прибыли
   - Отслеживание доходности


## 🔧 Основные адреса (Ethereum Mainnet)

| Контракт | Адрес |
|----------|-------|
| USDC | `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48` |
| Spark sUSDC Vault | `0xBc65ad17c5C0a2A4D159fa5a503f4992c7B545FE` |

## 📊 Ключевые характеристики

### SparkStrategy

- **Базовый актив:** USDC
- **Протокол:** Spark Protocol (sUSDC)
- **Примерный APY:** ~4.5%
- **Donation rate:** Настраиваемый (по умолчанию 50%)
- **Безопасность:** 
  - Reentrancy Guard
  - Owner контроль
  - Emergency withdraw

### Функции

#### Публичные (только vault)
- `deposit(uint256 amount)` - Депозит USDC
- `withdraw(uint256 amount)` - Вывод USDC
- `harvest()` - Сбор доходности и донейт

#### View функции
- `totalAssets()` - Общий баланс
- `estimatedAPY()` - Примерный APY
- `balanceOfShares()` - Баланс sUSDC shares
- `balanceOfAssets()` - Стоимость shares в USDC

#### Управление (только owner)
- `setDonationReceiver(address)` - Изменить получателя
- `setDonationRate(uint256)` - Изменить процент
- `emergencyWithdraw()` - Экстренный вывод

## 🔒 Безопасность

### Реализованные меры

1. **Access Control**
   - Только vault может депонировать/выводить
   - Только owner может изменять параметры

2. **Reentrancy Protection**
   - Все внешние вызовы защищены

3. **Emergency Mechanisms**
   - Emergency withdraw для быстрого вывода
   - Возможность паузы депозитов

4. **Validated Inputs**
   - Проверка всех входных параметров
   - Защита от нулевых адресов

## 📚 Дополнительные ресурсы

- [Документация проекта](./docs/README.md)
- [Стратегический playbook](./docs/parallel_summary.md)

### Внешние ссылки

- [Octant V2 Documentation](https://docs.v2.octant.build/)
- [Spark Protocol Docs](https://docs.spark.fi/)
- [ERC-4626 Standard](https://ethereum.org/developers/docs/standards/tokens/erc-4626/)
- [Foundry Book](https://book.getfoundry.sh/)

## 📄 Лицензия

MIT

## 👥 Контакты

- Hackathon: Octant DeFi Hackathon 2025
- Deadline: 9 ноября 2025

