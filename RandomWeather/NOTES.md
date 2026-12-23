# Random Weather v1.4.1 (установлен 24.12.2026)

- Оригинал: https://github.com/mirrox1337/random-weather (mirrox1337, MIT, Rust/Lua открыты)
- Релиз: vodka-v1.4.1 (Lua для VODKA), sha256 f5dc78cb...1036 сверен
- LibertyCity: https://libertycity.ru/files/gta-6/250985-random-weather-sluchajjnaja-smena.html
- Что делает: 40 типов погоды с сезонами, ветер, предупреждение о шторме, смена каждые N игровых часов
- Управление: ViceMenu > Lua mods > Random Weather (или горячие клавиши через Home)
- Установка: ОБНОВЛЁН ViceHook с 0.29.2 (VISE-прокси 726 Кб) на полноценный 0.31.0 (3 Мб)
  + добавлены ViceLua.asi, ViceMenu.asi, ViceJS.asi, ViceLuau.asi, ViceModSdk.asi в plugins\
  + randomweather/ в mods\scripts\
- Бэкапы: ViceHook.dll.vise-proxy-backup-20261224 (старый VISE-прокси)
  ViceHook.dll.0.29.2-backup (старый полноценный в mods_disabled_external)
- ⚠️ НЕ ПРОТЕСТИРОВАНО: может конфликтовать с VISE (vise-luau.asi, vise-menu.asi)
- ⚠️ Kerosene работает как plain ASI через VISE — может сломаться при смене ViceHook
- Исходники: src/lib.rs, src/logic.rs (Rust, PengVIn версия) + vodka/ ветка (Lua версия)
