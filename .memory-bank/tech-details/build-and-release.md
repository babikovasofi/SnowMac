# Сборка и релиз

В репозитории нет скрипта сборки установщика. Все шаги ниже выполняются вручную из корня проекта.

## Тесты

```sh
xcodebuild test -project SnowMac.xcodeproj -scheme SnowMac \
  -destination 'platform=macOS' -derivedDataPath .build/xcode
```

Тестовый прогон перезаписывает снимки в `swarm-report/screenshots/`. Файл `panel-after.png` выходит разным от прогона к прогону, потому что снег в сцене случайный. Эти снимки не коммитить: после прогона вернуть их через `git checkout -- swarm-report/screenshots`.

## Релизная сборка

```sh
xcodebuild -project SnowMac.xcodeproj -scheme SnowMac -configuration Release \
  -destination 'generic/platform=macOS' ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO \
  -derivedDataPath .build/release-<версия> build
```

На выходе универсальное приложение для arm64 и x86_64 с ad-hoc подписью. Нотаризации Apple нет, первый запуск требует «Открыть всё равно» в разделе «Конфиденциальность и безопасность». Версия задаётся в `SnowMac.xcodeproj/project.pbxproj`: `MARKETING_VERSION` и `CURRENT_PROJECT_VERSION` в конфигурациях Debug и Release.

Проверка перед упаковкой:

```sh
APP=.build/release-<версия>/Build/Products/Release/SnowMac.app
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist"
lipo -archs "$APP/Contents/MacOS/SnowMac"
codesign --verify --deep --strict "$APP"
```

Иконка приложения лежит в `Sources/SnowMac/Assets.xcassets/AppIcon.appiconset`. Xcode собирает `AppIcon.icns` и `Assets.car`, ключ `CFBundleIconFile` равен `AppIcon`.

## DMG

В папке сборки лежат `SnowMac.app` и `dmg.json`:

```json
{
  "title": "SnowMac",
  "icon": "../../docs/media/snowmac.icns",
  "background": "../../docs/media/installer-background.png",
  "icon-size": 72,
  "window": { "size": { "width": 600, "height": 400 } },
  "format": "UDZO",
  "contents": [
    { "x": 173, "y": 206, "type": "file", "path": "SnowMac.app" },
    { "x": 427, "y": 206, "type": "link", "path": "/Applications" }
  ]
}
```

Фон окна берётся из `docs/media/installer-background.png` и `@2x`, иконка тома из `docs/media/snowmac.icns`. Внутри тома только приложение и ссылка на «Программы», без дополнительных файлов.

```sh
cd .build/installer-<версия>
npx --yes appdmg dmg.json SnowMac.dmg
```

Проверка установщика: смонтировать, убедиться, что `SnowMac.app` нужной версии и архитектур, что есть `.background/installer-background.tiff`, сравнить `shasum -a 256` с загруженным ассетом.

## Первый запуск у пользователя

Приложение подписано ad-hoc и не нотаризовано, поэтому macOS один раз блокирует запуск. Кнопка «Всё равно открыть» в «Конфиденциальность и безопасность» появляется только после неудачной попытки запуска и живёт около часа. Если человек нажал «Удалить в Корзину» или открыл настройки позже, кнопки не будет. Запасной путь: `xattr -dr com.apple.quarantine "/Applications/SnowMac.app"`.

Полное решение — нотаризация: платный Apple Developer Program, сертификат Developer ID Application, `notarytool submit --wait` и `xcrun stapler staple`. Ad-hoc это не заменяет.

В DMG только приложение и ссылка на «Программы», без HTML-файлов. Инструкция первого запуска остаётся в README.

## Публикация

```sh
gh release create v<версия> --title 'SnowMac <версия>' \
  --notes-file .build/installer-<версия>/release-notes.md \
  --target main .build/installer-<версия>/SnowMac.dmg LICENSE
```

В тексте релиза: что исправлено, три шага установки и предупреждение об отсутствии нотаризации. Ссылка на лицензию указывает на тег релиза. Ассеты: `SnowMac.dmg` и `LICENSE`. После публикации `https://github.com/babikovasofi/SnowMac/releases/latest/download/SnowMac.dmg` отдаёт новый файл, эту ссылку использует README.

## Локальные ловушки

- `SnowMac.xcodeproj` обязателен: `Package.swift` нет, сборка идёт только через xcodebuild.
- `.build/` в `.gitignore`, собранные приложения и DMG в репозиторий не попадают.
- `npx appdmg` при первом запуске скачивает пакет из npm.
