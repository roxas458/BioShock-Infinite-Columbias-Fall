# BioShock Infinite: Columbia’s Fall

**Fairhaven District · 1912 · 0.1.0-pre.2**
Unofficial survival FPS for Windows x64. Play offline or with up to three friends. Built with Godot 4.7.2.

The last airship has forty seats. Dispatch says the passengers are already aboard. A voice on a recording at the Bellevue Hotel tells a different story.

[Windows builds](https://github.com/roxas458/BioShock-Infinite-Columbias-Fall/actions/workflows/windows.yml?query=branch%3Afairhaven-alpha) · [In-engine screenshots](https://github.com/roxas458/BioShock-Infinite-Columbias-Fall/tree/fairhaven-alpha/docs/screens) · [Changelog](CHANGELOG.md) · [Roadmap](ROADMAP.md)

## Запуск в Windows

1. Распакуйте архив целиком. Запустите `ColumbiasFall.exe` из папки с `ColumbiasFall.pck`. Устанавливать Godot для игры не нужно.
2. Выберите **Settings → Language → Русский**. Язык субтитров меняется отдельно в том же меню.
3. Откройте **Игра → Выбор персонажа** или сразу начните **Одиночную игру**. На подготовку есть 105 секунд. Нажмите **G**, чтобы проголосовать за досрочное начало волны.
4. Переживите три волны. После последней доберитесь до северной пристани за 126 секунд. Все выжившие должны простоять у отметки вместе три секунды.

### Как играть вместе

Все участники должны использовать одну версию. Для игры через Radmin VPN или ZeroTier сначала войдите в одну доверенную сеть. Для обычной локальной сети VPN не требуется.

1. Ведущий выбирает **Игра → Создать игру**. Разрешите входящие подключения к игре по **UDP 28712** в вашей сети. Используйте IPv4 ведущего из нужного сетевого адаптера.
2. Остальные выбирают **Игра → Подключиться**, вводят IPv4 ведущего без номера порта и нажимают Enter. Адрес `127.0.0.1` работает только на том же компьютере.
3. Каждый игрок, включая ведущего, выбирает **Готовность**. Ведущий нажимает **Начать дежурство**.
4. При обрыве связи снова подключитесь к тому же ведущему с тем же профилем. Состояние хранится в памяти до окончания сессии. Если ведущий выйдет, сессия завершится. В сетевой игре меню Esc не останавливает бой.

### Управление

| Клавиши по умолчанию | Действие |
| --- | --- |
| WASD, Shift, Ctrl, пробел | Движение, бег, приседание, прыжок |
| ЛКМ, ПКМ, R | Атака, прицеливание, перезарядка |
| 1–5, колесо мыши | Револьвер, пистолет-пулемёт, дробовик, винтовка, дубинка |
| Q, C | Применить или сменить способность. Разряд оглушает, огонь поражает группу |
| E | Обыск, автомат, запись, пульт, рельс или помощь раненому |
| X / E / ЛКМ при обыске | Взять всё. B / Esc / ПКМ закрывают список |
| Стрелки вверх и вниз, Enter | Выбор и покупка в автомате. Можно щёлкнуть по товару |
| Shift, Ctrl, пробел на рельсе | Ускориться, замедлиться, спрыгнуть |
| G, T, Tab | Готовность к волне, метка для отряда, деньги и оставшиеся жизни |
| J | Повторить найденную запись |
| F6, F8, F10 | Осмотреть персонажа при подготовке, записать отчёт, скрыть или вернуть интерфейс |

У каждого две жизни. Пока кто-то в строю, у товарищей есть 16 секунд на помощь. После потери последней жизни можно наблюдать за уцелевшими. К содержимому ящиков имеет доступ весь отряд. Кто первым забрал припасы, тот их и получит.

### Что найти в районе

* В глубине участка слева есть деревянная кабинка. Возьмите второе оружие, подойдите к шкафчику и нажмите **E**, чтобы увидеть обыск. Автоматы находятся по обе стороны выхода из участка.
* Слева от выхода можно зацепиться за рельс. Он ведёт к северной пристани.
* Справа от площади в гостинице «Бельвю» найдите запись Норы Белл. В здании Franklin Exchange на противоположной стороне переведите стрелку за 25 солей. Охраняйте пульт 10 секунд, чтобы отправить вагон с сорока пассажирами. Пока рядом никого нет, прогресс убывает. Участники получают по 30 монет.

## English quick start

Extract the entire Windows archive. Keep `ColumbiasFall.exe` next to `ColumbiasFall.pck`. Choose **Game → Single Player** or **Game → Host Game**. Friends on the same LAN or trusted private network choose **Game → Join Game** and enter the host’s IPv4 address. Allow inbound **UDP 28712** on the host. Everyone selects **Toggle ready**, then the host selects **Start patrol**. Use the same build on all PCs.

Use WASD to move, Shift to run, Ctrl to crouch and Space to jump. Use the mouse to shoot and aim, R to reload and 1–5 to choose a weapon. C selects an ability and Q casts it. Use E to interact, revive, board a rail or listen to the dispatcher. Use X to take all and B to cancel. Press G to vote for the next wave, T to mark a spot, Tab for squad information and J to replay the recording.

Survive three waves, then gather all survivors at North Terminal for three seconds. The optional hotel rescue requires 25 salts and ten seconds at the switch inside Franklin Exchange. The first operational area includes the station, the square, the hotel, the exchange and the north pier.

## Build and verification

On GitHub, sign in, open a successful **Fairhaven Windows x64** run on `fairhaven-alpha` and download **ColumbiasFall-Windows-x64** under Artifacts. Artifacts expire after 30 days. Rebuild any saved revision with Godot **4.7.2 stable** and its matching Windows x86_64 export templates.

From the repository root with Godot on PATH, use a Bash shell on Linux for these commands.

```bash
godot --headless --editor --import
godot --headless --script res://tests/patrol_test.gd
godot --headless --path . tests/interface.tscn
bash tests/network.sh
bash tests/network.sh full
bash tests/package.sh
```

Open `project.godot` in the matching editor and press F5 to play. On a desktop, `godot --path . --resolution 1920x1080 --fixed-fps 30 tests/gallery.tscn` captures the game viewport. The gallery stages camera positions, inventory and time of day to make visual checks repeatable. It overwrites the corresponding files in `docs/screens/`.

## Scope of this build

This is a short pre-alpha patrol. The station, exchange and hotel have playable ground-floor interiors. Other city blocks are scenery. The final boarding step is a timed rally at the pier. The passenger count is a story outcome. Controller support covers menus, looting and the shop. Use a keyboard and mouse for combat.

Both ENet tests run one host and three clients on the same machine. The first checks a mid-wave reconnect and the split rescue objective. The second uses movement, purchases, looting, shooting and ready votes to play all three waves and bring four officers to the pier. Run them sequentially because they use the same UDP port. Real VPN latency and graphics performance on player hardware still need testing. Press **F8** in a patrol to save a report in `%APPDATA%/Godot/app_userdata/Columbia's Fall/FrameReport.txt`. Reduce 3D scale or disable shadows in **Settings → Graphics** if needed.

This is an independent fan project. The project’s own code is distributed under [MIT](LICENSE). See [third-party credits and licenses](THIRD_PARTY.md) for asset provenance, licensing and rights in the original franchise.
