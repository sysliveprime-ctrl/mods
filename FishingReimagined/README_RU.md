# Fishing Reimagined v1.1.0 "The Merchant Update" — Русский перевод

**Оригинал:** LikesMod (лицензия LikesMod Licence, для личного использования)
**Перевод:** Лара, 24.12.2026

## Что переведено
- **Основной скрипт:** заголовки, кнопки, промпты, уведомления (~30 строк)
- **fish_selling:** footer-панель, метки продажи, статусы (~50 строк)
- **fish_ui_art:** карточка продажи, смешанный улов (~7 строк)
- **kenton_panels:** контракты, улучшения, статусы, заголовки (~60 строк)
- **kenton_money:** платёжные сообщения (~20 строк)
- **kenton_menu / kenton_shop:** меню Кентона (~6 строк)
- **merchant_cards:** карточки продавца (~10 строк)
- **fish_capacity / fish_contracts / fish_save:** сообщения системы (~30 строк)

## Что НЕ переведено (намеренно)
- Имена рыб (38 видов) — ключи для поиска арта и экономики
- Редкость (Common, Uncommon, Rare, Very rare, Legendary, Exclusive) — ключи таблицы стилей
- Логические ключи: PAID, UNPAID, WALLET, BANK, STASH, SHOP, BUCKME
- Отладочные логи (log(), say()) — не для игрока
- Иконки контроллеров (PLAYSTATION, XBOX) — технические метки
- 'Unclassified' — ключ в K.rarity (хотя и используется как UI-редкость по умолчанию)

## Бэкапы оригинала
- Все переведённые файлы: `.en-backup`

## Установка
1. `fishing_business_v020_inventory.luau` → `scripts\`
2. Все `fish_*.luau`, `fishing_*.luau`, `kenton_*.luau`, `merchant_*.luau`, `input_glyphs.luau` → `scripts\lib\`
3. Медиа: `scripts/fishing_ui/`, `scripts/fishing_business_sounds/` → `scripts\`
4. Плагины: `weight-tap.asi`, `fr-keep-input.asi` → `plugins\`

## Особенности v1.1.0
- Контракты на рыбу (кентон_панели)
- Улучшения хранилища (fish_capacity)
- Магазин Кентона (kenton_shop, kenton_menu)
- Карточки продавца (merchant_cards)
- Система платежей (kenton_money, fish_save)
