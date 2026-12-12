# Party Games: Flutter app

Android app built with Flutter and GetX. Everyone plays on one phone, passed around the group.

## Run

```bash
flutter create . --platforms=android --org com.alrayyan --project-name party_games   # first time only: generates the Gradle files
flutter pub get
flutter test
flutter run                                                                          # debug build, talks to http://10.0.2.2:5080
flutter build apk --dart-define=API_BASE_URL=https://<your-api>.onrender.com         # release build against the live API
```

The app is fully playable with no network: the launch content ships in `assets/content/` and the API only adds new content, shared word packs and usage stats.

## How a night works

1. **Home**: tap a saved group, or start a new one.
2. **Players**: add 2 to 12 names (validated). You can save them as a group.
3. **Game host**: autopilot picks a game that fits the number of players. The rules card appears the first time a game is played that night.
4. **Block summary**: after a block of rounds, see the night leaderboard and rate the game (thumbs up or down). Then pick Next game, Same again, or End night.
5. **History**: finished nights, with standings.

## Games

| Game | Players | Idea |
| --- | --- | --- |
| Guess the Number | 3 to 12 | Money, Salary, Age, Weight. Hot Seat (one holder, rank-based points) or Everyone Holds |
| Guess It | 3 to 12 | 20 yes-or-no questions to find a word from a category deck |
| Odd One Out | 4 to 12 | Everyone gets the same word except one player, who gets a close pair |
| Reverse Audio Battle | 2 to 12 | Record, reverse, copy, reverse again, guess the phrase |
| Stop the Timer | 2 to 12 | The clock hides; stop it on the target |
| Word Chain | 3 to 12 | Start with the last letter; the timer shrinks |
| Poison Pass | 3 to 8 | Hide poison for the next player |
| Math Rush | 3 to 12 | 30 seconds of quick sums each |
| Number Duel, Don't Eat the Poison, Math Duel, Word Chain Duel | 2 | Head-to-head games |

## Code map

| Folder | Holds |
| --- | --- |
| `lib/app/` | Theme (colours, type, motion timings) and startup wiring (`bootstrap.dart`) |
| `lib/models/` | Plain data classes with JSON conversion |
| `lib/logic/` | Pure Dart, no Flutter imports, fully unit-tested: scoring, number generation, region formatting, shuffle bag, spice tiers, autopilot, WAV reversal, maths problems, validation |
| `lib/services/` | Storage, API client, event outbox, content repository and picker, sync, audio |
| `lib/controllers/` | GetX state: settings, saved groups, the current night, custom word packs |
| `lib/widgets/` | Shared UI: press-to-scale buttons, pass-the-phone gate, hold-to-reveal, keypad, stagger and count-up animations |
| `lib/games/` | One folder per game, plus the catalog and the registry that maps game keys to widgets |
| `lib/screens/` | Home, Players, Library, Game host, Block summary, History, Word packs, Pack editor, Settings |
| `test/` | `logic/` unit tests and widget tests |

## Where data lives

| Data | Stored in |
| --- | --- |
| Settings, saved groups, night history, custom packs | `shared_preferences` (JSON) |
| Shuffle bags (what has been dealt, so nothing repeats) | `shared_preferences` |
| Usage events waiting to upload | `shared_preferences` outbox, sent in batches of 100, retried until accepted |
| Downloaded content | `content_cache.json` in the app documents folder |
| Custom packs (shared copy) | The API's PostgreSQL database, with a 6-character share code |

## Design rules

- One accent colour (marigold) on a dark background, large type, thumb-sized buttons (60 px minimum height).
- Buttons scale to 0.97 for 140 ms with an ease-out curve when pressed. Nothing appears from scale 0.
- Lists stagger in. Score reveals count up. Both are skipped when the phone's "remove animations" setting is on.
- Secrets are never on screen when the phone is handed over: a pass-the-phone gate names the next player, and the secret shows only while their thumb holds the reveal button.
