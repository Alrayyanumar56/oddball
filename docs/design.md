# Oddball design

Figma file: https://www.figma.com/design/mhhwiKMY3t74DdmZ3FQLLg

It holds the colour variables, the components (buttons, chips, avatar), five key screens and a brand board.

![Wordmark](brand/wordmark.png)

## Direction

The games come from short-form "guess the ___" videos: three people, a big outlined label over each head, and a reveal. Oddball borrows that vocabulary instead of a generic app look.

- **The table.** A deep grape background (`#1F1033`), like card-table felt under dim party lighting. Every screen is read from arm's length, so contrast stays high.
- **The stickers.** Secrets and reveals ("Rs 6 lakh", "Lower", "Krabby Patty") use outlined sticker text: a bright fill with a thick dark edge and a slight tilt. Nothing else does. That keeps the one loud element special.
- **Seat colours.** Each player gets a sticker colour (yellow, blue, green, pink, orange, lilac). It's the same idea as the coloured labels in the videos, and it lets people find their own name at a glance.
- **One typeface.** Bricolage Grotesque (SIL Open Font License), bundled with the app. ExtraBold for headings and stickers, SemiBold for labels, Regular for body text.

## The logo

Three balls in a row, with the middle one lifted, bigger and yellow: the odd one out. It's drawn from the same geometry everywhere:

- the launcher icon (`app/android/app/src/main/res/mipmap-*`)
- the home-screen header (`OddballMark` in `app/lib/widgets/oddball_logo.dart`)
- the SVGs in `app/assets/brand/`

## Tokens

| Token | Hex | Used for |
| --- | --- | --- |
| table/background | `#1F1033` | Screens |
| table/surface | `#2C1A47` | Cards |
| table/surface-high | `#3A2559` | Inputs, secondary buttons, unselected chips |
| sticker/yellow | `#FFD84A` | Primary actions, selected chips, the main sticker colour |
| sticker/blue, green, pink, orange, lilac | | Seat colours and verdicts (blue for higher, pink for lower, green for a hit) |
| ink/text | `#FFF7EC` | Text. A warm white is easier on the eyes at night |
| ink/muted | `#B3A4CC` | Secondary text |
| ink/sticker-edge | `#120820` | Outline around sticker text |

The code mirrors these in `app/lib/app/theme.dart` (`AppColors`).

## Motion

- Buttons scale to 0.97 for 140 ms with an ease-out curve when pressed.
- Lists stagger in.
- Reveals count up.
- All of it is skipped when the phone's "remove animations" setting is on.
