# Content packs

Content is the product, so it lives here as versioned JSON. The API imports these files into the database on first start (and through `POST /api/v1/admin/packs/import`), and the app ships a copy in `app/assets/content/` so it can play offline before its first sync.

| File | What it holds |
| --- | --- |
| `packs/regions.json` | Currency, number style (lakh/crore or K/M) and unit system per country |
| `packs/number-themes.json` | Money, Salary, Age, Weight: normal and wild ranges per region, chaos values with flavour lines |
| `packs/decks/*.json` | Guess It decks: one file per deck |
| `packs/word-pairs.json` | Odd One Out word pairs |
| `packs/phrases.json` | Reverse Audio Battle (Copycat) phrases |
| `packs/prompts.json` | "Stuck?" question suggestions per theme |

## Item fields

- `id`: stable, never reused (`food-pizza`).
- `tier`: `normal`, `wild` or `chaos` (section 5.1 of the SDLC document). Players never see it.
- `regions`: `["*"]` for everywhere, or country codes such as `["PK", "IN"]`.
- `locale`: `en` or `ur-Latn` (Roman Urdu).
- `familySafe`: `false` hides the item when family-friendly mode is on.

Run `node content/validate_content.mjs` after editing (the `.py` validator does the same where Python is installed); it checks ids, tiers, duplicates, references and that `app/assets/content/` matches `content/packs/`.

`packs/prompts.json` is generated: edit the lists in `content/generate_prompts.mjs` and run `node content/generate_prompts.mjs` from the repo root (it writes both copies). `generate_prompts.py` is only a pointer to it.

When you change a pack file, bump its `version` by 1 so installed apps pick it up on their next sync.
