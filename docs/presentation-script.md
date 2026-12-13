# Oddball: presentation script

About 6–7 minutes, then questions. Lines in quotes are what you say; the rest is what you do.

## Before you walk in (10 minutes early)

- Open the app once so the Azure API wakes up (it takes about 34 seconds from cold).
- Check the Aiven database shows **Running**.
- Phone volume up, Do Not Disturb on, brightness up.
- Have a group of 3–4 players already saved (use the names of people in the room if you can).
- Have VS Code open on `app/lib/logic/wav_reverse.dart` and `app/lib/logic/scoring.dart`.

---

## 1. The hook (30 seconds)

> "Sir, when friends get together, someone always says 'let's play something', and then everyone spends ten minutes deciding what to play. I built **Oddball**: one phone, passed around the room, and it runs the whole game night for you."

> "It's a Flutter app for Android, with my own ASP.NET Core API and a PostgreSQL database deployed on Azure."

## 2. What it does (45 seconds)

Show the home screen.

> "You add your players once, and they're saved as a group. Then you either pick a game, or press **Start a game night** and the app picks a random mix of games for you."

Scroll the game grid.

> "There are games like **Guess the Number**, where everyone guesses things like someone's salary or a celebrity's age; **Odd One Out**, where one player has a different secret word; **Guess It**, twenty yes-or-no questions; **Poison Pass**; and **Reverse Audio Battle**. There are also two-player duo games."

> "Every game has its own colour and illustration, there's dark mode, sound effects and music, and a family-friendly mode that keeps the content clean."

## 3. Live demo: Reverse Audio Battle (2 minutes)

This is the moment people remember. Play one round with sir or someone in the front row.

> "Let me show you the one I'm proudest of technically."

1. Tap **Reverse Audio Battle** → **Let's play**.
2. Hand the phone to the speaker: they hold to see the secret phrase and record it.

> "The phone records the phrase, and then reverses the audio file **on the phone itself**, with no server involved."

3. Copycat listens to the backwards sound and copies it.

> "Now they imitate the backwards sound, and the app reverses *their* recording again."

4. Play the mystery to the room. Let people shout guesses. Reveal.

> "Because the copy was reversed twice, it sounds almost like the original phrase, but garbled. That's where the laughs come from."

## 4. How it's built (1.5 minutes)

> "There are three parts."

**The app (Flutter):**
> "I used **GetX** for state management and navigation, **http** for REST calls, **shared_preferences** to save groups, history and settings, and the **record** and **audioplayers** packages for the microphone and speaker."

**The API (ASP.NET Core, .NET 10):**
> "The API serves all the game content (word decks, phrases, question prompts, number themes) and stores custom word packs that players create and share with a code. It uses **Entity Framework Core** with the **repository pattern**: there's an interface for each repository, with a database version and an in-memory version, chosen through dependency injection in `Program.cs`."

**The database:**
> "SQLite on my machine for development, and **PostgreSQL** in production on Aiven. The API is deployed on **Azure App Service**, and a GitHub Action pings it every ten minutes so it stays awake."

**Offline-first:**
> "The app ships with a copy of all the content built in, so it works with no internet at all. When it can reach the API, it syncs newer content in the background. A party might be somewhere with bad signal, so I designed for that."

## 5. One piece of code (1 minute)

Open `app/lib/logic/wav_reverse.dart`.

> "This is how the audio is reversed. A WAV file has a header, and then the sound samples. I find where the samples start, then copy them from the end to the beginning, one sample frame at a time. The header stays the same. I also rewrite the header's size fields, because some Android players refuse a file whose header says it's empty."

(Or show `scoring.dart` if sir prefers something simpler.)

## 6. Close (20 seconds)

> "So that's Oddball: a Flutter app, a deployed .NET API and a PostgreSQL database, built for a real situation. The code is on GitHub with regular commits, and the latest APK is downloadable from the README. Thank you, sir. I'm happy to take questions."

---

## Likely questions, and short answers

**Why GetX?**
> "It handles state, navigation and dependency injection in one package, and it was used in the course reference app. My controllers, like `NightController` and `GroupsController`, are registered once at startup in `bootstrap.dart`."

**What happens with no internet?**
> "The app uses the bundled content. Events like 'this card was played' go into an outbox and are sent when the connection comes back."

**Why a repository pattern in the API?**
> "So the controllers don't care where data comes from. I can swap the PostgreSQL version for the in-memory one, for example in testing, without changing the controllers."

**Is it clean architecture?**
> "It follows the same layers: Models are the domain, Services and the repository interfaces are the application layer, `Data/Ef` is infrastructure, and Controllers are the API layer. I kept them as folders in one project because the API is small; splitting them into separate projects would be the next step."

**How is the content random but fair?**
> "A shuffle bag: the app draws every card once before repeating, and the API tracks which items get played so popular ones can be weighted."

**What was the hardest bug?**
> "Reverse Audio. Some Android players rejected the recorded WAV because the header sizes weren't filled in, so I repair the header before playing. And the record button could fail silently, so I added clear error messages and made the recorder ignore interruptions."

**How do you test it?**
> "There are 93 unit and widget tests for the game logic, such as scoring, number generation and the rules for each format, plus a Python smoke test that hits every API endpoint."

**If asked for a live code change:** stay calm, say what you're changing out loud, and change something small and visible, for example the record limit `maxClip` in `app/lib/services/audio_service.dart` (5 seconds), or a label string in a game screen, then hot-reload.

---

## Tips

- Talk to sir, not to the phone.
- During the demo, keep the phone where everyone can see the screen.
- If the API is slow, say: "It's on Azure's free tier, so it sleeps when idle. The app keeps working on its built-in content meanwhile." That turns a glitch into a point about your offline design.
