# Oddball

<p align="center">
  <a href="https://github.com/Alrayyanumar56/oddball/releases/latest"><img alt="Download the APK" src="https://img.shields.io/badge/Download-Android%20APK-FF5A36?style=for-the-badge&logo=android&logoColor=white"></a>
  <br><sub>Android phones · open the file and allow “Install unknown apps”</sub>
</p>

<p align="center">
  <a href="app/"><img alt="Flutter and Dart" src="https://img.shields.io/badge/Flutter-Dart%203.14-FF5A36?style=for-the-badge&logo=dart&logoColor=white&labelColor=1E2140"></a>
  &nbsp;
  <a href="https://oddball-api-hma0cwarcyf5dtbg.uaenorth-01.azurewebsites.net/swagger/index.html"><img alt="Live API (Swagger)" src="https://img.shields.io/badge/API-Live%20Swagger-FF5A36?style=for-the-badge&logo=swagger&logoColor=white&labelColor=1E2140"></a>
  &nbsp;
  <a href="docs/study/03-api-and-database.md#the-database-14-tables-dataefappdbcontextcs"><img alt="Database: PostgreSQL on Aiven" src="https://img.shields.io/badge/Database-PostgreSQL%20(Aiven)-FF5A36?style=for-the-badge&logo=postgresql&logoColor=white&labelColor=1E2140"></a>
</p>

<p align="center"><img src="docs/trailer.gif" alt="Oddball 20-second trailer: party games for one phone" width="720"><br><a href="https://raw.githubusercontent.com/Alrayyanumar56/oddball/main/docs/trailer.mp4"><b>⬇ Download the trailer with sound (MP4, 4 MB)</b></a></p>

### 40-second demo

A full round of Odd One Out, tapped through on the phone: start a night, deal the secrets, vote, score.

<p align="center"><a href="https://raw.githubusercontent.com/Alrayyanumar56/oddball/main/docs/demo.mp4"><img src="docs/screenshots/demo-poster.jpg" alt="Oddball 40-second demo: It deals the secrets" width="720"></a><br><a href="https://raw.githubusercontent.com/Alrayyanumar56/oddball/main/docs/demo.mp4"><b>⬇ Download the 40-second demo (MP4, 13 MB)</b></a></p>

| Link | Where |
| --- | --- |
| 🎬 Trailer | [`docs/trailer.gif`](docs/trailer.gif) (plays here) · [MP4 with sound](https://raw.githubusercontent.com/Alrayyanumar56/oddball/main/docs/trailer.mp4) |
| 🎥 40-second demo | [MP4 with sound](https://raw.githubusercontent.com/Alrayyanumar56/oddball/main/docs/demo.mp4) |
| 🎯 Dart / Flutter app | [`app/`](app/) (entry point [`app/lib/main.dart`](app/lib/main.dart)) |
| 🌐 Live API | [Swagger UI](https://oddball-api-hma0cwarcyf5dtbg.uaenorth-01.azurewebsites.net/swagger/index.html) · [Scalar docs](https://oddball-api-hma0cwarcyf5dtbg.uaenorth-01.azurewebsites.net/docs) · [health check](https://oddball-api-hma0cwarcyf5dtbg.uaenorth-01.azurewebsites.net/health) |
| 🗄️ Database | PostgreSQL on [Aiven](https://aiven.io/postgresql) (private; connection string lives only in Azure app settings). Schema: [14 tables](docs/study/03-api-and-database.md#the-database-14-tables-dataefappdbcontextcs) |

<sub>The API runs on Azure's free tier, so the first request after a quiet spell can take about 30 seconds to wake it.</sub>

Party games for one phone. Add your friends, tap **Start a game night**, and pass the phone round: Oddball deals the secrets, runs the turns, judges the guesses, keeps the score and picks the next game.

> Mobile Application Development, Project 2 (Fall 2026), Riphah International University. Flutter Android app + ASP.NET Core Web API + PostgreSQL.

## Screenshots

| Home | Up next | How to play | Secret |
| --- | --- | --- | --- |
| ![Home](docs/screenshots/home.png) | ![Up next](docs/screenshots/up-next.png) | ![How to play](docs/screenshots/how-to-play.png) | ![Secret](docs/screenshots/secret.png) |

| Vote | Results | Settings | Dark mode |
| --- | --- | --- | --- |
| ![Vote](docs/screenshots/vote.png) | ![Results](docs/screenshots/results.png) | ![Settings](docs/screenshots/settings.png) | ![Dark mode](docs/screenshots/home-dark.png) |

_Captured on a Pixel 8 Pro from the 1.0.1 build. Each game carries its own colour; dark mode is a switch in Settings._

## What it does

- **12 games, 2 to 12 players.** Guess the Number (money, salary, age, weight; Hot Seat or Everyone Holds), Guess It (11 decks), Odd One Out (Undercover with Mr. White and number rounds), Reverse Audio Battle, Stop the Timer, Poison Pass, Word Chain, Math Rush, and the duo games Number Duel, Don't Eat the Poison, Math Duel and Word Chain Duel.
- **Game night autopilot.** One button starts a night with your saved group; the app picks a game that fits the group size and alternates the energy (talk, bluff, reflex, audio).
- **Per-game setup.** Choose how many Undercovers and Mr. Whites, a difficulty (Easy to Extra hard) for the timer, word and maths games, and how many rounds.
- **How to play cards.** Illustrated, swipeable, skippable; shown once per game, then on the `?` button.
- **Real content.** Question tips, number ranges with real extremes, decks of real people, places, foods and jobs; Roman Urdu content for Pakistan; local money (lakh and crore) and units; family mode hides adult cards.
- **Your own word packs**, shared between phones with a six-character code (stored in the API's database).
- **Music, sound effects and haptics**, each switchable. **Light and dark themes.**
- **Never waits for the network.** Content ships inside the app; the API delivers new and updated cards in the background.

## Architecture

```
Flutter app (GetX)  ── HTTPS/JSON ──>  ASP.NET Core Web API (Azure App Service)  ──EF Core──>  PostgreSQL (Aiven)
  screens, games,                        endpoints -> services -> repositories
  controllers, services                  (interfaces + dependency injection)
```

| Layer | Stack | Lives in |
| --- | --- | --- |
| App | Flutter 3.50 (Android), Dart 3.14, GetX, http, shared_preferences, path_provider, record, audioplayers | `app/` |
| API | ASP.NET Core Web API (.NET 10), minimal APIs, EF Core 10, rate limiting, OpenAPI | `api/` |
| Database | PostgreSQL on Aiven (production), SQLite (local) | set in Azure app settings |
| Hosting | Azure App Service Free F1, UAE North; GitHub Actions keeps it warm | `.github/workflows/keep-warm.yml` |
| Content | JSON packs, validated and versioned | `content/` |

### API endpoints (`/api/v1`)

| Endpoint | Purpose |
| --- | --- |
| `GET /health` | Liveness check |
| `GET /catalog`, `GET /regions` | Games, deck versions, regions (currency, number style, units) |
| `GET /decks/{key}?since=`, `/word-pairs`, `/phrases`, `/prompts`, `/number-themes` | Content deltas: only what changed since the app's version |
| `POST /events`, `GET /item-weights` | Anonymous usage events; which cards get skipped, to weight future deals |
| `GET/POST/PUT/DELETE /custom-packs`, `GET /custom-packs/code/{shareCode}` | Full CRUD for player-made word packs and share codes |
| `POST /admin/packs/import` | Imports content packs (needs the admin key) |

## Run it

**App** (Android phone with USB debugging, from `app/`):

```bash
flutter pub get
flutter run --release
```

**API locally** (from `api/src/PartyGames.Api`, uses SQLite):

```bash
dotnet run    # http://localhost:5080
```

**Build an APK to share:** `flutter build apk --release` → `app/build/app/outputs/flutter-apk/app-release.apk`.

**Content:** edit `content/packs/`, then `node content/generate_prompts.mjs` and `node content/validate_content.mjs`; copy the changed files to `app/assets/content/`.

**Tests:** `flutter test` (93 tests: scoring, rules, generators, widgets) and `python api/tests/smoke_test.py` against a running API.

## Documentation

- **Study guide** (start here): [`docs/study/01-overview.md`](docs/study/01-overview.md), then the [Flutter app](docs/study/02-flutter-app.md), [API and database](docs/study/03-api-and-database.md) and [viva questions](docs/study/04-viva-questions.md)
- Code map: [`graphify-out/graph.html`](graphify-out/graph.html) (download and open in a browser) and [`graphify-out/GRAPH_REPORT.md`](graphify-out/GRAPH_REPORT.md)
- Design system: [`DESIGN.md`](DESIGN.md)
- Handoff and project status: [`HANDOFF.md`](HANDOFF.md)
- Course requirement mapping: [`docs/course-requirements.md`](docs/course-requirements.md)
- Report material and CCPC matrix: [`docs/report-notes.md`](docs/report-notes.md)
- Per-part notes: [`app/README.md`](app/README.md), [`api/README.md`](api/README.md), [`content/README.md`](content/README.md)
