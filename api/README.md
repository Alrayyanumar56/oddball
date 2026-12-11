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

## Deploy (Render + Aiven)

1. Create a free PostgreSQL service on Aiven and copy its connection details.
2. On Render: New > Blueprint > this repository (uses `render.yaml` and `api/Dockerfile`).
3. Set `Storage__ConnectionString`, for example:
   `Host=<host>;Port=<port>;Database=defaultdb;Username=avnadmin;Password=<password>;SSL Mode=Require`
4. Render generates `Admin__Key`; keep it private. Never commit passwords or keys.
5. Check `https://<your-service>.onrender.com/health`, then run the smoke tests against that URL.

Free Render services sleep when idle; the first request after a pause can take a while. The app plays offline, so this never blocks a game.
