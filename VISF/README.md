# VISF — VI Sex Framework (в составе BBC Mods)

**Версия:** v0.1.26-wip (релиз 22.12.2026)
**Источник:** https://github.com/fxceless/VISF
**Состояние:** с русским переводом (наша сборка на базе v0.1.26-wip + возврат системы локализации из старых сборок)

## Что это
Интим-фреймворк для GTA 6 (VODKA/LARP):
- 22 пака анимаций (162 сцены)
- Strangers, Pester (50 женщин), Fappages (эскорт), WhatUp!
- Полноэкранные сцены, камера, переключение поз/паков на лету

## Состав папки
- `bin/` — `bbc_mods.dll` (русская сборка, 2.75 МБ) + `xinput1_4.dll` (лоадер)
- `packs/` — 22 пака анимаций (копировать в `vodka/mods/intimacy/packs/`)
- `lang/` — `ru.txt` (перевод) + `en.txt` (оригинал)
- `patchers/` — `Pester-UI-Patcher.exe`, `Mandy-Areola-Patcher.exe`
- `mods.ini` — `intimacy.enabled = 1`
- `intimacy-keys.ini` — бинды управления

## Установка (VODKA, flat layout)
1. `bin/xinput1_4.dll` и `bin/bbc_mods.dll` → в корень VODKA (рядом с `vodka.exe`)
2. `packs/*` → в `vodka/mods/intimacy/packs/`
3. `lang/*` → в `vodka/lang/`
4. `mods.ini` + `intimacy-keys.ini` → в корень VODKA
5. Патчеры (опционально): `Pester-UI-Patcher.exe --patch <путь к игре>`, `Mandy-Areola-Patcher.exe --patch <путь к игре>`

## Управление (основное)
- `F8` — быстрый старт сцены
- `F6` — смена камеры
- `]` / `[` — следующая/предыдущая фаза анимации
- `\` / `Insert` — следующий/предыдущий пак
- `+` / `-` — скорость

## Известные конфликты
- `xinput1_4.dll` — один слот: VISF и The Contractor (ZazaTsar) через VISE несовместимы

## Сборка русской версии
- Rust: `cargo build --release` (корень + `payload/` + `loader/`)
- Перевод: `src/lang/ru.txt` + система `lang::tr()` в `lib.rs`, `native_screen.rs`, `pause_entries.rs`, `prompt.rs`, `undress.rs`
- Коммит переводов: ветка `translation` в `fxceless/VISF` (локальный клон)
