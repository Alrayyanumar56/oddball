# Oddball: the full picture, for an AI tutor

## PROMPT (paste this first, then attach or paste the rest of this file)

> You are my tutor. I'm a BS Software Engineering student presenting my Mobile Application Development project, **Oddball**, tomorrow, and I will face a viva where the teacher can ask how any part works or ask for a small live code change. I don't know Dart or Flutter well, and APIs are hard for me to follow.
>
> The document below describes the whole project: the architecture, every folder and file, and the real code of the important parts. Use only this document as the truth about my project. Do not invent features, files or numbers. If something isn't in the document, say so.
>
> Teach me like this:
> 1. Start with the big picture in 5 short sentences, in simple words.
> 2. Then go one topic at a time, in this order: Flutter basics → how the app starts → GetX → how a game works → how the app talks to the API → the API's layers → the database → why there is a server at all.
> 3. For each topic, give me two versions: **"In simple words"** (an everyday comparison, no jargon), then **"Say it in the viva"** (one or two technical sentences I can say to my teacher).
> 4. When you explain code, go line by line on the snippet from this document and say what each line does.
> 5. After each topic, ask me **one** question the way a teacher would, and wait for my answer. Correct me kindly and tell me what a strong answer sounds like.
> 6. At the end, give me 10 rapid-fire viva questions, one at a time, then tell me honestly whether I'm ready and which topics I should revise.
>
> Keep every answer short. I learn better in small pieces.

---

## 1. What Oddball is

Oddball is a **pass-the-phone party game app** for Android. One phone, 2 to 12 friends in a room. The app is the game host: it deals secrets, runs turns, judges guesses, keeps score and picks the next game. It has 12 games (for example Guess the Number, Odd One Out, Guess It, Poison Pass, Reverse Audio Battle).

It has three parts:

```
 [ Flutter app on the phone ] --HTTPS + JSON--> [ ASP.NET Core Web API on Azure ] --EF Core--> [ PostgreSQL on Aiven ]
        |
        +-- also carries all game content inside the app, so it works offline
```

| Part | Folder | Tech | Job |
|---|---|---|---|
| App | `app/` | Flutter (Dart), GetX, http, shared_preferences, record, audioplayers | Everything the players see and do |
| API | `api/` | ASP.NET Core Web API, .NET 10, Entity Framework Core | Sends content updates, stores shared word packs, collects anonymous play statistics |
| Database | cloud | PostgreSQL (Aiven); SQLite locally | Stores content, custom packs, play statistics (14 tables) |
| Content | `content/` | JSON files | The cards, words, phrases and number ranges |

**Offline-first:** all content is bundled inside the app, so every game works with no internet. The server adds what one phone can't do alone: sharing word packs between phones with a share code, updating content for everyone without a new app release, and learning which cards work from everyone's play.

Numbers: 12 games, 9 main screens, 17 API endpoints plus `/health`, 14 database tables, about 1,750 content items, 93 automated tests.

---

## 2. The real code, explained

### 2.1 The app starts: `app/lib/main.dart`

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Bootstrap.init();
  runApp(const OddballApp());
}

class OddballApp extends StatelessWidget {
  const OddballApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Oddball',
      theme: AppTheme.current,
      home: const HomeScreen(),
    );
  }
}
```

- `main()` is where every Dart program starts. It is `async` because it waits for set-up work.
- It locks the phone to portrait, then `Bootstrap.init()` creates all the app's services (see 2.2).
- `runApp` shows the first widget. `OddballApp` is a **StatelessWidget** (it never changes by itself). Its `build` method returns a `GetMaterialApp`, the GetX version of `MaterialApp`, with the app's theme and the `HomeScreen` as the first page.

### 2.2 Dependency injection with GetX: `app/lib/app/bootstrap.dart`

```dart
class Bootstrap {
  static Future<void> init() async {
    final storage = Get.put(await StorageService.create(), permanent: true);
    final settings = Get.put(SettingsController(storage), permanent: true)..load();
    final content = Get.put(ContentRepository(), permanent: true);
    await content.load();
    final api = Get.put(ApiClient(baseUrl: settings.apiBaseUrl.value, installId: storage.installId), permanent: true);
    final outbox = Get.put(EventOutbox(storage), permanent: true);
    Get.put(ContentPicker(content, storage, outbox), permanent: true);
    Get.put(AudioService(), permanent: true);
    unawaited(Get.put(SoundService(settings), permanent: true).init().catchError((_) {}));
    Get.put(GroupsController(storage), permanent: true).load();
    Get.put(NightController(storage, familyMode: settings.familyMode.value), permanent: true).loadHistory();
    final packs = Get.put(PacksController(storage, api, content), permanent: true)..load();
    final sync = Get.put(SyncService(api, content, outbox), permanent: true);

    // Fire and forget: sync with the API in the background.
    unawaited(() async {
      await sync.sync(region: settings.regionCode.value);
      await packs.syncPending();
    }());
  }
}
```

- `Get.put(x)` creates one object and registers it, so any screen can later get **the same object** with `Get.find<Type>()`. This is **dependency injection**. `permanent: true` keeps it alive for the whole app.
- The order matters: storage first, because settings need storage; the API client needs the settings and the phone's install id.
- `content.load()` loads the **bundled** JSON content before anything else, so the app is playable offline.
- The last block starts a sync with the server **in the background** (`unawaited`), so the home screen never waits for the internet.

### 2.3 GetX state: `app/lib/controllers/night_controller.dart`

```dart
class NightController extends GetxController {
  final players = <Player>[].obs;
  final nightPoints = <String, int>{}.obs;
  final playedGames = <String>[].obs;
  final active = false.obs;

  void startNight(List<Player> group, {required bool familyMode}) {
    players.assignAll(group);
    nightPoints.assignAll({for (final p in group) p.id: 0});
    playedGames.clear();
    active.value = true;
  }

  BlockResult finishBlock(String gameKey, Map<String, int> rawScores) {
    final placement = placementPoints({for (final p in players) p.id: rawScores[p.id] ?? 0});
    placement.forEach((id, points) => nightPoints[id] = (nightPoints[id] ?? 0) + points);
    playedGames.add(gameKey);
    // ...
  }
}
```

And on the home screen (`screens/home_screen.dart`):

```dart
child: Obx(() {
  final groups = _groups.groups.toList();
  final nightOn = _night.active.value;
  return CustomScrollView(/* ... */);
})
```

- A **controller** holds data that several screens share (here: tonight's players and scores). It `extends GetxController` (inheritance).
- `.obs` makes a value **observable**: it announces when it changes.
- `Obx(() => ...)` is a widget that **listens**: when any `.obs` value it reads changes, it rebuilds itself automatically. Nobody has to call a "refresh" by hand.
- `finishBlock` turns a game's raw scores into night points (5 / 3 / 1 for 1st, 2nd, 3rd) using the scoring rules in 2.5.

### 2.4 How a game works: a state machine with phases (`games/reverse_audio/reverse_audio_game.dart`)

```dart
enum _Phase { checking, noMic, passSpeaker, speakerRecord, passCopycat, copycatListen, copycatRecord, groupListen, whoGuessed, reveal }

class _ReverseAudioGameState extends State<ReverseAudioGame> {
  _Phase _phase = _Phase.checking;

  @override
  void initState() {
    super.initState();
    _checkMic();                 // runs once when the screen opens
  }

  @override
  void dispose() {
    _autoStop?.cancel();         // stop timers when the screen closes
    _ticker?.cancel();
    if (_recording) _audio.cancelRecording();
    _audio.stopPlayback();
    super.dispose();
  }

  void _go(_Phase phase) => setState(() => _phase = phase);

  Widget _body(BuildContext context) {
    switch (_phase) {
      case _Phase.passSpeaker: return PassPhoneGate(/* ... */ onReady: () => _go(_Phase.speakerRecord));
      case _Phase.speakerRecord: /* record button */
      // ... one case per phase
    }
  }
}
```

- Every game is a **StatefulWidget**: a screen with a memory. The memory here is `_phase`, which says which step of the game we are on.
- `setState(() => _phase = ...)` changes the phase **and tells Flutter to redraw**. `build` then shows the widgets for the new phase (the `switch`).
- `initState` runs once when the screen opens (check the microphone). `dispose` runs when it closes (cancel timers, switch the mic off) to avoid leaks.
- Reverse Audio flow: speaker records a phrase → phone reverses it → copycat imitates the backwards sound → phone reverses the copy → everyone guesses the original. Scores: the first correct guesser gets 2, the speaker and the copycat get 1 each.

### 2.5 Pure logic with unit tests: `app/lib/logic/scoring.dart`

```dart
const List<int> placementTable = [5, 3, 1];

/// Turns a block's raw scores into night points: 1st 5, 2nd 3, 3rd 1.
/// Ties share the higher placement; a raw score of zero never places.
Map<String, int> placementPoints(Map<String, int> rawScores) {
  final ordered = rawScores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final result = {for (final id in rawScores.keys) id: 0};
  var place = 0;
  int? previous;
  for (var i = 0; i < ordered.length; i++) {
    final entry = ordered[i];
    if (previous == null || entry.value != previous) place = i;   // a tie keeps the same place
    previous = entry.value;
    if (entry.value <= 0) continue;                               // zero points never place
    if (place < placementTable.length) result[entry.key] = placementTable[place];
  }
  return result;
}
```

- The `logic/` folder holds **rules only**, with no screens, so they can be unit-tested (in `app/test/logic`).
- This function sorts players by score (highest first), gives 5, 3, 1 points to the top three, lets **tied players share the higher place**, and never gives points for a score of zero.

### 2.6 Reversing audio on the phone: `app/lib/logic/wav_reverse.dart`

```dart
Uint8List reverseWav(Uint8List bytes) {
  final info = WavInfo.parse(bytes);            // find where the sound samples start and how long they are
  final out = Uint8List.fromList(bytes.sublist(0, info.dataOffset + info.dataLength));
  _writeSizes(out, info);                        // write correct sizes into the header
  final frame = info.blockAlign;                 // bytes per sample frame (2 for 16-bit mono)
  final frames = info.dataLength ~/ frame;
  for (var i = 0; i < frames; i++) {
    final from = info.dataOffset + (frames - 1 - i) * frame;   // read from the end
    final to = info.dataOffset + i * frame;                    // write from the start
    out.setRange(to, to + frame, bytes, from);
  }
  return out;
}
```

- A WAV file = a **header** (format information) + the **sound samples**.
- `WavInfo.parse` walks the file's chunks to find the `data` chunk.
- The loop copies whole sample frames from the end to the start. The header is kept, so the result is still a valid WAV, just backwards.
- `_writeSizes` fixes the size fields, because some Android players refuse a file whose header says it is empty.

### 2.7 How the app talks to the API: `app/lib/services/api_client.dart`

```dart
class ApiClient {
  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 45);

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'X-Install-Id': installId,          // identifies this phone (no login)
      };

  Future<dynamic> get(String path) => _send(() => _client.get(Uri.parse('$_baseUrl$path'), headers: _headers));
  Future<dynamic> post(String path, Object body) =>
      _send(() => _client.post(Uri.parse('$_baseUrl$path'), headers: _headers, body: jsonEncode(body)));
  Future<dynamic> put(String path, Object body) => /* same pattern */;
  Future<dynamic> delete(String path) => /* same pattern */;

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('The server took too long to answer.');
    } catch (_) {
      throw const ApiException('No connection to the server.');
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isEmpty ? null : jsonDecode(response.body);
    }
    throw ApiException(_problemMessage(response), statusCode: response.statusCode);
  }

  // Named calls the rest of the app uses:
  Future<Map<String, dynamic>> catalog() async => Map<String, dynamic>.from(await get('/api/v1/catalog') as Map);
  Future<Map<String, dynamic>> createPack(String name, List<String> items) async => /* post('/api/v1/custom-packs', ...) */;
  Future<void> deletePack(String id) => delete('/api/v1/custom-packs/$id');
}
```

(The bodies of `_send` are shown in simplified form; the structure and behaviour match the real file.)

- **One class does all network work**, using Flutter's `http` package.
- Four **REST** methods: GET (read), POST (create), PUT (update), DELETE (delete).
- `jsonEncode` turns Dart data into JSON text to send; `jsonDecode` turns the JSON reply back into Dart maps and lists.
- Every call is `async`/`await` (doesn't freeze the screen) and has a **45-second timeout**, because the free Azure server can take about 34 seconds to wake up.
- Any failure becomes an `ApiException`. The app catches it and keeps working on its bundled content.
- The `X-Install-Id` header is a random id made once per phone. The server uses it to know who owns which word pack.

`SyncService` (`services/sync_service.dart`) uses this client at start-up: it asks for content newer than the version the phone has, retries a few times, and if it still fails, tries again every 3 minutes (`Timer`) and when the app comes back to the foreground.

### 2.8 The API starts up: `api/src/PartyGames.Api/Program.cs`

```csharp
var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddProblemDetails();
builder.Services.AddPartyGamesRateLimits();
builder.Services.AddPartyGamesStorage(builder.Configuration);   // picks the database (2.9)
builder.Services.AddScoped<ContentImportService>();
builder.Services.AddScoped<UsageService>();
builder.Services.AddScoped<ItemWeightService>();
builder.Services.AddScoped<CustomPackService>();

var app = builder.Build();

app.UseForwardedHeaders();
app.UseExceptionHandler();
app.UseStatusCodePages();
app.UseRateLimiter();

await app.InitializeStorageAsync();      // create tables; import content if the database is empty

app.MapGet("/health", () => Results.Ok(new { status = "ok" }));
app.MapControllers();
app.Run();
```

- `builder.Services.Add...` registers classes in ASP.NET Core's **dependency injection container**. `AddScoped` means one instance per HTTP request.
- The `app.Use...` lines are **middleware**: steps every request passes through (error handling, rate limiting).
- `MapControllers()` connects URLs like `/api/v1/custom-packs` to controller methods.
- `/health` is a tiny endpoint a GitHub Action pings every 10 minutes to keep the free server awake.

### 2.9 Choosing the database: `Data/StorageSetup.cs`

```csharp
public static IServiceCollection AddPartyGamesStorage(this IServiceCollection services, IConfiguration config)
{
    var provider = config["Storage:Provider"] ?? "Sqlite";
    var connection = config["Storage:ConnectionString"] ?? "";

    if (provider.Equals("InMemory", StringComparison.OrdinalIgnoreCase))
    {
        services.AddSingleton<ICustomPackRepository, InMemoryCustomPackRepository>();
        // ... other in-memory repositories
        return services;
    }

    services.AddDbContext<AppDbContext>(options =>
    {
        if (provider.Equals("Postgres", StringComparison.OrdinalIgnoreCase)) options.UseNpgsql(ToNpgsql(connection));
        else options.UseSqlite(connection);
    });
    services.AddScoped<ICustomPackRepository, EfCustomPackRepository>();
    // ... other EF Core repositories
    return services;
}
```

- The settings decide the database: **PostgreSQL** in production (Azure app settings), **SQLite** on a laptop, **InMemory** for quick tests.
- The rest of the code asks for an **interface** (`ICustomPackRepository`), and this method decides which **implementation** it gets. Changing the database needs **no change** in controllers or services.

### 2.10 One full request: creating a word pack (Controller → Service → Repository → EF Core)

**Controller** (`Controllers/CustomPacksController.cs`): the front desk; it only deals with HTTP.

```csharp
[ApiController]
[Route("api/v1/custom-packs")]
public class CustomPacksController(CustomPackService packs) : ControllerBase
{
    [HttpPost]
    [EnableRateLimiting(RateLimits.Writes)]
    public async Task<ActionResult<CustomPackDto>> Create(CustomPackRequest request, CancellationToken ct)
    {
        if (InstallId is not { } installId) return MissingInstallId();                 // 400 if no X-Install-Id
        if (CustomPackService.Validate(request) is { } errors)
            return ValidationProblem(new ValidationProblemDetails(errors));             // 400 with the errors
        var created = await packs.CreateAsync(installId, request, ct);
        return CreatedAtAction(nameof(Get), new { id = created.Id }, created);         // 201 Created
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        if (InstallId is not { } installId) return MissingInstallId();
        return await packs.DeleteAsync(id, installId, ct) switch
        {
            PackOutcome.NotFound => NotFoundProblem(),     // 404
            PackOutcome.Forbidden => ForbiddenProblem(),   // 403: not your pack
            _ => NoContent(),                              // 204
        };
    }
}
```

- `[Route]` and `[HttpPost]` map the URL and method to this function.
- The `CustomPackService` arrives through the **constructor**: dependency injection.
- The controller makes no business decisions. It checks the request, calls the service and returns the right **HTTP status code**.

**Service** (`Services/CustomPackService.cs`): the business rules.

```csharp
public class CustomPackService(ICustomPackRepository repository)
{
    public const int MinItems = 5;
    public const int MaxItems = 200;

    public static Dictionary<string, string[]>? Validate(CustomPackRequest request)
    { /* name 1-40 characters; 5-200 words; no empty, long or duplicate words */ }

    public async Task<CustomPackDto> CreateAsync(string installId, CustomPackRequest request, CancellationToken ct = default)
    {
        var now = DateTimeOffset.UtcNow;
        var pack = new CustomPack
        {
            Id = Guid.NewGuid(),
            OwnerInstallId = installId,               // this phone owns the pack
            Name = request.Name!.Trim(),
            ShareCode = await NewShareCodeAsync(ct),  // six letters a friend can type
            CreatedAt = now,
            UpdatedAt = now,
        };
        pack.Items = BuildItems(pack.Id, request.Items!);
        await repository.AddAsync(pack, ct);
        return ToDto(pack, installId);
    }

    public async Task<PackOutcome> DeleteAsync(Guid id, string installId, CancellationToken ct = default)
    {
        var pack = await repository.GetAsync(id, ct);
        if (pack is null) return PackOutcome.NotFound;
        if (pack.OwnerInstallId != installId) return PackOutcome.Forbidden;   // only the owner may delete
        await repository.DeleteAsync(id, ct);
        return PackOutcome.Ok;
    }
}
```

- Validation, ownership checks and share-code generation live **here**, not in the controller.
- The service depends on the **interface** `ICustomPackRepository`, not on a database. This is **dependency inversion**.

**Repository interface** (`Data/ICustomPackRepository.cs`): what can be done, not how.

```csharp
public interface ICustomPackRepository
{
    Task<IReadOnlyList<CustomPack>> ListByOwnerAsync(string installId, CancellationToken ct = default);
    Task<CustomPack?> GetAsync(Guid id, CancellationToken ct = default);
    Task<CustomPack?> GetByShareCodeAsync(string shareCode, CancellationToken ct = default);
    Task AddAsync(CustomPack pack, CancellationToken ct = default);
    Task UpdateAsync(CustomPack pack, CancellationToken ct = default);
    Task DeleteAsync(Guid id, CancellationToken ct = default);
}
```

**EF Core implementation** (`Data/Ef/EfCustomPackRepository.cs`): the actual database work.

```csharp
public async Task AddAsync(CustomPack pack, CancellationToken ct = default)
{
    db.CustomPacks.Add(pack);          // track the new row
    await db.SaveChangesAsync(ct);     // EF Core writes the SQL INSERT
}
```

**DbContext** (`Data/Ef/AppDbContext.cs`): each `DbSet` is one table.

```csharp
public class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<Region> Regions => Set<Region>();
    public DbSet<Deck> Decks => Set<Deck>();
    public DbSet<ContentItem> ContentItems => Set<ContentItem>();
    public DbSet<WordPair> WordPairs => Set<WordPair>();
    public DbSet<Phrase> Phrases => Set<Phrase>();
    public DbSet<Prompt> Prompts => Set<Prompt>();
    public DbSet<NumberTheme> NumberThemes => Set<NumberTheme>();
    public DbSet<ThemeRange> ThemeRanges => Set<ThemeRange>();
    public DbSet<ChaosValue> ChaosValues => Set<ChaosValue>();
    public DbSet<UsageEvent> UsageEvents => Set<UsageEvent>();
    public DbSet<ItemStat> ItemStats => Set<ItemStat>();
    public DbSet<CustomPack> CustomPacks => Set<CustomPack>();
    public DbSet<CustomPackItem> CustomPackItems => Set<CustomPackItem>();
    public DbSet<ContentState> ContentStates => Set<ContentState>();
}
```

**The whole journey of "save my word pack":**

```
PacksController (Flutter, GetX)
  → ApiClient.post('/api/v1/custom-packs', {name, items})       JSON + X-Install-Id header
  → CustomPacksController.Create                                 checks the request
  → CustomPackService.CreateAsync                                validates, makes share code
  → ICustomPackRepository.AddAsync → EfCustomPackRepository      EF Core
  → PostgreSQL: rows in CustomPacks and CustomPackItems
  ← 201 Created + pack JSON (with share code)
  ← ApiClient jsonDecode → PacksController updates its .obs list → Obx redraws the screen
```

---

## 3. Reference: the project's own study notes

The sections below are the project's study guide (written from the code). They list every folder and file, all 17 endpoints, all 14 tables, how it was deployed, and likely viva questions.


---

### 1. Oddball in one page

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

---

### 2. The Flutter app, file by file

## How the app is built (the big idea)

- **Screens** show things. **Controllers** (GetX) hold state that several screens share. **Services** talk to the outside world (API, disk, speaker, microphone). **Logic** files hold the rules as plain Dart with no Flutter, so they can be unit-tested.
- **GetX** does three jobs: state (`.obs` values + `Obx` widgets rebuild when they change), navigation (`Get.to`, `Get.off`, `Get.back`) and dependency injection (`Get.put` once in `bootstrap.dart`, `Get.find` anywhere).
- **Each game is a state machine.** A game screen keeps a `_phase` enum (e.g. `deal → pass → reveal → clue → vote → result`) and `setState` moves between phases. `PhaseSwitcher` fades each phase in.

## Startup

| File | What it does |
| --- | --- |
| `main.dart` | `main()` → `Bootstrap.init()` → `runApp(OddballApp)`. `GetMaterialApp` with the theme and `HomeScreen`; locks portrait. |
| `app/bootstrap.dart` | **Dependency injection.** `Get.put` for StorageService, SettingsController, ContentRepository, ApiClient, EventOutbox, ContentPicker, AudioService, SoundService, Groups/Night/Packs controllers, SyncService. Starts a background sync. |
| `app/theme.dart` | `AppColors` (cream + candy, dark mode via `AppColors.dark`, game accent), `GameStyle` (one colour + art per game), `Motion` (durations, curves), `AppTheme.current` (`ThemeData`). |

## Controllers (shared state)

| File | Holds |
| --- | --- |
| `settings_controller.dart` | Region, Roman Urdu, family mode, dark mode, music, sounds, vibration, rounds, difficulty per game, Odd One Out role counts, tutorials seen. Saves to SharedPreferences. |
| `groups_controller.dart` | Saved player groups: create, update, touch (most recent first), delete. |
| `night_controller.dart` | Tonight's players, night points, played games, autopilot `nextGame()`, `finishBlock()` turns raw scores into 5/3/1, history. |
| `packs_controller.dart` | Your custom word packs; CRUD through the API with an offline queue. |

## Services (outside world)

| File | Does |
| --- | --- |
| `api_client.dart` | `http` calls to the API with a 45 s timeout and an install id header; throws `ApiException`. |
| `sync_service.dart` | Downloads content deltas; retries 3 times, then every 3 minutes and when the app resumes. |
| `content_repository.dart` | Loads bundled JSON from `assets/content`, applies deltas from the API, caches to a file. |
| `content_picker.dart` | Deals a card for a game using a saved shuffle bag (no repeats) and item weights. |
| `event_outbox.dart` | Queues usage events and uploads them in batches. |
| `storage_service.dart` | Thin wrapper over **SharedPreferences** (JSON in, JSON out) + the install id. |
| `audio_service.dart` | Microphone recording (`record`) and playback for Reverse Audio. |
| `sound_service.dart` | Music loops and sound effects (`audioplayers`), pauses in the background. |

## Logic (pure Dart, unit-tested in `test/logic`)

`scoring.dart` (rank points, 5/3/1 placement, ties share), `hot_seat_rules.dart` (higher/lower, hit tolerance, hit bonus), `everyone_holds_rules.dart` (duel; ties are a draw), `undercover.dart` (role counts, dealing, clue order, who wins), `autopilot.dart` (next game), `spice.dart` (chance of wild/chaos cards), `number_generator.dart`, `region_format.dart` (lakh/crore, currency), `shuffle_bag.dart`, `math_problems.dart`, `validators.dart`, `wav_reverse.dart` (reverses a WAV file byte by byte).

## Models

`player.dart` (Player, PlayerGroup), `game_info.dart`, `content.dart` (DeckItem, WordPair, TextEntry), `number_theme.dart`, `region.dart`, `custom_pack.dart`, `night.dart` (NightRecord for history). Each has `fromJson` / `toJson`.

## Screens (9)

| File | Page |
| --- | --- |
| `home_screen.dart` | Start button, group chips, illustrated game grid (`CustomScrollView` + `SliverGrid`), burger menu (`Drawer`), group options bottom sheet |
| `players_screen.dart` | Add players (`TextField`), auto-saves the group |
| `game_host_screen.dart` | Up next: hero art, options, rounds, How to play; then hosts the game and sends scores to the night |
| `block_summary_screen.dart` | Night leaderboard with count-up numbers, like/dislike, next game |
| `library_screen.dart` | All games that fit tonight's group (`ListView`) |
| `history_screen.dart` | Past nights and winners |
| `packs_screen.dart`, `pack_editor_screen.dart` | Your word packs: list, create, edit, delete, import by code |
| `settings_screen.dart` | Switches, region dropdown, rounds chips |

## Games (12)

`guess_number/` (Hot Seat + Everyone Holds + shell), `guess_it/`, `odd_one_out/`, `reverse_audio/`, `stop_timer/`, `poison/` (Poison Pass + Don't Eat the Poison), `number_duel/`, `word_chain/` (+ duel), `math/` (Math Rush, Math Duel). `game_catalog.dart` lists them; `game_registry.dart` maps a key to its widget; `game_context.dart` gives every game the players, content, settings and an `onComplete(scores)` callback.

## Widgets (reusable)

`big_button.dart` (chunky button), `press_scale.dart` (shrink on press + haptic + tap sound), `how_to_play.dart` (PageView cards), `game_options.dart` (steppers, difficulty slider), `ink_frame.dart` (outlined clipped frame), `pass_phone.dart` (hold-to-reveal secret), `number_keypad.dart`, `option_chips.dart`, `sticker_text.dart` (secret on a highlighter), `player_avatar.dart`, `count_up_text.dart` (animated numbers, staggered lists), `game_scaffold.dart` (game app bar + game menu), `oddball_logo.dart`.

## Class topics → where they are in this app

| Week / topic | Where | Notes |
| --- | --- | --- |
| 1: Widgets, Stateless vs Stateful, lifecycle | every screen; `initState`/`dispose` in all games (e.g. `stop_timer_game.dart` stops its ticker in `dispose`) | `SoundService` reacts to app lifecycle (`didChangeAppLifecycleState`) |
| 2: MaterialApp, themes, external packages | `main.dart`, `app/theme.dart`, `pubspec.yaml` (get, http, shared_preferences, path_provider, record, audioplayers) | Custom font Bricolage in `assets/fonts` |
| 3–4: Dart basics and OOP | `logic/*.dart`, `models/*.dart`: classes, constructors, getters, `fromJson` factories, enums, records | `GameStyle` getters; `SettingsController extends GetxController` (inheritance) |
| 5–6: Project structure, widget tree | folders above; `main()` returns the app | |
| 7: Scaffold, AppBar, SafeArea, Container, Text, Column, Row, buttons | every screen | RichText is not used |
| 8: Animations | `AnimatedOpacity` (tiles that don't fit, Stop the Timer clock), `AnimatedContainer` (chips, dots, difficulty face), `AnimatedSwitcher` (`phase_switcher.dart`, secret reveal), `AnimatedScale` (`press_scale.dart`), staggered list (`StaggerIn` in `count_up_text.dart`), `Ticker` (timers) | No `AnimatedCrossFade` or explicit `AnimationController` |
| 10: Navigation, Drawer, ListView | `Get.to`/`Get.off`/`Get.back` (GetX wraps Navigator); `Drawer` = burger menu; `ListView` in library, history, packs | No BottomNavigationBar, TabBar or Hero |
| 11: Card, ListView, GridView, Stack, CustomScrollView + slivers | Home grid uses `CustomScrollView` + `SliverGrid`; `GridView` in Poison and Math Rush; `Stack` in tiles and hero | |
| 12: Layouts, Wrap, Chip, gestures | `Wrap` chips, `GestureDetector`/`Listener` (hold to reveal), long press on groups, `Slider`, `PageView` swipe | No Draggable or Dismissible |
| 13: Platform channels | not used directly; plugins (`record`, `audioplayers`, haptics) use them under the hood | |
| 14: Database + API integration | SharedPreferences on the phone; REST API + PostgreSQL in the cloud (instead of Firebase) | See file 3 |
| Outcomes: persistence, web services, sensors, APK | SharedPreferences + file cache; `http` REST; microphone + vibration; release APK on GitHub Releases | No Location/Maps |

---

### 3. The API and the database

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

---

### 4. Likely viva questions, with short answers

Practise saying these out loud. Open the file named in each answer so you can show the code.

## The idea

**What is Oddball?** A party game app for one phone: friends pass it round, and the app deals secrets, runs turns, judges guesses and keeps score. 12 games for 2 to 12 players.

**Why is it useful?** Games like Undercover or "guess the salary" need a host who knows the secret and keeps score. The app is that host, so anyone can run a game night anywhere.

## Flutter

**Stateless vs stateful?** `BigButton` is stateless: it only draws what it is given. `StopTimerGame` is stateful: its `_phase`, stopwatch and ticker change over time, so it uses `setState`. See `widgets/big_button.dart` and `games/stop_timer/stop_timer_game.dart`.

**Widget lifecycle?** `initState` starts things (deal cards, start a ticker); `dispose` stops them (ticker, recorder, timers). `SoundService` also listens to the app lifecycle and pauses music in the background.

**How does navigation work?** GetX wraps Flutter's Navigator: `Get.to()` pushes a page, `Get.off()` replaces the current one (game → results), `Get.back()` pops. The burger menu is a `Drawer`.

**What state management did you use and why?** GetX. Controllers (`GetxController`) hold shared data as `.obs` values; `Obx(() => ...)` widgets rebuild when those values change. It also does dependency injection (`Get.put` in `bootstrap.dart`, `Get.find` anywhere).

**Which animations?** `AnimatedScale` on every button press (`press_scale.dart`), `AnimatedSwitcher` to fade game phases and reveal secrets, `AnimatedOpacity` (timer clock disappears, tiles fade when the group is the wrong size), `AnimatedContainer` (chips, page dots, difficulty face), staggered lists and count-up numbers on the results screen. All respect the phone's "reduce motion" setting.

**Lists and grids?** The home game grid is a `CustomScrollView` with a `SliverGrid`; the poison board is a `GridView`; history and packs are `ListView`s.

**Data persistence on the phone?** SharedPreferences, storing JSON: settings, groups, history, the install id, the event outbox. Downloaded content is cached in a file (`path_provider`).

**Sensors / device features?** Microphone (Reverse Audio records and reverses your voice), vibration (haptics on taps and reveals), speaker (music and sound effects).

**How do you make the APK?** `flutter build apk --release`. It is published as a GitHub Release with a download button on the README.

## API and database

**Why do you need an API if the app works offline?** To update content without a new APK, to share word packs between phones with a code, and to collect anonymous usage stats so bad cards appear less.

**Walk me through one request.** Creating a pack: `PacksController` (app) → `ApiClient.post('/api/v1/custom-packs')` → `CustomPacksController.Create` → `CustomPackService.CreateAsync` (validates the name, makes a share code) → `ICustomPackRepository` → `EfCustomPackRepository` → `CustomPacks` and `CustomPackItems` tables → `201 Created` with the pack JSON.

**What is dependency injection here?** In `Program.cs` services and repositories are registered once; controllers receive interfaces in their constructors. `StorageSetup.cs` chooses Postgres, SQLite or in-memory from configuration without touching the controllers.

**What does the database store?** 14 tables: content (regions, decks, cards, word pairs, phrases, prompts, number themes, ranges, chaos values, the content version), custom packs and their items, and usage events with per-card stats. See file 3.

**How do updates reach the phone?** Every row has a version. The phone sends `?since=<its version>` and gets only changed rows (deltas), including deactivated ones to delete.

**How is it secured?** No passwords: each phone has a random install id. Only the owner can edit or delete a pack (`403` otherwise). Content import needs an admin key. Rate limiting stops spamming. Secrets live in Azure app settings, never in git.

**Where is it hosted?** Azure App Service (Free F1) with PostgreSQL on Aiven. A GitHub Action pings it every 10 minutes so it stays awake; the app waits up to 45 s and retries if it is still waking.

## Testing and process

**How did you test it?** 93 automated Flutter tests (scoring, roles, rules, generators, widgets), a Python smoke test for the API, a Node validator for content, and play-testing on a Pixel 8 Pro.

**What was the hardest bug?** The app showed "offline" because the free Azure server takes about 34 s to wake and the app gave up after 12 s. Fixed with a longer timeout, retries and a keep-warm job.

**What would you do next?** Split the API into Domain / Application / Infrastructure / Api projects, polish the results and history screens, and refresh the Odd One Out word pairs.

## Honest gaps (if asked about topics from class)

Not used: Firebase (a REST API + PostgreSQL does the same job), BottomNavigationBar/TabBar (one main flow, so a drawer fits better), Hero animations, Draggable/Dismissible, writing platform-channel code yourself (the `record` and `audioplayers` plugins use platform channels internally), Location/Maps.

---

**Update (14 Dec):** the Reverse Audio record button now shows clear messages when the microphone fails or nothing was recorded, and it has a pulsing ring while recording. That ring uses an `AnimationController` (with Reduce Motion respected), so the note above saying the app has no explicit AnimationController is now out of date.
