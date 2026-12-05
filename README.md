# SnowMac

![SnowMac. Interactive snowfall over a winter village.](/docs/media/snowmac-cover.jpg)

SnowMac brings interactive snowfall to your Mac desktop. Snow settles on windows and the Dock. Roll it into snowballs, build a snowman, or clear a path with the snowplow. Keep your own wallpaper or choose one of five winter scenes with day and night lighting.

## Download and install

**[Download SnowMac.dmg](https://github.com/babikovasofi/SnowMac/releases/download/v0.1.0/SnowMac.dmg)**

1. Open the latest release. Under **Assets**, click **SnowMac.dmg**.
2. Open **Downloads** in Finder and double-click **SnowMac.dmg**.
3. In the window that opens, drag **SnowMac** onto the **Applications** folder.
4. Open **Applications** in Finder and double-click **SnowMac**. Click the snowflake in the menu bar to adjust the snow.

Requires macOS 14 or later. Supports Apple silicon and Intel Macs.

If macOS says it cannot verify the developer, close the warning. Open **System Settings → Privacy & Security**, then click **Open Anyway** for SnowMac and confirm. This preview has no Apple notarization. [Apple’s instructions](https://support.apple.com/en-us/102445).

<details>
<summary>Установка на русском</summary>

1. Откройте [страницу загрузки](https://github.com/babikovasofi/SnowMac/releases). В последнем выпуске найдите раздел **Assets** и нажмите **SnowMac.dmg**.
2. В Finder откройте папку **«Загрузки»** и дважды нажмите **SnowMac.dmg**.
3. В открывшемся окне перетащите значок **SnowMac** на папку **Applications («Программы»)**.
4. В Finder откройте **«Программы»** и запустите **SnowMac**. Настройки снега открываются по значку снежинки в строке меню.

Если macOS не сможет проверить разработчика, закройте предупреждение. Откройте **«Системные настройки» → «Конфиденциальность и безопасность»**, найдите SnowMac, нажмите **«Всё равно открыть»** и подтвердите запуск. [Инструкция Apple](https://support.apple.com/ru-ru/102445).

</details>

To start SnowMac when you sign in, add it under **System Settings → General → Login Items & Extensions → Open at Login**.

<details>
<summary>Build from source</summary>

Open `SnowMac.xcodeproj` and run the SnowMac scheme in Xcode. To run the tests:

```sh
xcodebuild test -project SnowMac.xcodeproj -scheme SnowMac -destination 'platform=macOS'
```

## Работа в Codex

Откройте новую сессию в корне SnowMac. Codex читает [AGENTS.md](AGENTS.md) и
находит скиллы в `.agents/skills/`. Можно написать обычную задачу или указать
скилл, например `$day`, `$debug` или `$review`.

- **День.** Уточнение при необходимости, план, согласование, реализация,
  проверка. В форме выбора у вариантов есть плюсы и минусы. Если в клиенте
  нет формы, варианты появятся в чате.
- **Ночь.** `$night` согласует бриф, затем работает в отдельном git worktree.
  `$night-stop` завершает работу и собирает отчёт. Публикацию отдельного
  PR для Memory Bank можно включить в бриф.
- **Контекст.** [.memory-bank/index.md](.memory-bank/index.md) хранит
  сведения о проекте. Планы и отчёты сохраняются в `swarm-report/`.
- **Исследование.** `$research` использует веб-поиск. Глубокий режим
  включается явной просьбой и использует Tavily.
- **Остальные скиллы.** Мутационные тесты, новый агент, Steward и дефрагментация
  Memory Bank, транскрибация, редактура и перенос Harness в другой проект.
  Полный список и правила находятся в [AGENTS.md](AGENTS.md).

## Хуки и локальные инструменты

Просмотрите и разрешите хуки в клиенте Codex. В CLI используйте `/hooks`.
В приложении откройте Review hooks в поле ввода или Settings → Hooks.
Хуки используют Bash, Python 3, Git, jq и Perl. При наличии ast-index
SessionStart обновляет индекс в фоне. Настройки тестов и линта находятся
в [.codex/harness/quality.json](.codex/harness/quality.json).
Сбор конкретных доказательств тестирования остаётся частью build и review.

Для Tavily предпочтителен подключённый плагин. Для локального MCP добавьте
ключ по образцу [.env.example](.env.example), включите сервер в
[.codex/config.toml](.codex/config.toml) и откройте новую сессию из корня
проекта. Локальный сервер использует Node.js и npx. Транскрибация использует
локальные зависимости, указанные в
[инструкции транскрибации](.agents/skills/transcribe/references/local-setup.md).

</details>
