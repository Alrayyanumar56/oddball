"""Black-box tests for the Party Games API.

Run against any running instance (local, or the live Render URL):
    python3 api/tests/smoke_test.py http://localhost:5080 local-dev-admin-key

Only the Python standard library is used, so it runs anywhere.
Each test prints PASS or FAIL; the exit code is the number of failures.
"""
import json
import sys
import urllib.error
import urllib.request
import uuid

BASE = (sys.argv[1] if len(sys.argv) > 1 else "http://localhost:5080").rstrip("/")
ADMIN_KEY = sys.argv[2] if len(sys.argv) > 2 else "local-dev-admin-key"
failures = 0


def call(method, path, body=None, headers=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(BASE + path, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    for key, value in (headers or {}).items():
        req.add_header(key, value)
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            raw = resp.read()
            return resp.status, (json.loads(raw) if raw else None)
    except urllib.error.HTTPError as err:
        raw = err.read()
        try:
            return err.code, json.loads(raw) if raw else None
        except json.JSONDecodeError:
            return err.code, raw.decode(errors="replace")


def test(name):
    def wrap(fn):
        global failures
        try:
            fn()
            print(f"PASS  {name}")
        except Exception as exc:  # noqa: BLE001 - report every failure
            failures += 1
            print(f"FAIL  {name}: {exc}")
        return fn
    return wrap


def expect(condition, message):
    if not condition:
        raise AssertionError(message)


@test("health endpoint answers ok")
def _():
    status, body = call("GET", "/health")
    expect(status == 200 and body["status"] == "ok", f"{status} {body}")


@test("catalog lists 12 games, the decks and a content version")
def _():
    status, body = call("GET", "/api/v1/catalog")
    expect(status == 200, status)
    expect(len(body["games"]) == 12, f"games: {len(body['games'])}")
    expect(len(body["decks"]) >= 11, f"decks: {len(body['decks'])}")
    expect(body["contentVersion"] >= 1, body["contentVersion"])
    food = next(d for d in body["decks"] if d["key"] == "food")
    expect(food["itemCount"] > 100, food)


@test("regions include Pakistan and the international fallback")
def _():
    status, body = call("GET", "/api/v1/regions")
    codes = {r["code"] for r in body}
    expect(status == 200 and {"PK", "INTL"} <= codes, codes)
    pk = next(r for r in body if r["code"] == "PK")
    expect(pk["numberStyle"] == "lakh", pk)


@test("a deck returns its items with tiers and regions")
def _():
    status, body = call("GET", "/api/v1/decks/food")
    expect(status == 200, status)
    expect(len(body["items"]) > 100, len(body["items"]))
    item = body["items"][0]
    expect({"id", "text", "tier", "regions", "locale", "familySafe"} <= set(item), item)
    expect(body["removedIds"] == [], body["removedIds"])


@test("a deck asked for since its current version returns nothing new")
def _():
    _, deck = call("GET", "/api/v1/decks/food")
    status, body = call("GET", f"/api/v1/decks/food?since={deck['version']}")
    expect(status == 200 and body["items"] == [], body)


@test("an unknown deck is a 404")
def _():
    status, _ = call("GET", "/api/v1/decks/no-such-deck")
    expect(status == 404, status)


@test("number themes resolve ranges for the region, falling back to INTL")
def _():
    _, pk = call("GET", "/api/v1/number-themes?region=PK")
    _, us = call("GET", "/api/v1/number-themes?region=US")
    _, xx = call("GET", "/api/v1/number-themes?region=XX")
    money = lambda themes: next(t for t in themes if t["key"] == "money")
    expect(money(pk)["range"]["min"] == 100, money(pk)["range"])
    expect(money(us)["range"]["min"] == 1, money(us)["range"])
    expect(money(xx)["range"]["region"] == "INTL", money(xx)["range"])
    expect(len(money(pk)["chaos"]) >= 5, "chaos values missing")
    age = next(t for t in pk if t["key"] == "age")
    expect(age["range"]["region"] == "INTL", age["range"])


@test("word pairs, phrases and prompts are served")
def _():
    _, pairs = call("GET", "/api/v1/word-pairs")
    _, phrases = call("GET", "/api/v1/phrases?locale=ur-Latn")
    _, prompts = call("GET", "/api/v1/prompts")
    expect(len(pairs["items"]) >= 150, len(pairs["items"]))
    expect(phrases["items"] and all(p["locale"] == "ur-Latn" for p in phrases["items"]), "locale filter")
    expect({p["scope"] for p in prompts["items"]} >= {"money", "age", "guess-it"}, "scopes")


install = str(uuid.uuid4())
events = [
    {"id": str(uuid.uuid4()), "type": "serve", "gameKey": "guess-it", "itemId": "food-durian", "createdAt": "2026-12-12T00:00:00Z"}
    for _ in range(30)
] + [
    {"id": str(uuid.uuid4()), "type": "reroll", "gameKey": "guess-it", "itemId": "food-durian", "createdAt": "2026-12-12T00:00:00Z"}
    for _ in range(20)
]


@test("usage events are accepted once and deduplicated on retry")
def _():
    status, body = call("POST", "/api/v1/events", {"installId": install, "events": events})
    expect(status == 200 and body["accepted"] == 50, f"{status} {body}")
    status, body = call("POST", "/api/v1/events", {"installId": install, "events": events})
    expect(status == 200 and body["accepted"] == 0 and body["duplicates"] == 50, f"{status} {body}")


@test("event batches are validated")
def _():
    too_many = [dict(events[0], id=str(uuid.uuid4())) for _ in range(101)]
    status, _ = call("POST", "/api/v1/events", {"installId": install, "events": too_many})
    expect(status == 400, f"101 events: {status}")
    bad_type = [dict(events[0], id=str(uuid.uuid4()), type="hack")]
    status, _ = call("POST", "/api/v1/events", {"installId": install, "events": bad_type})
    expect(status == 400, f"bad type: {status}")
    status, _ = call("POST", "/api/v1/events", {"installId": "", "events": events[:1]})
    expect(status == 400, f"no install id: {status}")


@test("an item skipped by most players is down-weighted and flagged")
def _():
    status, body = call("GET", "/api/v1/item-weights?deck=food")
    expect(status == 200, status)
    durian = next(w for w in body if w["itemId"] == "food-durian")
    expect(durian["served"] == 30 and durian["flagged"], durian)
    expect(abs(durian["weight"] - (1 - 20 / 30) ** 2) < 0.001, durian["weight"])


owner = {"X-Install-Id": str(uuid.uuid4())}
stranger = {"X-Install-Id": str(uuid.uuid4())}
pack_state = {}


@test("custom packs need an install id and valid content")
def _():
    good = {"name": "Uni friends", "items": ["Canteen", "Viva", "Attendance", "Quiz", "Hostel"]}
    status, _ = call("POST", "/api/v1/custom-packs", good)
    expect(status == 400, f"no header: {status}")
    status, body = call("POST", "/api/v1/custom-packs", {"name": "", "items": ["a", "a", "b"]}, owner)
    expect(status == 400, f"invalid pack: {status}")
    expect("errors" in body, body)


@test("a custom pack can be created, listed and found by share code")
def _():
    status, body = call("POST", "/api/v1/custom-packs",
                        {"name": "Uni friends", "items": ["Canteen", "Viva", "Attendance", "Quiz", "Hostel"]}, owner)
    expect(status == 201, f"{status} {body}")
    expect(len(body["shareCode"]) == 6, body)
    pack_state.update(body)
    status, mine = call("GET", "/api/v1/custom-packs", headers=owner)
    expect(status == 200 and any(p["id"] == body["id"] for p in mine), mine)
    status, shared = call("GET", f"/api/v1/custom-packs/code/{body['shareCode']}")
    expect(status == 200 and shared["name"] == "Uni friends", shared)


@test("only the owner can update or delete a custom pack")
def _():
    pack_id = pack_state["id"]
    update = {"name": "Uni friends v2", "items": ["Canteen", "Viva", "Attendance", "Quiz", "Hostel", "Exam hall"]}
    status, _ = call("PUT", f"/api/v1/custom-packs/{pack_id}", update, stranger)
    expect(status == 403, f"stranger update: {status}")
    status, body = call("PUT", f"/api/v1/custom-packs/{pack_id}", update, owner)
    expect(status == 200 and len(body["items"]) == 6, f"{status} {body}")
    status, _ = call("DELETE", f"/api/v1/custom-packs/{pack_id}", headers=stranger)
    expect(status == 403, f"stranger delete: {status}")
    status, _ = call("DELETE", f"/api/v1/custom-packs/{pack_id}", headers=owner)
    expect(status == 204, f"owner delete: {status}")
    status, _ = call("GET", f"/api/v1/custom-packs/{pack_id}", headers=owner)
    expect(status == 404, f"after delete: {status}")


@test("admin import rejects a missing or wrong key")
def _():
    status, _ = call("POST", "/api/v1/admin/packs/import", {"decks": []})
    expect(status == 401, f"no key: {status}")
    status, _ = call("POST", "/api/v1/admin/packs/import", {"decks": []}, {"X-Admin-Key": "wrong"})
    expect(status == 401, f"wrong key: {status}")


@test("admin import adds new items and bumps the deck version")
def _():
    _, before = call("GET", "/api/v1/decks/food")
    pack = {"decks": [{"key": "food", "name": "Food", "label": "Guess the Food", "game": "guess-it",
                       "items": [*({k: i[k] for k in ("id", "text", "tier", "regions", "locale", "familySafe")}
                                   for i in before["items"]),
                                 {"id": "food-test-mango-lassi", "text": "Mango lassi", "tier": "normal",
                                  "regions": ["*"], "locale": "en", "familySafe": True}]}]}
    status, body = call("POST", "/api/v1/admin/packs/import", pack, {"X-Admin-Key": ADMIN_KEY})
    expect(status == 200, f"{status} {body}")
    status, delta = call("GET", f"/api/v1/decks/food?since={before['version']}")
    expect([i["id"] for i in delta["items"]] == ["food-test-mango-lassi"], delta["items"])


print(f"\n{failures} failure(s)")
sys.exit(failures)
