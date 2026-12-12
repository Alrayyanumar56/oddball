# Read this first

## Update, 12 Dec afternoon

- **New name: Oddball.** Repo `Alrayyanumar56/oddball`, Dart package `oddball`, Android label "Oddball". The run command below now uses `--project-name oddball`.
- **New look.** Grape table background, sticker-coloured labels, Bricolage Grotesque bundled. New logo and launcher icons. Figma file and tokens: `docs/design.md`.
- **Odd One Out** now has Mr. White (5+ players), a "Mr. White can give the first clue: Off / On / Random" choice (off by default, remembered), and number rounds (everyone gets a salary or an age; the undercover's is 3–10× off). Rules are in `lib/logic/undercover.dart` with tests.
- **Hot Seat** now plays like the videos: guess out loud, the phone says Higher, Lower or Got it, and laps repeat up to 3 times. The holder only scores when people get close, so lying backfires. Rules: `lib/logic/hot_seat_rules.dart`.
- **Content rewritten.** Scenario questions ("stack it in notes and stand on it…", "McDonald's order with this"), number-structure questions (digits, negative, meme number), weird numbers (-1, 0, 2.50, 69, a billion) with no joke captions, and real or famous-fictional items (Krabby Patty, Vaseline, GTA 6 case) instead of invented gags.
- **Smaller changes:**
  - Theme chips on Guess the Number.
  - "Choose game" on the round summary.
  - A Family switch on the Players screen.
  - Question ideas in Guess It.
  - A ± key on the keypad.
  - A fix for scoring negative numbers.


Built overnight on 12 Dec 2026, while you slept. This page lists what exists, what has been checked, what has not, and what to do next, in that order.

## What is in the repo

| Part | State |
| --- | --- |
| `api/` ASP.NET Core Web API (.NET 10) | Complete. Builds with no warnings. 16 of 16 smoke tests pass |
| `content/` launch content | 1,486 items across 11 decks, word pairs, phrases, prompts, number themes and 6 regions. The validator passes |
| `app/` Flutter app | Complete source: 12 games, 9 app screens, services, controllers and 64 tests. **It has never been compiled** (see below) |
| `docs/` | Course requirement mapping and report notes, including the CCPC matrix draft |

## What was checked, and what was not

**Checked:**
- The API runs and answers correctly: content sync, deltas, region fallback, event dedup, custom pack CRUD with ownership, admin import.
- The EF Core / PostgreSQL code type-checks.
- Every content pack passes the validator.
- The tricky logic was re-implemented in Python and checked over many seeds: shuffle bag, spice tiers, number rounding and spread, WAV reversal, math options, lakh/million grouping and Word Chain turn order.
- Every Dart file was parsed for syntax. Imports resolve, every `Get.find` has a matching `Get.put`, and the constructor and method names the screens call exist.

**Not checked:** no Dart or Flutter SDK could be installed here, so `flutter analyze`, `flutter test` and an actual run have never happened. Expect a handful of compile errors on the first run (a wrong named argument, a missing import, a type mismatch). They should be quick to fix, but none of them have been seen yet.

## Run it (about 20 minutes)

Everything below runs on your PC, in `D:\Projects\party-games-app`.

### 1. Put the repo on GitHub

```powershell
cd D:\Projects\party-games-app
git status            # should be clean, branch main
```

If `git status` complains about `index.lock`, delete `.git\index.lock` and run it again.

If the `oddball` repo doesn't exist yet, open github.com/new and create it (name `oddball`, public, no README, no .gitignore). Then:

```powershell
git remote add origin https://github.com/Alrayyanumar56/oddball.git
git push -u origin main
```

### 2. Generate the Android platform files

The repo only has `lib/`, `test/`, `assets/`, the pubspec and the two Android manifests. Let Flutter create the rest; it does not overwrite files that already exist:

```powershell
cd D:\Projects\party-games-app\app
flutter create . --platforms=android --org com.alrayyan --project-name oddball
flutter pub get
flutter analyze
flutter test
flutter run
```

Then commit what `flutter create` generated (`android/` Gradle files, `MainActivity`) as its own commit.

If `flutter pub get` complains about `record` 7: it needs Flutter 3.44 or newer. Run `flutter upgrade`, or change it to `record: ^6.0.0` in `pubspec.yaml`.

### 3. Run the API (optional for playing)

The app plays fully offline with the bundled content. The API is needed for content sync, sharing word packs by code, and usage stats.

```powershell
cd D:\Projects\party-games-app\api\src\PartyGames.Api
dotnet run
# then, in another terminal:
python ..\..\tests\smoke_test.py http://localhost:5080 local-dev-admin-key
```

The emulator reaches it at `http://10.0.2.2:5080`, which is the app's default. For a real phone on the same Wi-Fi, set the server address in the app's Settings to `http://<PC's LAN IP>:5080` and allow port 5080 through Windows Firewall.

### 4. Deploy (for "live database and live APIs")

You need to create these accounts and enter the secrets yourself. Nothing secret is in the repo, and it should stay that way.

1. **Aiven** → a free PostgreSQL service. Copy host, port, database, user and password.
2. **Render** → New → Blueprint → pick this repo. `render.yaml` defines the service.
3. In Render's environment settings, set `Storage__ConnectionString` to
   `Host=<host>;Port=<port>;Database=defaultdb;Username=avnadmin;Password=<password>;SSL Mode=Require`
   `Admin__Key` is generated by Render.
4. When it is live, open `https://<your-service>.onrender.com/health`, then run the smoke tests against that URL with the admin key.
5. Build the app against it: `flutter build apk --dart-define=API_BASE_URL=https://<your-service>.onrender.com`

The free Render tier sleeps after inactivity, and the first request can take about a minute. Wake it before the demo.

## Things to sort out this week

1. **Get the instructor's approval for the idea.** The SOP requires it, and you are switching away from the Manhunt plan. Tell Najam too.
2. **Rewrite `app/lib/logic/scoring.dart` yourself.** It is short: distance, Hot Seat rank points with ties, placement points. `test/logic/scoring_test.dart` already pins the behaviour, so you know when you have it right. Your viva answer then comes from code you wrote. The SOP says the instructor may ask you to modify the implementation live.
3. **Commit history.** Five of the 25 marks are for "regular commits that show genuine development progress". About 120 commits made in one night will look like what they are. From now until Friday, commit your own work as you do it: first-run fixes, the scoring rewrite, the deploy, screenshots. That spreads real progress across the week.
4. **Screenshots.** The README and the report both need them. Take them after the first successful run and add them to `docs/screenshots/`.
5. **The report.** `docs/report-notes.md` has the CCPC matrix draft and maps every item in SOP section 8.3 to where the material already is.
6. **Read the code you will be asked about**: `night_controller.dart`, `content_picker.dart`, `shuffle_bag.dart`, `spice.dart` and one game (Hot Seat is the best one to know).

## Not done

- Figma screens (the design system is in `lib/app/theme.dart`; the Figma file was not started).
- Play Store. A new personal developer account needs a closed test with 12 testers for 14 days before production, so that cannot happen by Friday anyway.
- Movie-by-frame and other big-screen games (planned for a later web version).
