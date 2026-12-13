# 1. Oddball in one page

Read this first. The other three files go deeper: [Flutter app](02-flutter-app.md), [API and database](03-api-and-database.md), [viva questions](04-viva-questions.md). For a clickable map of every file and class, open [`graphify-out/graph.html`](../../graphify-out/graph.html) in a browser.

## What it is

Oddball is a pass-the-phone party game app. One phone, 2 to 12 friends. The app is the host: it deals secrets, runs turns, judges guesses, keeps score and picks the next game.

It has three parts:

```mermaid
flowchart LR
  Phone["Flutter app (Android)<br/>screens, games, GetX controllers"]
  API["ASP.NET Core Web API<br/>Azure App Service"]
  DB[("PostgreSQL<br/>Aiven")]
  Bundled["Bundled content<br/>app/assets/content"]
  Phone -- "HTTPS + JSON" --> API
  API -- "EF Core" --> DB
  Bundled -. "first launch / offline" .-> Phone
```

| Part | Folder | Runs where | Job |
| --- | --- | --- | --- |
| Flutter app | `app/` | the phone | Everything the players see and do |
| Web API | `api/` | Azure App Service (Free F1, UAE North) | Sends content updates, stores word packs and usage events |
| Database | (Aiven cloud) | PostgreSQL | Stores content, custom packs, share codes, usage stats |
| Content | `content/` | JSON files | The cards, questions and number ranges (the "product") |

## How a game night works (the full flow)

1. **App starts** (`main.dart` → `app/bootstrap.dart`). It registers services and controllers with GetX (dependency injection), loads settings and saved groups from SharedPreferences, loads the bundled content, then starts a background sync with the API.
2. **Home** (`screens/home_screen.dart`). Pick or create a group, then tap **Start a game night** or a game tile.
3. **Who's playing** (`screens/players_screen.dart`). Add names. The group is saved automatically.
4. **Up next** (`screens/game_host_screen.dart`). Shows the game's art, options (roles, difficulty, rounds) and How to play cards.
5. **The game** (`games/<game>/..._game.dart`). Each game is a small state machine of phases: pass the phone → private reveal → talk/guess → reveal → scores. It reads content through `ContentPicker` and rules from `logic/`.
6. **Results** (`screens/block_summary_screen.dart`). Raw scores turn into night points (5/3/1) in `NightController`. The autopilot (`logic/autopilot.dart`) picks the next game.
7. **End night** saves the night to History (SharedPreferences).

Meanwhile, `SyncService` asks the API "what changed since my version?" and downloads only new or edited cards. `EventOutbox` uploads anonymous usage events (which cards were skipped) so the API can make bad cards appear less often.

## Numbers you can quote

| Thing | Count |
| --- | --- |
| Main screens | 9: Home, Who's playing, Up next / game host, Results, All games, History, Word packs, Pack editor, Settings |
| Game screens | 12 games, built from 13 game files (Guess the Number has 2 formats) |
| Pop-ups / overlays | How to play cards, group options sheet, burger menu drawer, dialogs (delete, import pack, game menu) |
| Dart files | 70 in `app/lib` |
| Unit and widget tests | 93 (`flutter test`) |
| API endpoints | 17 across 5 controllers, plus `/health` |
| Database tables | 14 |
| Content items | about 1,750 (decks, prompts, phrases, word pairs, number themes) |
| Commits | 190+ on `main` |

## Why there is an API and a database at all

The app works offline: all content ships inside the APK. The API and database add four things an offline app cannot do:

1. **New content without a new APK.** Edit a deck on the server; every phone downloads only the changed cards on next launch (versioned deltas).
2. **Sharing word packs between phones.** You make a pack; the API saves it in Postgres and returns a six-letter share code; a friend types the code and downloads your pack.
3. **Learning from play.** Phones upload anonymous events ("this card was skipped"). The API turns them into item weights, so boring cards come up less.
4. **One source of truth.** The same `content/packs/*.json` files are imported into the database and bundled in the app.

## Where things live

```
app/lib/
  main.dart            start the app (MaterialApp via GetMaterialApp)
  app/                 bootstrap (dependency injection) + theme (colours, fonts, dark mode)
  controllers/         GetX controllers: settings, groups, night (scores), packs
  services/            API client, sync, content repository, storage, sound, microphone
  models/              plain Dart classes: Player, GameInfo, NumberTheme, CustomPack ...
  logic/               pure rules with unit tests: scoring, Undercover roles, autopilot, spice
  games/               one folder per game + the catalogue and registry
  screens/             the 9 main pages
  widgets/             reusable UI: BigButton, PressScale, HowToPlay, InkFrame ...
api/src/PartyGames.Api/
  Program.cs           startup: DI registrations, middleware, map controllers
  Controllers/         HTTP endpoints (Catalog, Content, CustomPacks, Usage, Admin)
  Contracts/           DTOs (request/response shapes)
  Services/            business logic (CustomPackService, ContentImportService ...)
  Data/                repository interfaces + EF Core and in-memory implementations
  Models/              entity classes = database tables
content/               the JSON packs + Node generator and validator
```
