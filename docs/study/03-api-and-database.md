# 3. The API and the database

## The request path (same shape as a JobBoard-style API)

```mermaid
flowchart LR
  A["Flutter ApiClient<br/>(http + JSON)"] --> C["Controller<br/>Controllers/*.cs"]
  C --> S["Service<br/>Services/*.cs"]
  S --> R["Repository interface<br/>Data/I*Repository.cs"]
  R --> E["EF Core repository<br/>Data/Ef/*.cs"]
  E --> D[("PostgreSQL<br/>AppDbContext")]
  R -. "local/tests" .-> M["In-memory repository<br/>Data/InMemory/*.cs"]
```

| Layer | Folder | Job | JobBoard equivalent |
| --- | --- | --- | --- |
| Controllers | `Controllers/` | Read the HTTP request, call a service, return a status code (`Ok`, `CreatedAtAction`, `NotFound`, `Forbidden`) | `JobsController`, `ApplicationsController` |
| Contracts (DTOs) | `Contracts/` | Shapes sent over the wire, separate from database entities | Request/response DTOs |
| Services | `Services/` | Business rules: who may edit a pack, generating share codes, importing content, turning events into weights | Application services |
| Repository interfaces | `Data/IContentRepository.cs`, `ICustomPackRepository.cs`, `IUsageRepository.cs` | What data operations exist, without saying how | `IJobRepository` |
| Implementations | `Data/Ef/` (PostgreSQL/SQLite), `Data/InMemory/` | How the data is stored | Infrastructure |
| Entities | `Models/` | Classes that EF Core maps to tables | Domain entities |
| Startup + DI | `Program.cs`, `Data/StorageSetup.cs` | Registers everything in the DI container, middleware, rate limits, OpenAPI docs | `Program.cs` |

**Dependency injection:** `Program.cs` calls `AddControllers()`, `AddPartyGamesStorage(config)` and `AddScoped<CustomPackService>()` (and the other services). `StorageSetup.cs` reads `Storage__Provider` and registers either the EF Core repositories with PostgreSQL/SQLite or the in-memory ones. Controllers ask for interfaces in their constructors; ASP.NET Core supplies the right implementation. Swapping the database needs no controller change: that is the point you can make in the viva.

**Middleware in `Program.cs`:** forwarded headers (real client IP behind Azure), exception handler (ProblemDetails JSON errors), status code pages, **rate limiting** (`RateLimits.cs`), `/health`, controllers, OpenAPI at `/openapi/v1.json` and docs at `/docs`.

## The 17 endpoints

| Method + route | Controller | What it does |
| --- | --- | --- |
| `GET /health` | `Program.cs` | Returns `{status:"ok"}`; used to wake the server |
| `GET /api/v1/catalog` | Catalog | Games and the current version of each deck and content list |
| `GET /api/v1/regions` | Catalog | Countries: currency, lakh/million style, kg/lb |
| `GET /api/v1/decks/{key}?since=N` | Content | Only the deck cards changed after version N |
| `GET /api/v1/word-pairs?since=N` | Content | Odd One Out pairs changed after N |
| `GET /api/v1/phrases?since=N` | Content | Reverse Audio phrases |
| `GET /api/v1/prompts?since=N` | Content | Question tips |
| `GET /api/v1/number-themes` | Content | Money, salary, age, weight ranges and chaos values |
| `POST /api/v1/events` | Usage | Batch of anonymous play events |
| `GET /api/v1/item-weights` | Usage | Which cards to show less often |
| `GET /api/v1/custom-packs` | CustomPacks | My packs (by install id header) |
| `GET /api/v1/custom-packs/{id}` | CustomPacks | One pack |
| `GET /api/v1/custom-packs/code/{shareCode}` | CustomPacks | Import a friend's pack by its 6-letter code |
| `POST /api/v1/custom-packs` | CustomPacks | Create a pack → `201 Created` with a new share code |
| `PUT /api/v1/custom-packs/{id}` | CustomPacks | Edit (only the owner, else `403`) |
| `DELETE /api/v1/custom-packs/{id}` | CustomPacks | Delete (only the owner) |
| `POST /api/v1/admin/packs/import` | Admin | Load `content/packs` into the database (needs the admin key) |

There is no login. Each phone has a random **install id** (made once, stored in SharedPreferences) sent as the `X-Install-Id` header. It decides who owns a pack.

## The database: 14 tables (`Data/Ef/AppDbContext.cs`)

| Table | Stores | Key columns |
| --- | --- | --- |
| `Regions` | Countries the content is localised for | Code, Name, CurrencySymbol, CurrencyCode, NumberStyle (lakh/million), UnitSystem, DefaultLocale |
| `Decks` | Guess It decks | Key, Name, Label, Game, Version |
| `ContentItems` | Cards in the decks | Id, DeckKey, Text, Tier (normal/wild/chaos), Regions, Locale, FamilySafe, IsActive, Version |
| `WordPairs` | Odd One Out pairs | A, B + the shared content columns |
| `Phrases` | Reverse Audio phrases | Text + shared columns |
| `Prompts` | Question tips | Scope (which game/deck), Text + shared columns |
| `NumberThemes` | Money, salary, age, weight | Key, Name, UnitKind, Scale (linear/log), Reveal, Intro, Period, Version |
| `ThemeRanges` | Normal and wild ranges per region | ThemeKey, Region, Min, Max, WildMin, WildMax |
| `ChaosValues` | Real extremes (a blue whale, a Rs 1,000,000 debt) | ThemeKey, Value, RelativeTo, Flavour, FamilySafe |
| `UsageEvents` | Raw anonymous play events | InstallId, Type (serve, reroll, guessed, round_end, game_rating), GameKey, ItemId, CreatedAt, ReceivedAt |
| `ItemStats` | Totals per card, used for weights | ItemId, Served, Rerolled, Guessed, UpdatedAt |
| `CustomPacks` | Player-made word packs | Id (Guid), OwnerInstallId, Name, ShareCode, CreatedAt, UpdatedAt |
| `CustomPackItems` | Words inside a pack | PackId (foreign key), Position, Text |
| `ContentState` | The global content version number | Version, UpdatedAt |

Relationships: `CustomPacks` 1 → many `CustomPackItems`; `NumberThemes` 1 → many `ThemeRanges` and `ChaosValues`; `Decks` 1 → many `ContentItems`.

**Versioning:** every content row has a `Version`. When content is imported, changed rows get the next version. The phone remembers the highest version it has and asks `?since=N`, so it only downloads what changed. Deleted cards come back with `IsActive = false` so the phone removes them.

**Where it runs:** PostgreSQL on Aiven (free plan) in production; SQLite file locally for development; in-memory for quick tests. The connection string is set in Azure app settings (`Storage__ConnectionString`), never in git.

## What the phone stores itself (no database on the phone)

SharedPreferences (key → JSON): settings, saved groups, night history, shuffle bags, the install id, the event outbox, pending pack changes. Downloaded content is cached as a JSON file in the app's documents folder (`path_provider`).

## Should you rewrite it into clean architecture now?

**Not before the demo.** The API already follows the same pattern as a layered JobBoard API: controllers → services → repository interfaces → EF Core, all wired with dependency injection. That is what the teacher will ask about, and you can show it in the code today. Splitting it into four projects (Domain, Application, Infrastructure, Api) moves files around without changing behaviour, and the night before a demo, a live API is not worth risking. If you want it after the demo, do it on a branch:

| New project | Gets these folders |
| --- | --- |
| `PartyGames.Domain` | `Models/` |
| `PartyGames.Application` | `Services/`, `Contracts/`, the `I*Repository.cs` interfaces |
| `PartyGames.Infrastructure` | `Data/Ef/`, `Data/InMemory/`, `StorageSetup.cs`, `ContentPackLoader` |
| `PartyGames.Api` | `Controllers/`, `Program.cs`, `RateLimits.cs` |

Then build, run `api/tests/smoke_test.py` against it locally, and only then republish from Visual Studio.

## How it was deployed

1. Created a free PostgreSQL service on Aiven.
2. Created an Azure App Service (Linux, .NET 10, Free F1, UAE North).
3. Published from Visual Studio with the Zip Deploy profile.
4. Set app settings in the Azure portal: `Storage__Provider=Postgres`, `Storage__ConnectionString`, `Admin__Key`, `Content__Path=content`.
5. On start, `InitializeStorageAsync()` creates the tables (`EnsureCreated`) and, only if the database is empty, imports `content/packs`. Later content updates go through `POST /api/v1/admin/packs/import` with the admin key.
6. A GitHub Actions job (`.github/workflows/keep-warm.yml`) pings `/health` and `/api/v1/catalog` every 10 minutes so the free server and database don't fall asleep.
