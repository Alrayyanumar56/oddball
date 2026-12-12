# Oddball

![Oddball](docs/brand/wordmark.png)

Turn any gathering into a game night on one phone. Add names, tap Play, and the app deals secrets, runs turns, scores rounds and picks the next game.

> Mobile Application Development, Project 2 (Fall 2026), Riphah International University.

## Repository layout

| Folder | What it holds |
| --- | --- |
| `app/` | Flutter Android app (GetX, http, shared_preferences) |
| `api/` | ASP.NET Core Web API (.NET 10, EF Core, PostgreSQL in production, SQLite locally) |
| `content/` | Launch content packs (JSON) imported into the database and bundled into the app |
| `docs/` | Project notes, report material and run instructions |
| `tools/` | Helper scripts |

## Features

- **12 games** for 2 to 12 players: Guess the Number (money, salary, age, weight), Guess It, Odd One Out, Reverse Audio Battle, Stop the Timer, Word Chain, Poison Pass, Math Rush, and four head-to-head duo games.
- **Autopilot**: picks the next game to fit the group and the mood, so nobody has to choose.
- **Never repeats**: every deck is dealt from a saved shuffle, so a word does not come back until the deck has run out.
- **Gets wilder as the night goes on**: a hidden spice level slowly lets in stranger values and cards; family mode caps it.
- **Local everywhere**: money in lakh and crore for Pakistan and India, millions elsewhere; kg or lb; optional Roman Urdu content.
- **Your own word packs**: create, edit, delete, and share them with a six-character code.
- **Works offline**: content ships with the app; the API adds new content when there is a connection.

## Technologies

| Layer | Stack |
| --- | --- |
| App | Flutter (Android), Dart, GetX, http, shared_preferences, record, audioplayers |
| API | ASP.NET Core Web API (.NET 10), EF Core 10, rate limiting, OpenAPI with Scalar |
| Database | PostgreSQL (Aiven) in production, SQLite locally |
| Hosting | Render (Docker) |

## Run it

See [`MORNING.md`](MORNING.md) for the full first-run steps. In short:

```bash
# API
cd api/src/PartyGames.Api && dotnet run          # http://localhost:5080, docs at /docs

# App
cd app
flutter create . --platforms=android --org com.alrayyan --project-name oddball   # first time only
flutter pub get && flutter test && flutter run
```

More detail: [`app/README.md`](app/README.md), [`api/README.md`](api/README.md), [`content/README.md`](content/README.md).

## Screenshots

_Added after the first device run._

## Documentation

- SDLC document (requirements, design, diagrams, test plan): linked from [`docs/README.md`](docs/README.md)
- Course requirement mapping: [`docs/course-requirements.md`](docs/course-requirements.md)
- Report material and CCPC matrix: [`docs/report-notes.md`](docs/report-notes.md)
- Design (Figma file, tokens, logo): [`docs/design.md`](docs/design.md)
