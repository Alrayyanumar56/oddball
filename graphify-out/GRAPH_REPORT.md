# Graph Report - party-games-app  (2026-12-13)

## Corpus Check
- 250 files · ~127,582 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 20 file(s) not represented in the graph (top: .xml 7, (none) 6, .ttf 3)

## Summary
- 2101 nodes · 3488 edges · 111 communities (93 shown, 18 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 128 edges (avg confidence: 0.82)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Theme and Colours
- API Project Wiring
- API Content Repositories
- Odd One Out Game
- API Custom Pack Storage
- Home Screen
- Guess It Game
- Hot Seat Game
- Settings Controller
- Reverse Audio Game
- API Custom Packs Endpoints
- Everyone Holds Game
- Word Chain Game
- API Content Pack Loader
- API Content Import
- Game Catalogue
- Poison Game
- Results and History Screens
- API Content DTOs
- Night Controller and Scoring
- Word Pack Screens
- App Bootstrap and Packs
- Stop the Timer Game
- Game Host and Settings Screens
- Shared Widgets
- App Content Repository
- How to Play and Buttons
- Number Themes Model
- App API Client
- Game Options Widgets
- App Content Models
- Flutter Dependencies
- Content Tools (Node)
- Number Duel Game
- Stateful Game Widgets
- Math Rush Game
- API Usage Events
- Players Screen and Controllers
- Region Money Format
- App Entry Point
- Game Context
- Number Keypad
- Microphone Audio Service
- Music and Sound Service
- Python Test Scripts
- Content Sync Service
- Content Picker
- API Catalog and Content Endpoints
- Math Duel Game
- Logic Unit Tests
- Rules Unit Tests
- Guess the Number Shell
- Scoring Rules
- Custom Pack Model
- Game Scaffold Widgets
- Sound Generator
- Game Info Model
- Number Generator
- Spice Level
- WAV Reverse Logic
- Pass the Phone Gate
- Keep-warm Workflow
- API Deck Queries
- Small group 63
- Small group 64
- Small group 65
- Small group 66
- Small group 67
- Small group 68
- Small group 69
- Small group 70
- Small group 71
- Small group 72
- Small group 73
- Small group 74
- Small group 75
- Small group 76
- Small group 77
- Small group 78
- Small group 79
- Small group 80
- Small group 81
- Small group 82
- Small group 83
- Small group 84
- Small group 85
- Small group 86
- Small group 87
- Small group 88
- Small group 89
- Small group 90
- Small group 91
- Small group 92
- Small group 93
- Small group 94
- Small group 95
- Small group 96
- Small group 97
- Small group 98
- Small group 99

## God Nodes (most connected - your core abstractions)
1. `AppDbContext` - 39 edges
2. `CustomPack` - 33 edges
3. `NumberTheme` - 24 edges
4. `PartyGames.Api.Models` - 23 edges
5. `InMemoryContentRepository` - 22 edges
6. `ContentChanges` - 21 edges
7. `IContentRepository` - 20 edges
8. `Deck` - 18 edges
9. `Region` - 18 edges
10. `UsageEvent` - 18 edges

## Surprising Connections (you probably didn't know these)
- `Phrases` --references--> `Phrase`  [EXTRACTED]
  api/src/PartyGames.Api/Data/Ef/AppDbContext.cs → api/src/PartyGames.Api/Models/ContentItem.cs
- `CustomPacks` --references--> `CustomPack`  [EXTRACTED]
  api/src/PartyGames.Api/Data/Ef/AppDbContext.cs → api/src/PartyGames.Api/Models/CustomPack.cs
- `CatalogController` --references--> `IContentRepository`  [EXTRACTED]
  api/src/PartyGames.Api/Controllers/CatalogController.cs → api/src/PartyGames.Api/Data/IContentRepository.cs
- `ContentController` --references--> `IContentRepository`  [EXTRACTED]
  api/src/PartyGames.Api/Controllers/ContentController.cs → api/src/PartyGames.Api/Data/IContentRepository.cs
- `UsageController` --references--> `UsageService`  [EXTRACTED]
  api/src/PartyGames.Api/Controllers/UsageController.cs → api/src/PartyGames.Api/Services/UsageService.cs

## Import Cycles
- None detected.

## Communities (111 total, 18 thin omitted)

### Community 0 - "Theme and Colours"
Cohesion: 0.04
Nodes (50): accent, accentText, AppColors, AppTheme, _artBackground, background, blue, brand (+42 more)

### Community 1 - "API Project Wiring"
Cohesion: 0.07
Nodes (16): EfStorageSchema, IStorageSchema, NoSchema, RateLimits, PackOutcome, Forbidden, NotFound, Ok (+8 more)

### Community 2 - "API Content Repositories"
Cohesion: 0.08
Nodes (23): Prompts, WordPairs, EfContentRepository, ContentChanges, Decks, Items, NewVersion, Phrases (+15 more)

### Community 3 - "Odd One Out Game"
Cohesion: 0.04
Nodes (44): _afterDeal, _afterVoteResult, _alive, _body, build, _category, _civilianSecret, _clueIndex (+36 more)

### Community 4 - "API Custom Pack Storage"
Cohesion: 0.14
Nodes (12): EfCustomPackRepository, ICustomPackRepository, InMemoryCustomPackRepository, InMemoryUsageRepository, CustomPack, CreatedAt, Id, Items (+4 more)

### Community 5 - "Home Screen"
Cohesion: 0.06
Nodes (36): _QuestionMeter, _AskCard, _GuessRow, _Card, _HeroButton, _HowToPlayLink, _beginNight, build (+28 more)

### Community 6 - "Guess It Game"
Cohesion: 0.05
Nodes (39): _advanceTurn, _afterResult, _answer, _body, build, _correct, createState, ctx (+31 more)

### Community 7 - "Hot Seat Game"
Cohesion: 0.05
Nodes (39): _afterReveal, _afterVerdict, asker, _askIndex, best, _blockScores, _body, build (+31 more)

### Community 8 - "Settings Controller"
Cohesion: 0.05
Nodes (38): apiBaseUrl, darkMode, _detectRegion, difficulty, difficultyNames, difficultyOf, familyMode, haptics (+30 more)

### Community 9 - "Reverse Audio Game"
Cohesion: 0.05
Nodes (36): _afterReveal, _audio, _autoStop, _body, build, _busy, _checkMic, _copycat (+28 more)

### Community 10 - "API Custom Packs Endpoints"
Cohesion: 0.13
Nodes (5): CustomPackDto, CustomPackRequest, CustomPacksController, InstallId, CustomPackService

### Community 11 - "Everyone Holds Game"
Cohesion: 0.06
Nodes (32): _accuse, _accused, _accusedCorrect, _afterDealReveal, _afterHunt, _alive, _askerIndex, _askers (+24 more)

### Community 12 - "Word Chain Game"
Cohesion: 0.06
Nodes (34): _alive, _beginTurn, _body, build, _category, _challenge, createState, ctx (+26 more)

### Community 13 - "API Content Pack Loader"
Cohesion: 0.09
Nodes (16): ChaosValuePack, ContentPack, DeckPack, ItemPack, NumberThemePack, PhrasePack, PromptPack, RegionPack (+8 more)

### Community 14 - "API Content Import"
Cohesion: 0.09
Nodes (16): AdminController, ContentItems, StorageSetup, ContentItem, DeckKey, Text, VersionedContent, FamilySafe (+8 more)

### Community 15 - "Game Catalogue"
Cohesion: 0.06
Nodes (29): all, byKey, dontEatPoison, forPlayers, GameCatalog, guessIt, guessNumber, mathDuel (+21 more)

### Community 16 - "Poison Game"
Cohesion: 0.06
Nodes (33): _alive, _board, _body, bombs, build, cards, _CardState, columns (+25 more)

### Community 17 - "Results and History Screens"
Cohesion: 0.07
Nodes (17): Autopilot, isWarmUpFriendly, pickNext, _score, build, createState, _endNight, initState (+9 more)

### Community 18 - "API Content DTOs"
Cohesion: 0.10
Nodes (13): CatalogDto, ChaosValueDto, ContentItemDto, DeckDeltaDto, DeckSummaryDto, NumberThemeDto, PhraseDto, PromptDto (+5 more)

### Community 19 - "Night Controller and Scoring"
Cohesion: 0.06
Nodes (28): active, blockIndex, BlockResult, currentGame, deleteNight, endNight, finishBlock, gameKey (+20 more)

### Community 20 - "Word Pack Screens"
Cohesion: 0.07
Nodes (25): build, createState, _delete, dispose, _editing, _lines, _name, _nameError (+17 more)

### Community 21 - "App Bootstrap and Packs"
Cohesion: 0.07
Nodes (20): Bootstrap, init, _api, busy, _content, create, delete, edit (+12 more)

### Community 22 - "Stop the Timer Game"
Cohesion: 0.06
Nodes (26): _afterRound, _afterStop, _body, build, createState, ctx, dispose, _errors (+18 more)

### Community 23 - "Game Host and Settings Screens"
Cohesion: 0.07
Nodes (20): build, color, _complete, _completed, createState, _ctx, dispose, gameKey (+12 more)

### Community 24 - "Shared Widgets"
Cohesion: 0.08
Nodes (21): build, child, phaseKey, PhaseSwitcher, build, child, CountUpText, index (+13 more)

### Community 25 - "App Content Repository"
Cohesion: 0.07
Nodes (28): applyDeckDelta, applyListDelta, applyThemes, applyWeights, _cacheFile, customDecks, deck, decks (+20 more)

### Community 26 - "How to Play and Buttons"
Cohesion: 0.07
Nodes (24): BigButton, BigButtonStyle, build, compact, expand, icon, label, onPressed (+16 more)

### Community 27 - "Number Themes Model"
Cohesion: 0.07
Nodes (27): chaos, ChaosValue, familySafe, flavour, fromJson, id, intro, key (+19 more)

### Community 28 - "App API Client"
Cohesion: 0.07
Nodes (25): ApiException, _baseUrl, catalog, _client, createPack, deck, defaultBaseUrl, delete (+17 more)

### Community 29 - "Game Options Widgets"
Cohesion: 0.07
Nodes (24): build, color, _colors, _difficultyMeaning, _DifficultySlider, _faces, gameKey, GameOptionsCard (+16 more)

### Community 30 - "App Content Models"
Cohesion: 0.08
Nodes (26): a, availableIn, b, chaos, ContentEntry, Deck, DeckItem, familySafe (+18 more)

### Community 31 - "Flutter Dependencies"
Cohesion: 0.07
Nodes (27): dependencies, audioplayers, flutter, get, http, path_provider, record, shared_preferences (+19 more)

### Community 32 - "Content Tools (Node)"
Cohesion: 0.07
Nodes (21): ids, long, out, P, PK, PKIN, UR, APP (+13 more)

### Community 33 - "Number Duel Game"
Cohesion: 0.08
Nodes (24): _afterFeedback, _attempts, _body, build, createState, ctx, _error, _feedback (+16 more)

### Community 34 - "Stateful Game Widgets"
Cohesion: 0.11
Nodes (24): GuessItGame, _GuessItGameState, EveryoneHoldsGame, _EveryoneHoldsGameState, HotSeatGame, _HotSeatGameState, OddOneOutGame, _OddOneOutGameState (+16 more)

### Community 35 - "Math Rush Game"
Cohesion: 0.08
Nodes (23): _answer, _body, build, _correct, createState, ctx, _difficulty, dispose (+15 more)

### Community 36 - "API Usage Events"
Cohesion: 0.14
Nodes (6): EventBatchRequest, EventBatchResult, EfUsageRepository, ItemStatDelta, IUsageRepository, UsageService

### Community 37 - "Players Screen and Controllers"
Cohesion: 0.09
Nodes (22): GroupsController, NightController, PacksController, SettingsController, _add, _autoName, build, _countError (+14 more)

### Community 38 - "Region Money Format"
Cohesion: 0.08
Nodes (23): amount, contains, _currency, digits, factor, formatValue, gap, groupDigits (+15 more)

### Community 39 - "App Entry Point"
Cohesion: 0.10
Nodes (15): build, init, main, OddballApp, setPreferredOrientations, build, child, createState (+7 more)

### Community 40 - "Game Context"
Cohesion: 0.10
Nodes (15): audio, content, emptyScores, familyMode, gameKey, locales, names, night (+7 more)

### Community 41 - "Number Keypad"
Cohesion: 0.10
Nodes (19): build, createState, _digits, _error, highlighted, _Key, label, _multiplier (+11 more)

### Community 42 - "Microphone Audio Service"
Cohesion: 0.10
Nodes (12): AudioService, dispose, hasPermission, maxClip, _path, play, _player, _recorder (+4 more)

### Community 43 - "Music and Sound Service"
Cohesion: 0.10
Nodes (17): _apply, didChangeAppLifecycleState, _foreground, gameClosed, gameOpened, init, Music, _musicVolume (+9 more)

### Community 44 - "Python Test Scripts"
Cohesion: 0.13
Nodes (4): test(), check_common(), main(), load()

### Community 45 - "Content Sync Service"
Cohesion: 0.11
Nodes (15): ApiClient, _api, _content, didChangeAppLifecycleState, isUpToDate, _observing, onClose, _outbox (+7 more)

### Community 46 - "Content Picker"
Cohesion: 0.11
Nodes (15): _bag, _bags, _content, ContentPicker, drawDeckItem, drawPair, drawPhrase, guessed (+7 more)

### Community 47 - "API Catalog and Content Endpoints"
Cohesion: 0.26
Nodes (3): ListDeltaDto, CatalogController, ContentController

### Community 48 - "Math Duel Game"
Cohesion: 0.12
Nodes (14): build, createState, ctx, _half, _lastWinner, _locked, lockout, MathDuelGame (+6 more)

### Community 49 - "Logic Unit Tests"
Cohesion: 0.12
Nodes (8): main, main, money, moneyRange, counts, main, rng, shares

### Community 50 - "Rules Unit Tests"
Cohesion: 0.12
Nodes (6): main, main, main, ids, main, main

### Community 51 - "Guess the Number Shell"
Cohesion: 0.13
Nodes (12): GameContext, build, _canEveryoneHold, _choice, createState, ctx, _everyoneHolds, GuessNumberGame (+4 more)

### Community 52 - "Scoring Rules"
Cohesion: 0.12
Nodes (14): guessDistance, n, ordered, place, placementPoints, placementTable, previous, previousDistance (+6 more)

### Community 53 - "Custom Pack Model"
Cohesion: 0.12
Nodes (14): copyWith, CustomPack, deckKey, fromJson, isImported, items, localId, name (+6 more)

### Community 54 - "Game Scaffold Widgets"
Cohesion: 0.12
Nodes (14): body, build, child, extraLabel, GameScaffold, names, onExtra, onPick (+6 more)

### Community 55 - "Sound Generator"
Cohesion: 0.16
Nodes (10): buf(), fs, hz(), out, pad(), path, sfx(), sweep() (+2 more)

### Community 56 - "Game Info Model"
Cohesion: 0.13
Nodes (10): Energy, fits, GameInfo, isDuo, key, maxPlayers, minPlayers, name (+2 more)

### Community 57 - "Number Generator"
Cohesion: 0.13
Nodes (11): _between, flavour, generate, GeneratedValue, generateSpread, humanRound, NumberGenerator, _ratio (+3 more)

### Community 58 - "Spice Level"
Cohesion: 0.13
Nodes (12): blockFinished, chaos, chaosShare, familyChaosShare, familyMode, finish, level, pickTier (+4 more)

### Community 59 - "WAV Reverse Logic"
Cohesion: 0.13
Nodes (13): blockAlign, dataLength, dataOffset, frame, frames, info, out, parse (+5 more)

### Community 60 - "Pass the Phone Gate"
Cohesion: 0.13
Nodes (12): build, caption, createState, hint, name, onFirstReveal, onReady, PassPhoneGate (+4 more)

### Community 61 - "Keep-warm Workflow"
Cohesion: 0.13
Nodes (14): API, jobs, ping, name, on, schedule, workflow_dispatch, runs-on (+6 more)

### Community 62 - "API Deck Queries"
Cohesion: 0.19
Nodes (7): Decks, Deck, Game, Key, Label, Name, Version

### Community 64 - "Small group 64"
Cohesion: 0.14
Nodes (12): cursor, deferToEnd, fromJson, holdBack, known, next, order, recent (+4 more)

### Community 65 - "Small group 65"
Cohesion: 0.14
Nodes (12): ascii, b, dataBytes, extra, info, main, readSamples, toBytes (+4 more)

### Community 66 - "Small group 66"
Cohesion: 0.14
Nodes (13): generateValue, key, sync, value, services, dockerContext, dockerfilePath, envVars (+5 more)

### Community 67 - "Small group 67"
Cohesion: 0.15
Nodes (10): add, _batchSize, EventOutbox, flush, _key, _maxQueued, pending, _queue (+2 more)

### Community 68 - "Small group 68"
Cohesion: 0.15
Nodes (10): create, delete, groups, _key, load, _save, _sort, _storage (+2 more)

### Community 69 - "Small group 69"
Cohesion: 0.15
Nodes (12): maxNameLength, maxPackNameLength, maxPackWords, maxPlayers, maxWordLength, minPackWords, minPlayers, packName (+4 more)

### Community 70 - "Small group 70"
Cohesion: 0.15
Nodes (11): copyWith, fromJson, hashCode, id, name, operator, Player, PlayerGroup (+3 more)

### Community 71 - "Small group 71"
Cohesion: 0.17
Nodes (12): NumberThemes, NumberTheme, Chaos, Intro, Key, Name, Period, Ranges (+4 more)

### Community 72 - "Small group 72"
Cohesion: 0.17
Nodes (9): endedAt, fromJson, gamesPlayed, id, NightRecord, playerNames, points, startedAt (+1 more)

### Community 73 - "Small group 73"
Cohesion: 0.29
Nodes (3): ItemWeightDto, UsageController, ItemWeightService

### Community 74 - "Small group 74"
Cohesion: 0.18
Nodes (8): hitBonus, hitTolerance, HotSeatRules, judge, keepBest, maxLaps, roundScores, Verdict

### Community 75 - "Small group 75"
Cohesion: 0.18
Nodes (10): assignRoles, clueOrder, numberPair, outcome, Role, roleCounts, scores, Undercover (+2 more)

### Community 76 - "Small group 76"
Cohesion: 0.18
Nodes (7): create, newId, _prefs, readJson, remove, StorageService, writeJson

### Community 77 - "Small group 77"
Cohesion: 0.20
Nodes (9): Regions, Region, Code, CurrencyCode, CurrencySymbol, DefaultLocale, Name, NumberStyle (+1 more)

### Community 78 - "Small group 78"
Cohesion: 0.20
Nodes (9): ASPNETCORE_ENVIRONMENT, applicationUrl, commandName, dotnetRunMessages, environmentVariables, launchBrowser, profiles, http (+1 more)

### Community 79 - "Small group 79"
Cohesion: 0.20
Nodes (8): build, color, inkOn, maxLines, size, StickerText, text, tilt

### Community 80 - "Small group 80"
Cohesion: 0.20
Nodes (4): main, pk, us, main

### Community 81 - "Small group 81"
Cohesion: 0.22
Nodes (6): UsageEventDto, ContentState, Id, UpdatedAt, Version, ContentStates

### Community 82 - "Small group 82"
Cohesion: 0.22
Nodes (8): ChaosValues, ChaosValue, FamilySafe, Flavour, Id, RelativeTo, ThemeKey, Value

### Community 83 - "Small group 83"
Cohesion: 0.22
Nodes (6): CustomPackItems, CustomPackItem, Id, PackId, Position, Text

### Community 84 - "Small group 84"
Cohesion: 0.22
Nodes (8): ItemStats, ItemStat, Guessed, ItemId, Rerolled, Served, UpdatedAt, UsageEventTypes

### Community 85 - "Small group 85"
Cohesion: 0.22
Nodes (9): ThemeRanges, ThemeRange, Id, Max, Min, Region, ThemeKey, WildMax (+1 more)

### Community 86 - "Small group 86"
Cohesion: 0.22
Nodes (9): UsageEvents, UsageEvent, CreatedAt, GameKey, Id, InstallId, ItemId, ReceivedAt (+1 more)

### Community 87 - "Small group 87"
Cohesion: 0.22
Nodes (8): analyzer, exclude, include, linter, rules, avoid_print, prefer_const_constructors, prefer_final_fields

### Community 88 - "Small group 88"
Cohesion: 0.22
Nodes (7): build, colorFor, inkFor, name, _palette, PlayerAvatar, size

### Community 89 - "Small group 89"
Cohesion: 0.25
Nodes (6): net10.0, Microsoft.AspNetCore.OpenApi (10.0.*), Microsoft.EntityFrameworkCore.Sqlite (10.0.*), Npgsql.EntityFrameworkCore.PostgreSQL (10.0.*), Scalar.AspNetCore (2.*), Microsoft.NET.Sdk.Web

### Community 91 - "Small group 91"
Cohesion: 0.29
Nodes (3): AppDbContext, CustomPacks, Phrases

### Community 92 - "Small group 92"
Cohesion: 0.29
Nodes (6): answer, MathProblem, MathProblems, next, options, question

### Community 93 - "Small group 93"
Cohesion: 0.29
Nodes (4): evaluate, main, parts, total

### Community 95 - "Small group 95"
Cohesion: 0.40
Nodes (4): StopTimerGame, _StopTimerGameState, WordChainGame, _WordChainGameState

## Knowledge Gaps
- **1213 isolated node(s):** `InstallId`, `Id`, `Version`, `UpdatedAt`, `NewVersion` (+1208 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 1457 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **18 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `CustomPack` connect `API Custom Pack Storage` to `API Custom Packs Endpoints`, `Small group 81`, `Small group 83`, `Game Info Model`, `Small group 91`?**
  _High betweenness centrality (0.077) - this node is a cross-community bridge._
- **What connects `InstallId`, `Id`, `Version` to the rest of the system?**
  _1213 weakly-connected nodes found - possible missing edges._
- **Should `Theme and Colours` be split into smaller, more focused modules?**
  _Cohesion score 0.03508771929824561 - nodes in this community are weakly interconnected._
- **Why does `NumberTheme` connect `Small group 71` to `API Content Repositories`, `API Content Import`, `Small group 82`, `Small group 83`, `API Content DTOs`, `Small group 85`, `Game Info Model`, `Small group 91`?**
  _High betweenness centrality (0.073) - this node is a cross-community bridge._
- **Should `API Project Wiring` be split into smaller, more focused modules?**
  _Cohesion score 0.06753246753246753 - nodes in this community are weakly interconnected._
- **Why does `ContentChanges` connect `API Content Repositories` to `API Project Wiring`, `Small group 71`, `Small group 77`, `API Content Import`, `Game Info Model`, `API Deck Queries`?**
  _High betweenness centrality (0.068) - this node is a cross-community bridge._
- **Should `API Content Repositories` be split into smaller, more focused modules?**
  _Cohesion score 0.08156028368794327 - nodes in this community are weakly interconnected._