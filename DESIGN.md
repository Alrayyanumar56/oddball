---
name: Oddball candy
description: Bright party-game look. Warm cream page, chunky rounded cards, one saturated colour per game, illustrated tiles and faceless characters. Adapted from the "cream canvas + single-colour feature cards" pattern in the design-md library (Clay), and from the casual-games app Alrayyan showed on 13 Dec.

colors:
  canvas: "#FFF6E9"        # warm cream page
  surface: "#FFFFFF"       # cards, sheets
  surface-soft: "#FBEBD3"  # chips, unselected pills, keypad
  hairline: "#EADCC6"
  ink: "#1E2140"           # deep navy text and outlines
  body: "#4A4D68"
  muted: "#6B6D84"
  primary: "#FF5A36"       # logo red-orange: main CTA
  primary-shade: "#C9381A" # chunky bottom edge of primary buttons
  secret: "#FFE14D"        # highlighter block behind secrets
  success: "#1B7F4C"
  danger: "#C8262B"
  # one colour per game (tile background, rules header, accents in that game)
  game-number: "#FFC53D"   # Guess the Number, sunflower
  game-guess-it: "#4CB8F5" # Guess It, sky
  game-odd: "#7A58EA"      # Odd One Out, grape
  game-audio: "#FF6B8A"    # Reverse Audio, bubblegum
  game-timer: "#2BC4A4"    # Stop the Timer, mint
  game-poison: "#8BD650"   # Poison Pass / Don't Eat the Poison, lime
  game-duel: "#FF9447"     # Number Duel, tangerine
  game-word: "#5B8DEF"     # Word Chain (+ duel), cornflower
  game-math: "#F2668B"     # Math Rush / Math Duel, rose

typography:
  family: Bricolage Grotesque (bundled)
  display: 800, 32-40px, tight (-0.5px), used for screen titles and game names
  tile-title: 800, 18px, uppercase, on game tiles
  title: 800, 20px
  body: 400, 16px, line height 1.45
  label: 600, 14px
  caption: 600, 12px, uppercase, +1px tracking

rounded:
  sm: 12px
  md: 18px
  lg: 24px     # cards, tiles
  pill: 999px

spacing: [4, 8, 12, 16, 20, 24, 32]

elevation:
  chunky: solid offset shadow 0 4px 0 in a darker shade of the element's own colour (no blur). Buttons press down 4px on tap.
  card: 0 2px 0 hairline + 1.5px ink at 8% opacity border
---

## Principles
- **Bright, not loud.** The page stays cream; colour lives in game tiles and buttons. Never more than one saturated colour per component.
- **Every game owns a colour.** Its tile, its rules screen header, its primary button inside the game all use it, so a player recognises the game from across the room.
- **Chunky and tappable.** 24px radius cards, 56px+ buttons with a solid bottom edge that presses down. Phones get passed around: big targets.
- **Art, not icons.** Game tiles carry an illustration. How-to-play uses small scenes of faceless people (flat, rounded, skin tones varied, no facial features) passing the phone, whispering, pointing.
- **Navy, not black.** Text and outlines are ink `#1E2140`. No pure black or pure white page.

## Home
1. Header: logo + wordmark, burger menu at right (Word packs, History, Settings).
2. Big primary CTA "Start a game night", with the chosen group under it ("Najam, Aryan · change").
3. "Groups" row: horizontal chips of saved groups (avatar stack + name), last chip is "+ New group". Long-press a chip opens a bottom sheet with Rename / Edit players / Delete, not a floating popup menu.
4. "Pick a game": 2-column grid of illustrated tiles, one per game, colour per game, name in uppercase at top-left with a short underline, player count badge bottom.

## Game intro ("Up next")
- Header band in the game colour with the tile art.
- Game options card (per game): e.g. Odd One Out: number of Undercovers (0-3) and Mr. Whites (0-2) as steppers; Guess the Number: format + theme; Stop the Timer and Math Rush: difficulty slider (Easy / Medium / Hard / Extra hard) with a face that changes mood.
- Rounds pills.
- `?` button opens How to play.

## How to play
- Paged cards (dots), one step per card: illustration on top, one short sentence under it.
- Buttons: back, "Got it" (primary), next. "Skip" text button top-right always visible.

## Contrast
- Small text on cream uses ink, muted `#6B6D84`, teal `#137A66` or primary-shade `#C9381A`; never raw primary, sky or lime.
- Game colours that are light (number, guess-it, timer, poison, duel, audio, word, maths) take navy ink; odd-one-out takes white.
