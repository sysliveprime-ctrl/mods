# Leonida Dispatch — Русский перевод

Полицейская карьера для GTA 6 (VODKA + VISE).
Оригинал: https://github.com/Fritix8477/leonida-dispatch (GPL-3.0)

## Что сделано
- Перевод на русский: 2817 игровых строк + 241 строка лаунчера
- Каталог `lang_ru.luau` (276 KB)
- Кириллические глифы: 66 символов (А-Я, а-я, Ё, ё) через Arial
- Атлас глифов `atlas_1.png` (120 KB)
- Реестр языков обновлён: `languages.luau`, `languages.json`
- Лаунчер: `LauncherLanguages.cs`, `launcher-locales.json`

## Установка
1. Установите оригинальный мод Leonida Dispatch (installer/install.ps1)
2. Скопируйте файлы из `locales/` в соответствующие папки игры:
   - `lang_ru.luau`, `languages.luau`, `locale_glyphs.luau` → `scripts/lib/leonida_dispatch/langues/`
   - `atlas_1.png` → `scripts/leonida_dispatch/locale/`
3. В `vise.ini` установите `max_source_bytes = 524288`
4. В игре: F4 → Language → Русский

## Генерация глифов
```bash
python tools/build-locales.py --font C:/Windows/Fonts/arial.ttf --license C:/Windows/Fonts/arial.ttf
```

## Исходники перевода
- `locales/ru.json` — игровой перевод (2817 записей)
- `locales/launcher/ru.json` — перевод лаунчера (241 запись)
- `en2ru.json` — словарь EN→RU (2763 записи, 100% покрытие)
