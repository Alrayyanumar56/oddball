# Oddball: handoff for the next session

Paste this file (or point Claude at it) at the start of a new chat. It is the whole context.

## Who and what
- **Owner:** Alrayyan (M. Alrayyan Umar), BS Software Engineering, Riphah International University.
- **Course:** Mobile Application Development, Project 2. **Due Fri 18 Dec 2026.** The SOP is in `docs/course-requirements.md`.
  - At least 3 CCPCs: CCPC1, CCPC2 and CCPC8, with CCPC4 and CCPC9 as spares.
  - GitHub is 5 of 25 marks: regular commits, plus a README with screenshots.
  - The database must be **deployed and connected** to the app.
  - The viva can ask for a live code change.
- **App:** Oddball, pass-the-phone party games for one Android phone at a friends' gathering. Inspired by Undercover, the CrossOver Bros "Guess the ___" shorts and Blaise duo games.
- **Repo:** https://github.com/Alrayyanumar56/oddball (branch `main`). On his PC it lives at `D:\Projects\party-games-app`. He runs everything from `D:\Projects\party-games-app\app`.
- **His working style:**
  - Direct and warm, explain why, push back when he drifts.
  - He wants to understand the code for the viva. He doesn't write the API or the screens himself.

## Stack
- **App (`app/`):** Flutter, Android only.
  - Packages: GetX (state and navigation), http, shared_preferences, path_provider, record ^7.2, audioplayers ^6.8.
  - Font: Bricolage Grotesque, bundled.
  - His Flutter is 3.50.1 and Dart 3.14.
- **API (`api/`):** ASP.NET Core Web API on .NET 10 with EF Core 10.
  - SQLite locally, PostgreSQL in production.
  - Endpoints:
    - `/health`
    - `/api/v1/catalog`, `/regions`
    - Content: `/decks/{key}`, `/word-pairs`, `/phrases`, `/prompts`, `/number-themes`
    - `/events`, `/item-weights`
    - CRUD at `/custom-packs` (including `/code/{shareCode}`)
    - `/admin/packs/import`
  - Smoke tests: `api/tests/smoke_test.py`.
- **Deployment:**
  - `render.yaml` is a Render Blueprint using `api/Dockerfile`.
  - Postgres runs on Aiven (or Neon). The env var `Storage__ConnectionString` is set by Alrayyan in Render; **never commit or paste it**.
- **Content:**
  - Lives in `content/packs/*.json` (decks, word pairs, phrases, prompts, number themes, regions).
  - A copy is bundled in `app/assets/content/`.
  - Validate with `python3 content/validate_content.py`.
  - The app syncs content from the API when it can reach it and falls back to the bundled copy offline.
  - `ApiClient.defaultBaseUrl` is `http://10.0.2.2:5080` (emulator to PC). Override it with `--dart-define=API_BASE_URL=https://...` or in the in-app Settings.

## Games
**In the random night:** Guess the Number (formats: Hot Seat or Everyone Holds; themes: money, salary, age, weight), Guess It (11 decks), Odd One Out (Undercover with Mr. White and number rounds), Reverse Audio, Stop the Timer, Poison Pass.
**Duo games:** Number Duel, Don't Eat the Poison.
**Kept out of the random night (still in All games):** Word Chain, Math Rush, Math Duel, Word Chain Duel. Alrayyan finds them boring.

Key rules:
- **Content odds:** there is no warm-up. Every pick is independent: 20% chaos, 30% wild, 50% normal; family mode gives 8% chaos (`lib/logic/spice.dart`).
- **Everyone Holds:** each player asks one question, everyone else answers it in order, then the group hunts the highest or lowest.
- **Hot Seat:** the app judges guesses as Higher / Lower / Got it. Numbers under 100 must be exact; 5% tolerance at 100 and above.
- **Poison:** 6 rows × 4 columns, 4 poison cards.
- **Rounds:** chosen per game (1, 2, 3, 5 or "Everyone once") on the rules card or in Settings.
- **Game menu** (top left, or the back gesture): Skip to next game, Restart this game, Leave.
- **Guess It suggestions:** each deck uses its own prompt scope, `guess-it:<deckKey>`.

## Design: dark bold print (chosen 12 Dec)
- **Colours** (`lib/app/theme.dart`):
  - Page `#16161A`, surfaces `#222228` / `#2D2D35`, outline `#3E3E49`.
  - Text `#F4F1EA`, muted `#A19FA8`.
  - Highlighter `#FFE14D` (primary), stamp red-orange `#FF4A1C` (danger).
- **Secrets** show as dark text on a highlighter block (`StickerText`).
- **Logo:** two ivory dots and a bigger lifted red-orange dot. Brand SVGs are in `app/assets/brand/`; launcher PNGs were generated from them.
- **Rejected looks:** grape purple ("AI slop"), carrom green ("looks like Cricket 17") and white bold print ("too much white").
- **Motion:** each phase fades in alone (`PhaseSwitcher`), with no overlapping cross-fade.

## Status (13 Dec, 02:55)
**Deployed and working.** The phone's home screen shows "Content up to date" from the live API.
- **API:** Azure App Service, Free F1, Linux, .NET 10, UAE North, resource group `oddball-rg`, app `oddball-api`.
  - URL: `https://oddball-api-hma0cwarcyf5dtbg.uaenorth-01.azurewebsites.net` (`/health`, `/api/v1/catalog` both verified).
  - Published from Visual Studio with the profile `api/src/PartyGames.Api/Properties/PublishProfiles/oddball-api - Zip Deploy.pubxml`. Republish the same way after API changes.
  - App settings (set in the portal, never in git): `Storage__Provider=Postgres`, `Storage__ConnectionString` (Aiven URI), `Admin__Key`, `Content__Path=content`.
- **Database:** Aiven free PostgreSQL (`pg-1f8e68e`, free-1-1gb). Aiven powers free services off after inactivity: check it is Running before a demo. Azure Free sleeps too: warm `/health` 2 minutes before presenting.
- **App:** `ApiClient.defaultBaseUrl` is the Azure URL (commit `73e3a2e`); a saved `10.0.2.2` address is ignored. Release APK built and installed on the Pixel 8 Pro.
- Rejected hosts: Render (asks for a card), Azure Southeast Asia (blocked by the Azure for Students region policy).

Screenshots of the current build are in `docs/screenshots/`. `docs/reference/` holds screenshots of another casual-games app Alrayyan showed on 13 Dec, most likely as a look he likes: chunky rounded cards, big colourful tiles per game, a bold display font, a difficulty slider with a character face. Ask him what he wants taken from it before redesigning.

**Next:** Alrayyan will list the current issues from his phone playtest. Fix those first.

Open items after that, in priority order:
1. **Content rewrite:** content is the product.
   - Alrayyan may paste CrossOver Bros short scripts. Use them for register and mix, not to copy lists.
   - Favour real items, real prices and odd numbers over invented jokes.
   - Number themes need real extremes (Rs 10 billion next to minus Rs 10,000) and meme numbers.
   - Generator: `content/generate_prompts.py`. Keep both JSON copies (`content/packs/`, `app/assets/content/`) in sync and run `content/validate_content.py`.
2. **Design pass 2:** game screens beyond the palette (results screens, rules card, block summary), possibly toward the reference look.
3. **Clean architecture for the API** (he asked, like his JobBoard API: Domain / Application / Infrastructure / Api). Do it on a branch, only after the demo build is safe, and republish only once it builds and the smoke tests pass.
4. **Rider:** he will show the API in JetBrains Rider. Open `api/PartyGames.slnx`; local runs use `Storage__Provider=Sqlite`.
5. **Report and viva:**
   - README with the screenshots above, `docs/report-notes.md` CCPC matrix.
   - Update the SDLC Claude Doc: Mr. White, number rounds, no warm-up, formats, the Oddball name.
   - A study page mapping his class topics to the code.
   - He should rewrite `lib/logic/scoring.dart` himself for the viva.

## Gotchas
- **Kotlin incremental caches:** on his PC the build failed with "Could not close incremental caches", because the project is on D: and the pub cache is on C:. Fix: `kotlin.incremental=false` in `app/android/gradle.properties`. Check that it is committed.
- **Corrupt Gradle cache:** stop daemons (`gradlew --stop`, kill `java`), delete `%USERPROFILE%\.gradle\caches`, then rebuild.
- **Phone shows "unauthorized":** accept the USB-debugging prompt on the phone.
- **Accounts and secrets:** never create accounts or handle passwords; Alrayyan does that.
- **Commits:** commit in small steps.
