# Party Games API

ASP.NET Core Web API (.NET 10) that serves game content to the app, collects anonymous usage events and stores player-made word packs.

## Run it on your PC

```powershell
cd api/src/PartyGames.Api
dotnet run
```

- Listens on `http://localhost:5080` (the Android emulator reaches it as `http://10.0.2.2:5080`).
- Uses a local SQLite file (`partygames.db`) and seeds itself from `content/packs` on first start.
- API reference UI: `http://localhost:5080/docs`. Raw OpenAPI: `/openapi/v1.json`.
- Quick demo with no database: set `Storage__Provider=InMemory` (data is lost on restart).

## Test it

With the API running:

```powershell
python api/tests/smoke_test.py http://localhost:5080 local-dev-admin-key
```

16 black-box tests cover every endpoint: content sync deltas, region fallback, event deduplication and validation, skip weighting, custom pack create/read/update/delete with ownership checks, and admin import.

## Endpoints

| Method and route | Purpose |
| --- | --- |
| `GET /health` | Uptime check |
| `GET /api/v1/catalog` | Games, decks with versions, content version |
| `GET /api/v1/regions` | Currency, number style, units per country |
| `GET /api/v1/decks/{key}?since=&locale=` | Deck items changed since a version, plus removed ids |
| `GET /api/v1/number-themes?region=` | Money, Salary, Age, Weight ranges for a region, with chaos values |
| `GET /api/v1/word-pairs`, `/phrases`, `/prompts` | Other content lists (same `since`/`locale` filters) |
| `GET /api/v1/item-weights?deck=` | Skip-rate weights per item |
| `POST /api/v1/events` | Batch of up to 100 usage events; retries are deduplicated |
| `GET/POST /api/v1/custom-packs` | List mine / create (needs `X-Install-Id`) |
| `GET/PUT/DELETE /api/v1/custom-packs/{id}` | Read / update / delete (owner only for changes) |
| `GET /api/v1/custom-packs/code/{shareCode}` | Import a friend's pack |
| `POST /api/v1/admin/packs/import` | Import a content pack (needs `X-Admin-Key`) |

## Structure

| Folder | Role |
| --- | --- |
| `Controllers/` | HTTP endpoints, validation responses |
| `Services/` | Business logic: import merge, usage stats, skip weights, custom packs |
| `Data/` | Repository interfaces and storage selection |
| `Data/Ef/` | EF Core implementation (SQLite locally, PostgreSQL in production) |
| `Data/InMemory/` | In-memory implementation for demos |
| `Models/` | Database entities |
| `Contracts/` | Request and response shapes |

## Deploy (Azure App Service + Aiven)

1. Create a free PostgreSQL service on Aiven and copy its service URI.
2. In Visual Studio, publish `PartyGames.Api` with the Zip Deploy profile to the App Service `oddball-api` (Linux, .NET 10, UAE North).
3. In the Azure portal, set the app settings: `Storage__Provider=Postgres`, `Storage__ConnectionString` (the Aiven URI; `postgres://` URIs are accepted), `Admin__Key`, `Content__Path=content`. Never commit passwords or keys.
4. Check `/health` and `/api/v1/catalog`, then run the smoke tests against the Azure URL.

The Free plan sleeps when idle and takes about 30 seconds to wake. The app waits up to 45 s and retries, and `.github/workflows/keep-warm.yml` pings the API and database every 10 minutes. The app always has bundled content, so a slow server never blocks a game.
