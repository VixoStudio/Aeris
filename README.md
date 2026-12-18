# Aeris

**Aeris** — атмосферный Fabric-мод для **Minecraft 1.21.10–1.21.11** (Java 21): собственные шейдеры неба, погоды, космоса и частиц, которые работают **без Sodium и Iris** и не требуют шейдерпаков. 21 режим, 5 вкладок ClickGUI на клавише **L**, 12 отдельных шейдеров-аддонов и полная локализация на все языки Minecraft.

> **Confidential?** This repository contains the source code of the client-side Fabric mod **Aeris** for Minecraft 1.21.10–1.21.11. No Sodium or Iris required. Press **L** in game to open the menu.

## Возможности

- **21 режим (20 атмосфер + «Выкл»):** Дождь, Зима, Рассвет, Пыль, Сакура, Затмение, Метеоры, Кровавая луна, Сияние, Туманность, Галактика, Чёрная дыра, Гроза, Пекло, Лето, Мороз, Солнце, Синтвейв, Пустота, Гигант.
- **Собственные GLSL-шейдеры** (OpenGL 3.2 / GLSL 1.50): многослойные объёмные облака, туман, лучи солнца, мокрый асфальт и SSR-лужи, bloom, цветокоррекция, линзовые капли, звёзды, сияние, туманности, планеты, чёрная дыра.
- **12 отдельных шейдеров-аддонов** (вкладка «Шейдеры»): Bloom, виньетка, цветокоррекция, God Rays, объёмный туман, капли на экране (доп.), SSR-лужи и отражения, светлячки, звёздное небо, северное сияние (доп.), туманность (доп.), неоновая сетка. Конфликтующие с текущим режимом строки блокируются замком с пояснением в футере.
- **180+ настроек**: у каждого режима свои ползунки и тумблеры, 14 ползунков во вкладке «Эффекты».
- **Компактный непіксельный ClickGUI на L**: панель 900×520 (≈58%×62% экрана, без затемнения фона), 5 вкладок, карточки режимов, кнопка «›» для перехода в настройки, тумблеры с небольшим скруглением, векторные иконки, сглаженный шрифт; запоминает последнюю вкладку.
- **Локализация на все 142 языка из встроенного списка Minecraft** (Настройки → Язык): вкладки, подсказки, режимы, настройки и причины блокировки. Русский и английский — вручную, остальные — автоматический перевод.
- **Ночная подсветка земли** под тематические небеса: Лето, Солнце, Рассвет, Пыль, Сакура, Пекло, Мороз, Синтвейв и все космические режимы остаются читаемыми ночью; днём рендер не меняется.
- **Настройки** хранятся в `config/aeris-weather.json` и сохраняются автоматически.
- **Только клиент**: на сервере ничего устанавливать не нужно; мод не открывает ссылки и не влияет на геймплей.

## Установка

1. Установите **Fabric Loader** для Minecraft **1.21.10** или **1.21.11**.
2. Положите jar в папку `mods` (Fabric API не обязателен, но совместим).
3. Запустите игру и нажмите **L**, чтобы открыть меню Aeris.

## Сборка

```powershell
# Все поддерживаемые версии (1.21.11, 1.21.10) -> release/
powershell -ExecutionPolicy Bypass -File .\build-all.ps1

# Одна версия
.\gradlew.bat clean build -Pmc=1.21.11
```

Параметры версий лежат в `versions/<mc>.properties`; общие версии загрузчика и мода — в `gradle.properties`.

## English

**Aeris** is a client-side Fabric mod for **Minecraft 1.21.10–1.21.11** (Java 21) with custom sky, weather, cosmos and particle shaders that work **without Sodium or Iris** and need no shaderpacks. It ships 21 modes, a compact non-pixel ClickGUI on **L**, 12 standalone add-on shaders with per-mode conflict locking, 180+ settings, L/RU hand-written localisation plus machine translations for all 142 Minecraft languages, and full night terrain lighting for themed skies.

- **Modes:** Rain, Winter, Sunrise, Dust, Sakura, Eclipse, Meteors, Blood Moon, Aurora, Nebula, Galaxy, Black Hole, Storm, Inferno, Summer, Frost, Solar, Synthwave, Void, Gas Giant + Off.
- **Shaders:** multi-layer volumetric clouds, height fog, sun shafts, wet ground and SSR puddles, lens droplets, bloom, colour grading, stars, aurora, nebula, neon grid.
- **Install:** Fabric Loader for 1.21.10 or 1.21.11, drop the jar into `mods`, press **L** in game.
- **License:** MIT. **Author:** VixoStudio.

## Автор и лицензия / Author & License

- **Автор / Author:** VixoStudio
- **Лицензия / License:** [MIT](LICENSE) — Copyright (c) 2026 VixoStudio
- **Discord (баги и идеи / bugs & ideas):** https://discord.gg/ChRFmkpjKT
