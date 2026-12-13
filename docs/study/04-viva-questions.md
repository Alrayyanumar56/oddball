# 4. Likely viva questions, with short answers

Practise saying these out loud. Open the file named in each answer so you can show the code.

## The idea

**What is Oddball?** A party game app for one phone: friends pass it round, and the app deals secrets, runs turns, judges guesses and keeps score. 12 games for 2 to 12 players.

**Why is it useful?** Games like Undercover or "guess the salary" need a host who knows the secret and keeps score. The app is that host, so anyone can run a game night anywhere.

## Flutter

**Stateless vs stateful?** `BigButton` is stateless: it only draws what it is given. `StopTimerGame` is stateful: its `_phase`, stopwatch and ticker change over time, so it uses `setState`. See `widgets/big_button.dart` and `games/stop_timer/stop_timer_game.dart`.

**Widget lifecycle?** `initState` starts things (deal cards, start a ticker); `dispose` stops them (ticker, recorder, timers). `SoundService` also listens to the app lifecycle and pauses music in the background.

**How does navigation work?** GetX wraps Flutter's Navigator: `Get.to()` pushes a page, `Get.off()` replaces the current one (game → results), `Get.back()` pops. The burger menu is a `Drawer`.

**What state management did you use and why?** GetX. Controllers (`GetxController`) hold shared data as `.obs` values; `Obx(() => ...)` widgets rebuild when those values change. It also does dependency injection (`Get.put` in `bootstrap.dart`, `Get.find` anywhere).

**Which animations?** `AnimatedScale` on every button press (`press_scale.dart`), `AnimatedSwitcher` to fade game phases and reveal secrets, `AnimatedOpacity` (timer clock disappears, tiles fade when the group is the wrong size), `AnimatedContainer` (chips, page dots, difficulty face), staggered lists and count-up numbers on the results screen. All respect the phone's "reduce motion" setting.

**Lists and grids?** The home game grid is a `CustomScrollView` with a `SliverGrid`; the poison board is a `GridView`; history and packs are `ListView`s.

**Data persistence on the phone?** SharedPreferences, storing JSON: settings, groups, history, the install id, the event outbox. Downloaded content is cached in a file (`path_provider`).

**Sensors / device features?** Microphone (Reverse Audio records and reverses your voice), vibration (haptics on taps and reveals), speaker (music and sound effects).

**How do you make the APK?** `flutter build apk --release`. It is published as a GitHub Release with a download button on the README.

## API and database

**Why do you need an API if the app works offline?** To update content without a new APK, to share word packs between phones with a code, and to collect anonymous usage stats so bad cards appear less.

**Walk me through one request.** Creating a pack: `PacksController` (app) → `ApiClient.post('/api/v1/custom-packs')` → `CustomPacksController.Create` → `CustomPackService.CreateAsync` (validates the name, makes a share code) → `ICustomPackRepository` → `EfCustomPackRepository` → `CustomPacks` and `CustomPackItems` tables → `201 Created` with the pack JSON.

**What is dependency injection here?** In `Program.cs` services and repositories are registered once; controllers receive interfaces in their constructors. `StorageSetup.cs` chooses Postgres, SQLite or in-memory from configuration without touching the controllers.

**What does the database store?** 14 tables: content (regions, decks, cards, word pairs, phrases, prompts, number themes, ranges, chaos values, the content version), custom packs and their items, and usage events with per-card stats. See file 3.

**How do updates reach the phone?** Every row has a version. The phone sends `?since=<its version>` and gets only changed rows (deltas), including deactivated ones to delete.

**How is it secured?** No passwords: each phone has a random install id. Only the owner can edit or delete a pack (`403` otherwise). Content import needs an admin key. Rate limiting stops spamming. Secrets live in Azure app settings, never in git.

**Where is it hosted?** Azure App Service (Free F1) with PostgreSQL on Aiven. A GitHub Action pings it every 10 minutes so it stays awake; the app waits up to 45 s and retries if it is still waking.

## Testing and process

**How did you test it?** 93 automated Flutter tests (scoring, roles, rules, generators, widgets), a Python smoke test for the API, a Node validator for content, and play-testing on a Pixel 8 Pro.

**What was the hardest bug?** The app showed "offline" because the free Azure server takes about 34 s to wake and the app gave up after 12 s. Fixed with a longer timeout, retries and a keep-warm job.

**What would you do next?** Split the API into Domain / Application / Infrastructure / Api projects, polish the results and history screens, and refresh the Odd One Out word pairs.

## Honest gaps (if asked about topics from class)

Not used: Firebase (a REST API + PostgreSQL does the same job), BottomNavigationBar/TabBar (one main flow, so a drawer fits better), Hero animations, Draggable/Dismissible, writing platform-channel code yourself (the `record` and `audioplayers` plugins use platform channels internally), Location/Maps.
