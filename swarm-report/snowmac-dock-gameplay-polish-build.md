# SnowMac — правки по семи скриншотам

План: [snowmac-dock-gameplay-polish-plan.md](snowmac-dock-gameplay-polish-plan.md). База: `206107a`. Три этапа, по коммиту на этап в `main`.

## Что сделано

**Этап 1. Геометрия Dock и игра.**
- `DockGeometryProvider` берёт точные границы окна Dock из Quartz без лишнего расширения. Список иконок из Accessibility остаётся запасным источником. Свёрнутые окна считаются через `kAXMinimizedAttribute`, а не по числу окон вне экрана.
- `SnowSurface.reshape` пересчитывает колонки по нормализованной координате и интерполирует глубину. Профиль не теряет форму при изменении ширины Dock.
- `SnowWorld` переносит лежащие тела и стопки на новую кромку Dock, отпускает их при скрытии Dock, добавляет локальный бугорок при сильном ударе и держит снежок на Dock, когда его отпечаток перекрывает кромку.
- `SnowGame` гасит скорость при мягком отпускании, чтобы укладка отличалась от броска.
- `SnowGameWindows` поднимает игровые тела над Dock, сужает переход сугроба у Dock и оставляет иконки кликабельными.

**Этап 2. Панель и обои.**
- `NSPopover` заменён на `SnowMacPanel` с явным кадром. Панель считается по экрану кнопки, не выходит за `visibleFrame`, не заходит под строку меню.
- Добавлена кнопка закрытия. Escape, повторный клик по снежинке и клик вне панели закрывают её.
- Фон панели непрозрачный. Превью сцены ограничено 64×40. Lighting вынесен в отдельный блок на системном фоне.
- Выбранная сцена остаётся на рабочем столе за окнами, пока снег на паузе. `Current wallpaper` убирает слой. `teardown` закрывает все слои при выходе.

**Этап 3. Снегоуборщик и сдача.**
- У машинки своя фара, отвал и вал снега. Слой машины выше Dock, клики по Dock не перехватываются.
- Прогон регрессии, мутаций, отчёт и рендер-скриншоты.

## Файлы

- `Sources/SnowMac/Desktop/{DockGeometry,DisplaySnow,OverlayCoordinator,SnowGameWindows}.swift`
- `Sources/SnowMac/Simulation/{SnowWorld,SnowGame,SnowSurface}.swift`
- `Sources/SnowMac/App/SnowMacApp.swift`
- `Sources/SnowMac/Menu/StatusPanel.swift`
- `Sources/SnowMac/Rendering/SnowGameArt.swift`
- Тесты: `DockGeometryTests`, `DisplayGeometryTests`, `SnowWorldTests`, `SnowGameTests`, `SnowSceneTests`.

## Проверки

```sh
xcodebuild test -project SnowMac.xcodeproj -scheme SnowMac \
  -destination 'platform=macOS' -derivedDataPath .build/xcode
```

```text
Executed 83 tests, with 0 failures (0 unexpected)
** TEST SUCCEEDED **
```

`git diff --check` чистый.

Мутации: [snowmac-dock-gameplay-polish-mutation.md](snowmac-dock-gameplay-polish-mutation.md). 8 из 12, 67% при пороге 60%. Выжили правки, которые не меняют поведение на проверенных путях: `isMovable`, `defer`, граница кеша Dock, равенство правого края Dock.

## Скриншоты

Живой снимок экрана macOS заблокирован разрешением Screen Recording, UI-скрипты через Accessibility тоже запрещены. Вместо них тест `testRenderedSnapshotsForReview` рендерит настоящие вьюхи в PNG:

- [dock-after.png](screenshots/dock-after.png) — шапка заканчивается на границах Dock, боковые сугробы ниже.
- [plow-after.png](screenshots/plow-after.png) — машина перед Dock, вал снега, фара.
- [panel-after.png](screenshots/panel-after.png) — панель с ограниченным превью, отдельным Lighting и кнопкой закрытия.

Снимки детерминированные, без реального рабочего стола и иконок Dock.

## Ручная приёмка

Не проверено автоматически:

- Dock при наведении с увеличением, автоскрытие, смена размера и стороны.
- Вырез экрана и короткий второй дисплей.
- Живые жесты: катание, укладка, бросок, лопата, снегоуборщик.
- Реальный Finder поверх сцены и перекрытие окон.
- Смена Spaces и отключение второго дисплея.

## Ограничения

- Пункт 2.3 плана (пять новых пар иллюстраций) не выполнен по решению пользователя. Текущие пять пар оставлены.
- Если Quartz не отдаёт окно Dock, ширина берётся из Accessibility или оценки. Точность зависит от системы.
- Снег на виджетах не менялся.

## Сценарии F01–F14

| ID | Статус |
|---|---|
| F01, F13 | Сцена и обои: тест `testHidingSnowKeepsTheSceneBehindApps`, ручной прогон нужен |
| F02, F03 | Глубина и снегопад: существующие тесты `SnowWorldTests`, без изменений |
| F04, F05 | Осыпание и пауза: `SnowWorldTests`, `DisplayGeometryTests` |
| F06 | Замок: `SnowWorldTests`, `SnowGameTests`, `SnowInputTests` |
| F07 | Выход: `teardown` в `DisplaySnow`, тест на слои |
| F08 | Удар и бугорок: `testHardLandingLeavesALocalMoundAndFarColumnsStayPut` |
| F09 | Катание на Dock: `testRollingBallStaysOnDockWhenItsFootprintOverlaps` |
| F10 | Лопата: `testShovelClearsProfileAndPilesSnowAhead` |
| F11, F12 | Панель: `testPanelFrame*`, `testPanelIsKeyableShadowedAndNotMain`, ручной прогон нужен |
| F14 | Машина: `testPlow*`, слой проверен кодом |
