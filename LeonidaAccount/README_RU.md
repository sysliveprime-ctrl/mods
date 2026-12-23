# Leonida Account v0.5.0 — банковские счета

Оригинал: LibertyCity (автор Wnonymoux)
Ссылка: https://libertycity.ru/files/gta-6/250597-leonida-account.html
Лицензия: MIT

## Что делает
- Отдельные банковские счета для Джейсона и Люсии
- Операции у кассиров в банках: внесение/снятие наличных, переводы BuckMe <-> счёт, перевод между персонажами
- 12 банковских отделений на карте
- История последних 10 операций
- Настраиваемый лимит BuckMe ($15K - $2M)
- Баланс сохраняется в файле прохождения

## Установка
1. `leonida_account.luau` → `scripts\`
2. Папка `leonida_account\` (иконки) → `scripts\leonida_account\`
3. `leonida_list_menu.luau` → `scripts\lib\`
4. Зависимости VISE: `prompt_helpers`, `ui_kit`, `game_ui` (уже есть)

## Настройки
В начале `leonida_account.luau`:
- `BUCKME_LIMIT = 0` — автоопределение по сюжету
- `SHOW_BANKS_ON_MAP` — значки банков на карте
- `PROMPT_HEIGHT` — высота подсказки [F]

## Исходники
Полностью открытые (Luau, MIT лицензия).
