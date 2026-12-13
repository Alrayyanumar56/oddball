# Report notes (MAD Project 2)

Raw material for the report required by SOP section 8.3. The full SDLC write-up (requirements, design, diagrams, schedule) is in the Claude doc linked from `docs/README.md`.

## Where each report item comes from

| SOP 8.3 item | Source |
| --- | --- |
| 1. Title and introduction | Root `README.md` |
| 2. Problem statement, objectives, target users | SDLC doc, sections 1 and 2 |
| 3. Functional requirements and features | SDLC doc, section 3; `app/README.md` games table |
| 4. Screen-flow diagram | SDLC doc, section 5 (redraw if screens changed) |
| 5. Screenshots | Still to take, after the first successful run |
| 6. Main screens and core features | `app/README.md`: "How a night works" and "Games" |
| 7. Structure and major code components | `app/README.md` code map; `api/README.md` structure |
| 8. Storage, data operations, integrations | `app/README.md` "Where data lives"; `api/README.md` endpoints |
| 9. Testing approach, cases and results | The "Testing" section below |
| 10. Known limitations | The "Known limitations" section below |
| 11. References | The "References" section below |

## CCPC implementation and evidence matrix (draft)

The SOP asks for at least three. The three below are the strongest; CCPC4 is a spare if you want a fourth.

### CCPC1: Range of conflicting requirements

| Column | Content |
| --- | --- |
| Problem / challenge | The app has to meet requirements that pull against each other. Content should be fresh and synced live, but gatherings often have weak or no internet. Each player's secret must stay hidden on one shared phone, but the game must not slow down with extra taps. Values should be wild enough to be funny, but the app must also be safe for family gatherings. It must read naturally in Pakistan (lakh, crore, Rs), the US ($, million, lb) and elsewhere. |
| Analysis / design decision | Offline-first: bundled content is the baseline, and the API only adds new or changed items (delta sync by version). Usage events wait in an outbox instead of blocking play. Secrecy comes from a pass-the-phone gate that names the next player, plus hold-to-reveal (the secret is visible only while a thumb is down). It costs one hold, not a PIN. Wildness is controlled by content tiers (normal, wild, chaos) and a hidden spice level, which family mode caps at 0.6. All number display goes through one region formatter. |
| Implementation | `services/content_repository.dart`, `services/sync_service.dart`, `services/event_outbox.dart`, `widgets/pass_phone.dart`, `logic/spice.dart`, `logic/region_format.dart`; API `ContentController` (`?since=`), `UsageController` (deduplicated events) |
| Evidence | `test/logic/spice_test.dart` (family cap, tier shares), `test/logic/region_format_test.dart` (lakh/crore vs million, kg/lb); API smoke tests for delta sync, region fallback and event dedup; demo: airplane mode on, the game still plays |

### CCPC2: Depth of analysis required

| Column | Content |
| --- | --- |
| Problem / challenge | "Pick something random" is not good enough. Plain random picks repeat words within minutes. Uniformly random money values are almost always huge. Scoring by plain difference is unfair: missing 100,000 by 10,000 is good, but missing 10 by 10,000 is absurd. The funniest cards must land at the right moment, not all at once. |
| Analysis / design decision | **Shuffle bag**: each deck is dealt from a persisted shuffled order, so nothing repeats until the deck runs out. Recently dealt items are held back at refill, and often-skipped items are weighted down by (1 − skip rate)². **Log-uniform generation** in region-specific ranges, rounded to 2 significant figures so numbers look human. The spread rule keeps values in a round at least 3× apart. **Log-ratio distance** \|ln((g+1)/(a+1))\| scores guesses fairly at any magnitude. Hot Seat gives rank points (N down to 1, ties share the higher rank, +2 within 10%). **Spice** starts at 0.3 and rises 0.1 per block, with guardrails: at most one chaos card per round, never the same player twice in a row, and a pity rule after four quiet rounds. Alternatives considered and rejected: `Random.nextInt` (repeats), a fixed wild ratio (no build-up across the night), linear distance (unfair across magnitudes). |
| Implementation | `logic/shuffle_bag.dart`, `logic/number_generator.dart`, `logic/scoring.dart`, `logic/spice.dart`, `logic/autopilot.dart`; API `ItemWeightService` |
| Evidence | `test/logic/shuffle_bag_test.dart`, `number_generator_test.dart`, `scoring_test.dart`, `spice_test.dart`, `autopilot_test.dart`. Each algorithm was also re-implemented in Python and checked over 50 random seeds: no repeats before a deck is exhausted, skipped items dealt later, spread rule always met. |

### CCPC8: Interdependence

| Column | Content |
| --- | --- |
| Problem / challenge | One game night touches every part of the system. Screens share the current night's state, the content picker depends on the repository, the shuffle bags and the event outbox, and the sync service depends on the API, which depends on its database. Reverse Audio uses the microphone, the file system and the speaker in sequence. A failure in any one part must not break the night. |
| Analysis / design decision | Services are created once, in dependency order, and looked up by type (GetX). Pure game logic is kept free of Flutter so it can be tested on its own. The API is layered: controllers → services → repository interfaces, with an in-memory implementation and an EF Core implementation (SQLite locally, PostgreSQL in production) behind the same interfaces, so it can be tested without a database and deployed with one. |
| Implementation | `app/bootstrap.dart` (wiring order), `controllers/night_controller.dart` (shared night state), `services/content_picker.dart`, `services/audio_service.dart`; API `Data/StorageSetup.cs`, `Data/IContentRepository.cs` with `Data/InMemory/` and `Data/Ef/` |
| Evidence | Architecture diagram in the SDLC doc, section 6; API smoke tests run against the in-memory store; EF Core code type-checked; demo of a full night: players → game → summary → next game → history |

### Spare: CCPC4, familiarity of issues

Reversing a voice recording on the phone, with no server and no audio library that does it. The app records 16-bit mono WAV, walks the RIFF chunks to find the `fmt ` and `data` chunks (they are not always at fixed offsets), and reverses whole sample frames rather than bytes. Reversing bytes would swap the two halves of each 16-bit sample and turn the audio into noise. Code: `logic/wav_reverse.dart`. Evidence: `test/logic/wav_reverse_test.dart`, plus a live demo.

## Testing

### Automated

| Suite | What it covers | Status |
| --- | --- | --- |
| `app/test/logic/*` (59 tests) | Scoring, number generation, region formatting, shuffle bag, spice, autopilot, WAV reversal, maths problems, validation | Written; run `flutter test` and paste the result here |
| `app/test/widget_test.dart` (5 tests) | Button taps and disabled state, avatar initials | Written; run with the suite above |
| `api/tests/smoke_test.py` (16 tests) | Every endpoint: content, deltas, regions, events, weights, custom pack CRUD and ownership, admin import | 16 of 16 passed |
| `content/validate_content.py` | IDs, tiers, locales, regions, duplicates, minimum deck sizes, ranges | Passed (1,486 items) |

### Manual checklist (SOP section 7)

Fill this in during the first runs.

| Check | How | Result |
| --- | --- | --- |
| Installs and launches | `flutter run` on emulator and on a phone | |
| Every screen opens, back works | Walk Home → Players → Game → Summary → History → Packs → Settings | |
| Invalid input rejected | Empty name, duplicate name, 17-character name, 1 player, pack with 4 words | |
| Data saved and updated | Save a group, rename it, edit players, delete it | |
| Survives restart | Kill the app, reopen: groups, history, packs and settings are still there | |
| Lists show current data | Finish a night, check History; create a pack, check Packs | |
| API works | Sync in Settings; share a pack code, import it on a second device | |
| Failure feedback | Airplane mode, then Sync: offline message shown, games still play | |
| Readable on a small phone | 5.5-inch emulator profile | |

## Known limitations

- Android only. iOS was not configured or tested.
- English and Roman Urdu content only; the interface text is English.
- Big-screen games (movie by one frame, celebrity photos) are left for a later web version.
- Not on the Play Store yet. A new personal developer account needs a closed test with 12 testers for 14 days first.
- No user accounts. A random install ID identifies the owner of a custom pack, so reinstalling the app loses edit rights to packs made earlier (they can still be imported by code).
- The free Azure App Service (F1) sleeps when idle and takes about 30 s to wake; the app waits 45 s, retries, and a GitHub Actions job pings it every 10 minutes.

## References

- Flutter and Dart; packages: get, http, shared_preferences, path_provider, record, audioplayers, flutter_lints
- ASP.NET Core (.NET 10), Entity Framework Core, Npgsql, Scalar (API reference UI)
- Azure App Service (hosting, published from Visual Studio) and Aiven (PostgreSQL)
- Course reference app: MShariq1/ExpenseManager (GetX structure)
- Game inspiration: the social deduction game Undercover; CrossOver Bros and Blaise short-form videos
- All game content (words, pairs, phrases, prompts) was written for this app
