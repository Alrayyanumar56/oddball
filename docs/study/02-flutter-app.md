# 2. The Flutter app, file by file

## How the app is built (the big idea)

- **Screens** show things. **Controllers** (GetX) hold state that several screens share. **Services** talk to the outside world (API, disk, speaker, microphone). **Logic** files hold the rules as plain Dart with no Flutter, so they can be unit-tested.
- **GetX** does three jobs: state (`.obs` values + `Obx` widgets rebuild when they change), navigation (`Get.to`, `Get.off`, `Get.back`) and dependency injection (`Get.put` once in `bootstrap.dart`, `Get.find` anywhere).
- **Each game is a state machine.** A game screen keeps a `_phase` enum (e.g. `deal → pass → reveal → clue → vote → result`) and `setState` moves between phases. `PhaseSwitcher` fades each phase in.

## Startup

| File | What it does |
| --- | --- |
| `main.dart` | `main()` → `Bootstrap.init()` → `runApp(OddballApp)`. `GetMaterialApp` with the theme and `HomeScreen`; locks portrait. |
| `app/bootstrap.dart` | **Dependency injection.** `Get.put` for StorageService, SettingsController, ContentRepository, ApiClient, EventOutbox, ContentPicker, AudioService, SoundService, Groups/Night/Packs controllers, SyncService. Starts a background sync. |
| `app/theme.dart` | `AppColors` (cream + candy, dark mode via `AppColors.dark`, game accent), `GameStyle` (one colour + art per game), `Motion` (durations, curves), `AppTheme.current` (`ThemeData`). |

## Controllers (shared state)

| File | Holds |
| --- | --- |
| `settings_controller.dart` | Region, Roman Urdu, family mode, dark mode, music, sounds, vibration, rounds, difficulty per game, Odd One Out role counts, tutorials seen. Saves to SharedPreferences. |
| `groups_controller.dart` | Saved player groups: create, update, touch (most recent first), delete. |
| `night_controller.dart` | Tonight's players, night points, played games, autopilot `nextGame()`, `finishBlock()` turns raw scores into 5/3/1, history. |
| `packs_controller.dart` | Your custom word packs; CRUD through the API with an offline queue. |

## Services (outside world)

| File | Does |
| --- | --- |
| `api_client.dart` | `http` calls to the API with a 45 s timeout and an install id header; throws `ApiException`. |
| `sync_service.dart` | Downloads content deltas; retries 3 times, then every 3 minutes and when the app resumes. |
| `content_repository.dart` | Loads bundled JSON from `assets/content`, applies deltas from the API, caches to a file. |
| `content_picker.dart` | Deals a card for a game using a saved shuffle bag (no repeats) and item weights. |
| `event_outbox.dart` | Queues usage events and uploads them in batches. |
| `storage_service.dart` | Thin wrapper over **SharedPreferences** (JSON in, JSON out) + the install id. |
| `audio_service.dart` | Microphone recording (`record`) and playback for Reverse Audio. |
| `sound_service.dart` | Music loops and sound effects (`audioplayers`), pauses in the background. |

## Logic (pure Dart, unit-tested in `test/logic`)

`scoring.dart` (rank points, 5/3/1 placement, ties share), `hot_seat_rules.dart` (higher/lower, hit tolerance, hit bonus), `everyone_holds_rules.dart` (duel; ties are a draw), `undercover.dart` (role counts, dealing, clue order, who wins), `autopilot.dart` (next game), `spice.dart` (chance of wild/chaos cards), `number_generator.dart`, `region_format.dart` (lakh/crore, currency), `shuffle_bag.dart`, `math_problems.dart`, `validators.dart`, `wav_reverse.dart` (reverses a WAV file byte by byte).

## Models

`player.dart` (Player, PlayerGroup), `game_info.dart`, `content.dart` (DeckItem, WordPair, TextEntry), `number_theme.dart`, `region.dart`, `custom_pack.dart`, `night.dart` (NightRecord for history). Each has `fromJson` / `toJson`.

## Screens (9)

| File | Page |
| --- | --- |
| `home_screen.dart` | Start button, group chips, illustrated game grid (`CustomScrollView` + `SliverGrid`), burger menu (`Drawer`), group options bottom sheet |
| `players_screen.dart` | Add players (`TextField`), auto-saves the group |
| `game_host_screen.dart` | Up next: hero art, options, rounds, How to play; then hosts the game and sends scores to the night |
| `block_summary_screen.dart` | Night leaderboard with count-up numbers, like/dislike, next game |
| `library_screen.dart` | All games that fit tonight's group (`ListView`) |
| `history_screen.dart` | Past nights and winners |
| `packs_screen.dart`, `pack_editor_screen.dart` | Your word packs: list, create, edit, delete, import by code |
| `settings_screen.dart` | Switches, region dropdown, rounds chips |

## Games (12)

`guess_number/` (Hot Seat + Everyone Holds + shell), `guess_it/`, `odd_one_out/`, `reverse_audio/`, `stop_timer/`, `poison/` (Poison Pass + Don't Eat the Poison), `number_duel/`, `word_chain/` (+ duel), `math/` (Math Rush, Math Duel). `game_catalog.dart` lists them; `game_registry.dart` maps a key to its widget; `game_context.dart` gives every game the players, content, settings and an `onComplete(scores)` callback.

## Widgets (reusable)

`big_button.dart` (chunky button), `press_scale.dart` (shrink on press + haptic + tap sound), `how_to_play.dart` (PageView cards), `game_options.dart` (steppers, difficulty slider), `ink_frame.dart` (outlined clipped frame), `pass_phone.dart` (hold-to-reveal secret), `number_keypad.dart`, `option_chips.dart`, `sticker_text.dart` (secret on a highlighter), `player_avatar.dart`, `count_up_text.dart` (animated numbers, staggered lists), `game_scaffold.dart` (game app bar + game menu), `oddball_logo.dart`.

## Class topics → where they are in this app

| Week / topic | Where | Notes |
| --- | --- | --- |
| 1: Widgets, Stateless vs Stateful, lifecycle | every screen; `initState`/`dispose` in all games (e.g. `stop_timer_game.dart` stops its ticker in `dispose`) | `SoundService` reacts to app lifecycle (`didChangeAppLifecycleState`) |
| 2: MaterialApp, themes, external packages | `main.dart`, `app/theme.dart`, `pubspec.yaml` (get, http, shared_preferences, path_provider, record, audioplayers) | Custom font Bricolage in `assets/fonts` |
| 3–4: Dart basics and OOP | `logic/*.dart`, `models/*.dart`: classes, constructors, getters, `fromJson` factories, enums, records | `GameStyle` getters; `SettingsController extends GetxController` (inheritance) |
| 5–6: Project structure, widget tree | folders above; `main()` returns the app | |
| 7: Scaffold, AppBar, SafeArea, Container, Text, Column, Row, buttons | every screen | RichText is not used |
| 8: Animations | `AnimatedOpacity` (tiles that don't fit, Stop the Timer clock), `AnimatedContainer` (chips, dots, difficulty face), `AnimatedSwitcher` (`phase_switcher.dart`, secret reveal), `AnimatedScale` (`press_scale.dart`), staggered list (`StaggerIn` in `count_up_text.dart`), `Ticker` (timers) | No `AnimatedCrossFade` or explicit `AnimationController` |
| 10: Navigation, Drawer, ListView | `Get.to`/`Get.off`/`Get.back` (GetX wraps Navigator); `Drawer` = burger menu; `ListView` in library, history, packs | No BottomNavigationBar, TabBar or Hero |
| 11: Card, ListView, GridView, Stack, CustomScrollView + slivers | Home grid uses `CustomScrollView` + `SliverGrid`; `GridView` in Poison and Math Rush; `Stack` in tiles and hero | |
| 12: Layouts, Wrap, Chip, gestures | `Wrap` chips, `GestureDetector`/`Listener` (hold to reveal), long press on groups, `Slider`, `PageView` swipe | No Draggable or Dismissible |
| 13: Platform channels | not used directly; plugins (`record`, `audioplayers`, haptics) use them under the hood | |
| 14: Database + API integration | SharedPreferences on the phone; REST API + PostgreSQL in the cloud (instead of Firebase) | See file 3 |
| Outcomes: persistence, web services, sensors, APK | SharedPreferences + file cache; `http` REST; microphone + vibration; release APK on GitHub Releases | No Location/Maps |
