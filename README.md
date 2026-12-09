<p align="center">
  <img src="docs/media/snowmac-cover.jpg" alt="SnowMac: snowfall over a winter village at dusk" width="100%">
</p>

<p align="center">❄ &nbsp; ✦ &nbsp; ❄</p>

<p align="center"><strong>Let it snow on your Mac.</strong><br>
Watch snow pile up on your windows and Dock, then roll it into a snowball.</p>

<p align="center">
  <a href="https://github.com/babikovasofi/SnowMac/releases/latest/download/SnowMac.dmg"><img src="docs/media/download.svg" width="228" height="48" alt="Download SnowMac.dmg"></a>
  <a href="https://github.com/babikovasofi/SnowMac/releases/latest"><img src="docs/media/releases.svg" width="152" height="48" alt="Latest release"></a>
</p>

<p align="center"><sub>macOS 14+ · Apple silicon and Intel · <a href="LICENSE">GPL-3.0</a></sub></p>

<p align="center"><a href="https://github.com/babikovasofi/SnowMac/releases/latest/download/SnowMac.dmg">Download DMG</a> · <a href="#five-winter-scenes">Explore the scenes</a> · <a href="#download-and-install">Installation</a> · <a href="#установка-на-русском">Установка на русском</a></p>

---

## What you get

- Snow settles on the wallpaper, window tops, and the Dock, and stays where it lands.
- Roll snowballs, stack snowmen, and throw snowballs at them.
- Call the snowplow and watch it clear the drifts.
- Five winter scenes, each with day and night lighting.
- A snowflake in the menu bar for snowfall intensity, drift depth, scene, and lock.

No account, no telemetry, no network requests. The whole scene runs on your Mac.

## Five winter scenes

| | | |
|:--:|:--:|:--:|
| <img src="docs/media/scenes/corner-bakery.jpg" width="240" alt="Corner Bakery"><br><sub>Corner Bakery</sub> | <img src="docs/media/scenes/mountain-cabins.jpg" width="240" alt="Mountain cabins"><br><sub>Mountain cabins</sub> | <img src="docs/media/scenes/town-square.jpg" width="240" alt="Town square"><br><sub>Town square</sub> |
| <img src="docs/media/scenes/railway-station.jpg" width="240" alt="Railway station"><br><sub>Railway station</sub> | <img src="docs/media/scenes/snowy-village.jpg" width="240" alt="Snowy village by day"><br><sub>Snowy village · Day</sub> | <img src="docs/media/scenes/snowy-village-night.jpg" width="240" alt="Snowy village at night with warmly lit windows"><br><sub>Snowy village · Night</sub> |

Every scene comes in day and night lighting. Lighting follows System by default.

## Controls

<p align="center">
  <img src="docs/media/snowmac-panel.png" width="300" alt="SnowMac menu bar panel with snowfall, drift depth, scene picker, and lighting">
</p>

Click the snowflake by the clock. The panel holds snowfall intensity, drift depth, the scene picker, and a lock that keeps the snow running after you step away.

## Download and install

macOS 14 or later, Apple silicon or Intel. One DMG, about 17 MB.

1. **Download.** Open [SnowMac.dmg](https://github.com/babikovasofi/SnowMac/releases/latest/download/SnowMac.dmg). On the release page it also sits under **Assets**.
2. **Open the installer.** In Finder, open **Downloads** and double-click **SnowMac.dmg**.
3. **Copy SnowMac.** Drag the **SnowMac** icon on the left onto the **Applications** folder on the right.
4. **Start the snow.** Open **Applications** and double-click **SnowMac**. The panel waits behind the snowflake by the clock.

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

<a name="установка-на-русском"></a>
<details>
<summary>Установка на русском</summary>

1. **Скачайте файл.** Нажмите [Download SnowMac.dmg](https://github.com/babikovasofi/SnowMac/releases/latest/download/SnowMac.dmg) или выберите **SnowMac.dmg** в разделе **Assets** на странице выпуска.
2. **Откройте установщик.** В Finder откройте **«Загрузки»** и дважды нажмите **SnowMac.dmg**.
3. **Перетащите приложение.** В открывшемся окне перетащите SnowMac слева на папку **Applications («Программы»)** справа.
4. **Запустите снег.** Откройте **«Программы»** в Finder и дважды нажмите SnowMac. Панель откроется по снежинке в строке меню рядом с часами.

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

Open `SnowMac.xcodeproj` and run the SnowMac scheme in Xcode. To test:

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

---

<p align="center">
  <sub>🎄 Made for the holidays. Merry Christmas and a snowy New Year.</sub>
</p>
