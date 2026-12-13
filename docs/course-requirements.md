# Course requirement mapping (MAD Project 2 SOPs, section 4)

| # | Requirement | Where the app meets it |
| --- | --- | --- |
| 1 | Application completeness | Game Night: add players, play games, see scores, continue the night |
| 2 | At least 4 meaningful screens | Home, Players, Library, Game screens, Block summary, Leaderboard, Night history, Custom packs, Pack editor, Settings |
| 3 | Navigation | GetX navigation; every screen has a way back; no dead ends |
| 4 | User interface | One dark theme, shared widgets, large readable type |
| 5 | Two input workflows | Player names (Players screen); custom word pack editor; settings |
| 6 | Validation | Names required, unique, max 16 chars, 2 to 12 players; pack name required, 5+ unique words, max 30 chars each |
| 7 | Application logic | Shuffle bag, tiers and spice, number generation, rank scoring, autopilot |
| 8 | Dynamic list | Saved groups, custom packs, night history, leaderboard |
| 9 | Data operations (CRUD) | Saved groups (create, rename, edit players, delete); custom word packs (create, read, update, delete, synced to the API) |
| 10 | Persistence | shared_preferences and JSON files survive restarts; custom packs also stored in PostgreSQL |
| 11 | State handling | GetX controllers with observable state |
| 12 | External integration | Own ASP.NET Core API: content sync, custom packs, usage events |
| 13 | Error handling | Offline fallback to bundled content, failed-request messages, outbox retry |
| 14 | Responsive layout | Portrait phone layouts with scrollable content |
| 15 | Runnable delivery | `flutter run` / APK; API runs locally with SQLite or on Azure App Service |
