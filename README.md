# SnowMac

![SnowMac. Interactive snowfall over a winter village.](/docs/media/snowmac-cover.jpg)

Snow on your Mac desktop. Roll snowballs, build snowmen, and choose from five winter scenes.

## Download and install

**[Download SnowMac.dmg](https://github.com/babikovasofi/SnowMac/releases/latest/download/SnowMac.dmg)** · [See Releases](https://github.com/babikovasofi/SnowMac/releases/latest)

**macOS 14 or later** · Apple silicon and Intel

1. **Download.** Click **Download SnowMac.dmg** above. If you’re on the release page, look for **SnowMac.dmg** under **Assets**.
2. **Open the installer.** In Finder, open **Downloads** and double-click **SnowMac.dmg**.
3. **Copy SnowMac.** Drag the **SnowMac** icon on the left onto the **Applications** folder on the right.
4. **Start the snow.** In Finder, open **Applications** and double-click **SnowMac**. Click the snowflake by the clock to open its controls.

### macOS says it can’t verify SnowMac

The build is not notarized by Apple, so macOS asks for a one-time confirmation. This is normal for open-source apps without a paid developer account.

1. Double-click SnowMac in **Applications**. When macOS says it can’t verify the app, click **Done**. Don’t click **Move to Trash**.
2. Open **System Settings → Privacy & Security**, scroll to **Security**, click **Open Anyway** next to SnowMac, then confirm with Touch ID or your password.
3. That button stays for about an hour after the failed launch. If it’s gone, double-click SnowMac again, click **Done**, and come back to the same screen.
4. If the button never shows up, run this in Terminal and open SnowMac from Applications:

```sh
xattr -dr com.apple.quarantine "/Applications/SnowMac.app"
```

Also check that **Allow applications from** is set to *App Store and Known Developers*.

<details>
<summary>Установка на русском</summary>

1. **Скачайте файл.** Нажмите [Download SnowMac.dmg](https://github.com/babikovasofi/SnowMac/releases/latest/download/SnowMac.dmg) или выберите **SnowMac.dmg** в разделе **Assets** на странице выпуска.
2. **Откройте установщик.** В Finder откройте **«Загрузки»** и дважды нажмите **SnowMac.dmg**.
3. **Перетащите приложение.** В открывшемся окне перетащите SnowMac слева на папку **Applications («Программы»)** справа.
4. **Запустите снег.** Откройте **«Программы»** в Finder и дважды нажмите SnowMac. Настройки откроются по снежинке в строке меню рядом с часами.

### macOS не даёт открыть SnowMac

Сборка не нотаризована Apple, поэтому macOS просит подтвердить запуск один раз. Для open-source приложения без платного аккаунта разработчика это нормально.

1. Дважды нажмите SnowMac в **«Программах»**. Когда macOS скажет, что не может проверить приложение, нажмите **«Готово»**. Кнопку **«Удалить в Корзину»** не нажимайте, иначе приложение исчезнет.
2. Откройте **«Системные настройки» → «Конфиденциальность и безопасность»**, прокрутите до раздела **«Безопасность»**, нажмите **«Всё равно открыть»** рядом с SnowMac и подтвердите через Touch ID или пароль.
3. Кнопка живёт примерно час после неудачного запуска. Если её нет, запустите SnowMac ещё раз, нажмите «Готово» и вернитесь на тот же экран.
4. Если кнопка так и не появилась, выполните в Терминале и откройте SnowMac из «Программ»:

```sh
xattr -dr com.apple.quarantine "/Applications/SnowMac.app"
```

Ещё проверьте, что в разделе «Безопасность» стоит «App Store и известные разработчики».

</details>

To launch SnowMac when you sign in, add it under **System Settings → General → Login Items & Extensions → Open at Login**.

## License and contributions

SnowMac is licensed under the [GNU General Public License v3.0 only](LICENSE). If you distribute a modified version, provide its corresponding source code under the same license. Third-party material with its own license remains subject to those terms.

See [Contributing](CONTRIBUTING.md) to report bugs or send changes.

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
