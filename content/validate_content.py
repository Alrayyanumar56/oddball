"""Validate every content pack before it is imported or bundled.

Usage: python3 content/validate_content.py
Exits with code 1 and lists every problem found.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).parent / "packs"
TIERS = {"normal", "wild", "chaos"}
LOCALES = {"en", "ur-Latn"}
ID_PATTERN = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
problems: list[str] = []


def load(path: pathlib.Path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001 - report any parse failure
        problems.append(f"{path.name}: cannot parse ({exc})")
        return None


def check_common(where: str, item: dict, seen_ids: set[str], region_codes: set[str]):
    item_id = item.get("id", "")
    if not ID_PATTERN.match(item_id):
        problems.append(f"{where}: bad id '{item_id}'")
    if item_id in seen_ids:
        problems.append(f"{where}: duplicate id '{item_id}'")
    seen_ids.add(item_id)
    if item.get("tier", "normal") not in TIERS:
        problems.append(f"{where}: unknown tier '{item.get('tier')}'")
    if item.get("locale", "en") not in LOCALES:
        problems.append(f"{where}: unknown locale '{item.get('locale')}'")
    for region in item.get("regions", ["*"]):
        if region != "*" and region not in region_codes:
            problems.append(f"{where}: unknown region '{region}'")


def main() -> int:
    regions = load(ROOT / "regions.json") or {"regions": []}
    region_codes = {r["code"] for r in regions["regions"]}
    if "INTL" not in region_codes:
        problems.append("regions.json: the INTL fallback region is missing")

    seen_ids: set[str] = set()
    totals: dict[str, int] = {}

    deck_dir = ROOT / "decks"
    deck_keys: set[str] = set()
    for deck_file in sorted(deck_dir.glob("*.json")):
        deck = load(deck_file)
        if not deck:
            continue
        key = deck.get("key")
        if key in deck_keys:
            problems.append(f"{deck_file.name}: duplicate deck key '{key}'")
        deck_keys.add(key)
        texts: set[str] = set()
        for item in deck.get("items", []):
            check_common(f"{deck_file.name}/{item.get('id')}", item, seen_ids, region_codes)
            text = item.get("text", "").strip().lower()
            if not text:
                problems.append(f"{deck_file.name}/{item.get('id')}: empty text")
            if text in texts:
                problems.append(f"{deck_file.name}: duplicate text '{item.get('text')}'")
            texts.add(text)
        totals[f"deck:{key}"] = len(deck.get("items", []))
        if len(deck.get("items", [])) < 30:
            problems.append(f"{deck_file.name}: fewer than 30 items")

    pairs = load(ROOT / "word-pairs.json") or {"pairs": []}
    for pair in pairs["pairs"]:
        check_common(f"word-pairs/{pair.get('id')}", pair, seen_ids, region_codes)
        if pair.get("a", "").lower() == pair.get("b", "").lower():
            problems.append(f"word-pairs/{pair.get('id')}: both words are the same")
    totals["word-pairs"] = len(pairs["pairs"])

    phrases = load(ROOT / "phrases.json") or {"phrases": []}
    for phrase in phrases["phrases"]:
        check_common(f"phrases/{phrase.get('id')}", phrase, seen_ids, region_codes)
    totals["phrases"] = len(phrases["phrases"])

    themes = load(ROOT / "number-themes.json") or {"themes": []}
    theme_keys = set()
    for theme in themes["themes"]:
        theme_keys.add(theme["key"])
        ranges = {r["region"]: r for r in theme["ranges"]}
        if "INTL" not in ranges:
            problems.append(f"theme {theme['key']}: no INTL range")
        for r in theme["ranges"]:
            if not (r["wildMin"] <= r["min"] < r["max"] <= r["wildMax"]):
                problems.append(f"theme {theme['key']}/{r['region']}: ranges out of order")
        for chaos in theme.get("chaos", []):
            check_common(f"theme {theme['key']}/{chaos.get('id')}", chaos, seen_ids, region_codes)
            if chaos.get("relativeTo") not in (None, "min", "max"):
                problems.append(f"theme {theme['key']}/{chaos.get('id')}: bad relativeTo")
            if not chaos.get("flavour"):
                problems.append(f"theme {theme['key']}/{chaos.get('id')}: missing flavour line")
        totals[f"chaos:{theme['key']}"] = len(theme.get("chaos", []))

    prompts = load(ROOT / "prompts.json") or {"prompts": []}
    valid_scopes = theme_keys | {"guess-it", "number", "odd-one-out", "odd-one-out-number"}
    for prompt in prompts["prompts"]:
        check_common(f"prompts/{prompt.get('id')}", prompt, seen_ids, region_codes)
        if prompt.get("scope") not in valid_scopes:
            problems.append(f"prompts/{prompt.get('id')}: unknown scope '{prompt.get('scope')}'")
    totals["prompts"] = len(prompts["prompts"])

    for name, count in totals.items():
        print(f"{name:32} {count:5}")
    print(f"{'total items':32} {len(seen_ids):5}")
    if problems:
        print(f"\n{len(problems)} problem(s):")
        for problem in problems:
            print(" -", problem)
        return 1
    print("\nAll content packs are valid.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
