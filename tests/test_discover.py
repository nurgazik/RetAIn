"""Discover words (D97): the pool, the deck's order (community, then taste and horizon cards) and the reader's verdicts."""
import json
import pathlib

import pytest

from conftest import DISCOVER_POOL, EMBED_CALLS, TASTE_THEMES

KEPT = {r["word"] for r in DISCOVER_POOL if r["verdict"] == "keep"} - {"puto"}


@pytest.fixture()
def quiet(monkeypatch):
    """No model call after a save: the examples writer is skipped (it would call the real model)."""
    import service.app as A
    monkeypatch.setattr(A, "_write_examples", lambda *a, **k: None)
    return A


def _deck(client, n=20):
    r = client.get("/v1/discover/next", params={"limit": n})
    assert r.status_code == 200
    return r.json()


def test_pool_loads_kept_words_only_and_never_the_excluded(client):
    words = {c["word"] for c in _deck(client)["cards"]}
    assert words <= KEPT and words                       # no dropped (platelet), no hand-excluded (puto)
    assert not words & {"platelet", "purportedly", "puto"}


def test_loading_twice_changes_nothing_and_a_new_build_replaces_without_deleting(client, tmp_path):
    import service.db as db, service.discover as D
    from service.config import DISCOVER_POOL as path
    con = db.connect()
    assert D.load_pool(con, path) == 0                   # startup already loaded this build
    newer = tmp_path / "labels-newer.json"
    newer.write_text(json.dumps({"meta": {"built": "2027-01-01"}, "words": DISCOVER_POOL[:3]}))
    assert D.load_pool(con, newer) == 3
    assert con.execute("SELECT COUNT(*) FROM discover_pool").fetchone()[0] == len(KEPT)   # old rows kept…
    assert {r[0] for r in con.execute(f"SELECT word FROM discover_pool WHERE {D._CURRENT}")} == \
        {"chide", "countermand", "bugbear"}             # …but only the newest build is served
    con.close()


def test_the_real_labelled_file_loads():
    real = sorted((pathlib.Path(__file__).parent.parent / "data" / "discover").glob("labels-*.json"))[-1]
    import sqlite3
    from service import db, discover as D
    con = sqlite3.connect(":memory:")
    con.executescript(db.SCHEMA)
    n = D.load_pool(con, real)
    assert n > 6000 and not con.execute("SELECT 1 FROM discover_pool WHERE word IN ('puto','minx','spook')").fetchone()


def test_card_shows_the_labellers_meaning(client):
    cards = {c["word"]: c for c in _deck(client)["cards"]}
    plait = cards.get("plait")
    if plait and plait["card"]:                          # the card comes from the local dictionary
        assert plait["sense"] == 1 and "braid" in plait["card"]["senses"][1]["gloss"]


def test_skip_and_know_hide_the_word_without_saving_it(client):
    first = _deck(client)["cards"][0]["word"]
    r = client.post(f"/v1/discover/{first}", json={"verdict": "known", "source": "horizon"})
    assert r.status_code == 200 and r.json()["saved"] is None
    assert first not in {c["word"] for c in _deck(client)["cards"]}
    assert first not in {w["word"] for w in client.get("/v1/words").json()["words"]}


def test_retain_saves_the_word_and_counts_toward_the_first_run(client, quiet):
    before = _deck(client)
    word = before["cards"][0]["word"]
    r = client.post(f"/v1/discover/{word}", json={"verdict": "retained", "source": "horizon"})
    assert r.status_code == 200 and r.json()["saved"]["word"] == word
    after = _deck(client)
    assert after["words"] == before["words"] + 1 and word not in {c["word"] for c in after["cards"]}


def test_a_word_outside_the_pool_or_a_bad_verdict_is_refused(client):
    assert client.post("/v1/discover/platelet", json={"verdict": "skipped"}).status_code == 404
    assert client.post("/v1/discover/chide", json={"verdict": "love"}).status_code == 422


def test_community_words_need_five_other_readers(client):
    import service.db as db
    con = db.connect()
    for i in range(5):
        con.execute("INSERT INTO users (id, created_at) VALUES (?, '2026-12-11')", (f"u{i}",))
        for w in (["godsend"] if i < 5 else []) + (["morass"] if i < 4 else []) + ["platelet"]:
            con.execute("INSERT INTO words (user_id, word, definition, added) VALUES (?,?,'x','2026-12-11')", (f"u{i}", w))
    con.commit()
    con.close()
    cards = _deck(client)["cards"]
    assert cards[0]["word"] == "godsend" and cards[0]["source"] == "community" and cards[0]["readers"] == 5
    assert all(c["source"] != "community" for c in cards[1:])   # morass (4 readers) and platelet (not in pool) aren't


def _save(client, *words):
    """The dev user's own words, straight into the table (no dictionary or model involved); the words they're seeded
    with (data/words.json) are set aside, so the taste order sees only these."""
    import service.db as db
    _deck(client)                                        # the dev user is created on the first request
    con = db.connect()
    uid = con.execute("SELECT id FROM users WHERE apple_sub='dev'").fetchone()[0]
    con.execute("UPDATE words SET status='deleted' WHERE user_id=?", (uid,))
    for w in words:
        con.execute("INSERT INTO words (user_id, word, definition, added) VALUES (?,?,'x','2026-12-12')", (uid, w))
    con.commit()
    con.close()


def test_taste_cards_alternate_with_horizon_cards(client):
    _save(client, "admonish", "marsh")                   # two themes: scolding, swamps and snags
    cards = _deck(client, 6)["cards"]
    assert [c["source"] for c in cards[:4]] == ["taste", "horizon", "taste", "horizon"]
    taste = {c["because"]: c["word"] for c in cards if c["source"] == "taste"}
    assert taste.keys() == {"admonish", "marsh"}         # one card per word of theirs: no batch of near-twins
    assert taste["admonish"] in {"chide", "rebuke", "reprimand", "assail"} and taste["marsh"] in {"morass", "bugbear"}


def test_no_near_twins_in_a_batch_or_after_the_phones_cards(client):
    scolding = TASTE_THEMES[0]
    _save(client, "admonish", "scold")                   # two words of theirs, one theme: one scolding card, not two
    cards = _deck(client, 6)["cards"]
    dealt = [c["word"] for c in cards if c["source"] == "taste" and c["word"] in scolding]
    assert len(dealt) == 1
    r = client.get("/v1/discover/next", params={"limit": 6, "exclude": dealt[0]})
    assert not [c for c in r.json()["cards"] if c["source"] == "taste" and c["word"] in scolding]   # twins wait


def test_horizon_fills_when_taste_runs_out(client):
    _save(client, "admonish")
    cards = _deck(client, 6)["cards"]
    assert [c["source"] for c in cards].count("taste") == 1 and len(cards) == 6


def test_a_readers_words_are_embedded_once(client):
    _save(client, "admonish", "chide")                   # chide is a pool word: its vector is already there
    EMBED_CALLS.clear()                                  # (the seeded words were embedded on the first request)
    import service.db as db
    con = db.connect()
    before = con.execute("SELECT COUNT(*) FROM calls WHERE purpose='discover-embed'").fetchone()[0]
    _deck(client)
    _deck(client)
    assert EMBED_CALLS == [["admonish"]]
    rows = con.execute("SELECT model, tokens_in, usd, host, day FROM calls WHERE purpose='discover-embed' "
                       "ORDER BY id").fetchall()[before:]
    con.close()
    assert len(rows) == 1                                # the one fetch is in the cost log, at OpenRouter's billed price
    assert rows[0]["model"] == "test/embed" and rows[0]["tokens_in"] == 5 and rows[0]["usd"] == pytest.approx(5e-8)
    assert rows[0]["host"] == "test" and rows[0]["day"]


def test_the_deck_works_without_vectors(client, monkeypatch):
    import service.discover as D
    import service.embed as E
    _save(client, "admonish")
    monkeypatch.setattr(E, "embed", lambda *a, **k: (_ for _ in ()).throw(OSError("offline")))
    cards = _deck(client, 6)["cards"]                    # the embedding call fails: horizon cards only
    assert len(cards) == 6 and {c["source"] for c in cards} == {"horizon"}
    monkeypatch.setattr(D, "_pool_vectors", lambda path: None)   # no vectors file at all
    assert {c["source"] for c in _deck(client, 6)["cards"]} == {"horizon"}


def test_words_the_phone_holds_are_not_sent_again(client):
    _save(client, "admonish", "marsh")
    first = [c["word"] for c in _deck(client, 4)["cards"]]
    r = client.get("/v1/discover/next", params={"limit": 4, "exclude": ",".join(first)})
    again = [c["word"] for c in r.json()["cards"]]
    assert again and not set(first) & set(again)


def test_skip_for_now_comes_back_after_30_days_and_a_second_skip_is_final(client):
    import service.db as db, service.discover as D
    cards = _deck(client)["cards"]
    skipped, known = cards[0]["word"], cards[1]["word"]
    client.post(f"/v1/discover/{skipped}", json={"verdict": "skipped", "source": "horizon"})
    client.post(f"/v1/discover/{known}", json={"verdict": "known", "source": "horizon"})
    words = lambda: {c["word"] for c in _deck(client)["cards"]}
    assert skipped not in words() and known not in words()

    def age():                                           # as if every verdict was given just over 30 days ago
        con = db.connect()
        con.execute("UPDATE discover_seen SET at=?", (D._args("x")["back"][:10] + "T00:00:00",))
        con.commit()
        con.close()
    age()
    back = words()
    assert skipped in back and known not in back         # I know it is final; one skip comes back
    client.post(f"/v1/discover/{skipped}", json={"verdict": "skipped", "source": "horizon"})
    age()
    assert skipped not in words()                        # the second skip retires it
    con = db.connect()
    assert con.execute("SELECT skips FROM discover_seen WHERE word=?", (skipped,)).fetchone()[0] == 2
    con.close()


def test_level_moves_rarer_after_i_know_it(client):
    import service.db as db, service.discover as D
    _deck(client)                                        # the dev user is created on the first request
    con = db.connect()
    uid = con.execute("SELECT id FROM users WHERE apple_sub='dev'").fetchone()[0]
    start = D.level(con, uid)
    for w in sorted(KEPT)[:5]:
        D.record(con, uid, w, "known", "horizon", "2026-12-11", f"2026-12-11T00:00:0{len(w) % 10}")
    con.commit()
    assert D.level(con, uid) == pytest.approx(max(start - 5 * D.KNOWN_STEP, D.LOW))
    con.close()


def test_cards_carry_a_short_origin(client):
    from service import discover as D
    cards = _deck(client)["cards"]
    with_origin = [c for c in cards if c["origin"]]
    assert with_origin, "no card has an origin (data/discover/origins-*.json)"
    assert all(len(c["origin"]) <= D.ORIGIN_MAX + 1 for c in with_origin)
    assert D.short_origin("Borrowed from Latin expendō (“to weigh; to pay out”). Doublet of spend.") == \
        "Borrowed from Latin expendō (“to weigh; to pay out”)."
