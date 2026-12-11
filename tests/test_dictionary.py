"""Word cards (D48): the capture flow in diagrams/flow-save-a-word.md, on a tiny fixture
dictionary with the model stubbed."""
import json

import pytest

FIXTURE = [  # Wiktextract-shaped entries
    {"word": "linchpin", "lang_code": "en", "pos": "noun",
     "senses": [{"glosses": ["A pin through an axle."]},
                {"glosses": ["A person or thing critical to a system."], "tags": ["figuratively"],
                 "synonyms": [{"word": "keystone"}, {"word": "cornerstone"}, {"word": "mainstay"},
                              {"word": "anchor"}, {"word": "Linchpin"}, {"word": "see Thesaurus:core"},
                              {"word": "kingbolt", "tags": ["obsolete"]},
                              {"word": "heart", "source": "Thesaurus:core"}]}],
     "sounds": [{"ipa": "/ˈlɪnt͡ʃˌpɪn/"}]},
    {"word": "run", "lang_code": "en", "pos": "verb", "senses": [{"glosses": ["To move quickly on foot."]}],
     "sounds": [{"ipa": "/ɹʌn/", "tags": ["US"]}]},
    {"word": "ran", "lang_code": "en", "pos": "verb",
     "senses": [{"glosses": ["simple past of run"], "tags": ["form-of", "past"], "form_of": [{"word": "run"}]}]},
    {"word": "ran", "lang_code": "en", "pos": "noun", "senses": [{"glosses": ["Yarns coiled on a winch."]}]},
    {"word": "Ran", "lang_code": "en", "pos": "name", "senses": [{"glosses": ["A surname."]}]},
    {"word": "protracted", "lang_code": "en", "pos": "verb",
     "senses": [{"glosses": ["past participle of protract"], "form_of": [{"word": "protract"}]}]},
    {"word": "protracted", "lang_code": "en", "pos": "adj", "senses": [{"glosses": ["Lasting a long time."]}]},
    {"word": "protract", "lang_code": "en", "pos": "verb", "senses": [{"glosses": ["To prolong."]}]},
    {"word": "fraught", "lang_code": "en", "pos": "adj",
     "senses": [{"glosses": ["Laden with cargo."], "tags": ["obsolete"]},
                {"glosses": ["Loaded with anxiety."], "tags": ["obsolete"]}]},
    {"word": "bolster", "lang_code": "en", "pos": "verb", "senses": [{"glosses": ["To support or strengthen."]}]},
    {"word": "bolstered", "lang_code": "en", "pos": "verb",
     "senses": [{"glosses": ["past of bolster"], "tags": ["form-of", "past"], "form_of": [{"word": "bolster"}]}]},
    {"word": "belabour", "lang_code": "en", "pos": "verb", "senses": [{"glosses": ["To explain at excessive length."]}]},
    {"word": "belabor", "lang_code": "en", "pos": "verb",
     "senses": [{"glosses": ["US spelling of belabour"], "tags": ["US", "alt-of"], "alt_of": [{"word": "belabour"}]}]},
    {"word": "gaol", "lang_code": "fr", "pos": "noun", "senses": [{"glosses": ["not English"]}]},
    # D96: a tagged misspelling, an "alternative form" 80× rarer than its main spelling, and a word to near-miss
    {"word": "ubiquitous", "lang_code": "en", "pos": "adj", "senses": [{"glosses": ["Being everywhere at once."]}]},
    {"word": "ubiquitious", "lang_code": "en", "pos": "adj",
     "senses": [{"glosses": ["Misspelling of ubiquitous."], "tags": ["alt-of", "misspelling"],
                 "alt_of": [{"word": "ubiquitous"}]}]},
    {"word": "mischievous", "lang_code": "en", "pos": "adj", "senses": [{"glosses": ["Causing mischief."]}]},
    {"word": "mischevious", "lang_code": "en", "pos": "adj",
     "senses": [{"glosses": ["Alternative form of mischievous."], "tags": ["alt-of", "alternative"],
                 "alt_of": [{"word": "mischievous"}]}]},
    {"word": "auspicious", "lang_code": "en", "pos": "adj", "senses": [{"glosses": ["Of good omen."]}]},
    {"word": "suspicious", "lang_code": "en", "pos": "adj", "senses": [{"glosses": ["Arousing suspicion."]}]},
]


@pytest.fixture()
def dictionary(client, tmp_path, monkeypatch):
    """Build the reference file from FIXTURE and stub the model; yields the list of model calls."""
    import service.dictionary as D
    dump = tmp_path / "fixture.jsonl"
    dump.write_text("\n".join(json.dumps(e) for e in FIXTURE))
    monkeypatch.setattr(D, "DICT_PATH", tmp_path / "wiktionary.db")
    D.build(dump)
    calls = []

    def fake_call_model(system, user, env, purpose="generate"):
        calls.append(user)
        D_G._LAST.row = (purpose, "gemma", 10, 10, 5)  # as the real call logs it
        D_G.CALL_LOG.append(D_G._LAST.row)
        if system == D.EXAMPLES_SYSTEM:
            n = user.count("\n") - 1  # numbered meanings after "WORD:" and "MEANINGS:"
            return json.dumps({"examples": {str(i): [f"example {i}a", f"example {i}b"] for i in range(1, n + 1)}}), "gemma"
        if system == D.SPELLING_SYSTEM:   # D96: Gemma's "did they mean…?"
            typed = user.split("\n")[0].removeprefix("TYPED: ")
            return json.dumps({"answer": SPELLING_GEMMA.get(typed, "unknown")}), "gemma"
        if "WORD: rizz" in user:
            return json.dumps({"real": True, "pos": "noun", "definition": "Charm.", "examples": ["He has rizz."]}), "gemma"
        return json.dumps({"real": False}), "gemma"

    import generate as D_G
    monkeypatch.setattr(D_G, "call_model", fake_call_model)

    def fake_jev(state, questions, **k):   # never the network in tests
        calls.append(("jev", state["typed"]))
        choice, p = SPELLING_JEV.get(state["typed"], ("unknown", 0.9))
        return {"answers": {"meant": {"choice": choice, "probabilities": {choice: p}}}, "model": "jev-test",
                "tokens_in": 100, "ms": 1}
    from service import typesafe
    monkeypatch.setattr(typesafe, "ask", fake_jev)
    D._vocabulary.cache_clear()   # near misses come from this fixture's words
    yield calls
    D._vocabulary.cache_clear()


# D96: what the stubbed judges answer per typed word (default: unknown)
SPELLING_GEMMA = {"rizz": "real", "aucpicious": "auspicious", "auspicius": "auspicious", "suspicius": "suspicious"}
SPELLING_JEV = {"aucpicious": ("auspicious", 0.9), "auspicius": ("auspicious", 0.5), "suspicius": ("auspicious", 0.9)}


def test_lookup_rules(dictionary):
    import service.dictionary as D
    assert [s["gloss"] for s in D.lookup("linchpin")["senses"]] == [
        "A pin through an axle.", "A person or thing critical to a system."]  # Wiktionary order
    assert D.lookup("ran")["headword"] == "run"  # inflection → the lemma's card
    assert D.lookup("protracted")["headword"] == "protracted"  # its own adjective wins
    assert len(D.lookup("fraught")["senses"]) == 2  # every sense obsolete-tagged: keep them all
    assert D.lookup("gaol") is None  # English entries only


def test_saved_words_fold_inflections_only(dictionary):
    import service.dictionary as D
    assert [D.lemma(w) for w in ("bolstered", "ran")] == ["bolster", "run"]  # inflections fold
    # (real Wiktionary also lists "bolstered" as an adjective, "padded", so there it stays itself, like protracted)
    assert D.lookup("belabor")["headword"] == "belabour"  # the card is still the variant's target …
    assert [D.lemma(w) for w in ("belabor", "protracted", "bolster", "zzqx")] == ["belabor", "protracted", "bolster", "zzqx"]


def test_saving_an_inflection_stores_the_lemma(client, dictionary):
    r = client.post("/v1/words", json={"word": "Bolstered"})
    assert r.status_code == 201 and r.json()["word"] == "bolster"


def test_wiktionary_word_gets_card_with_examples(client, dictionary):
    w = client.post("/v1/words", json={"word": "Linchpin"}).json()
    card = w["card"]
    assert card["source"] == "wiktionary" and card["source_url"].endswith("/linchpin")
    # save first, write later: the reply doesn't wait for the model; the examples follow it
    assert card["senses"][1]["examples"] == []
    assert w["definition"] == "A pin through an axle." and w["pos"] == "noun" and not w["unverified"]
    assert len(dictionary) == 1   # written after the reply (TestClient runs background tasks before returning)
    saved = next(x for x in client.get("/v1/words").json()["words"] if x["word"] == "linchpin")
    assert saved["card"]["senses"][1]["examples"] == ["example 2a", "example 2b"]


def test_shared_card_is_reused_without_a_model_call(client, dictionary):
    client.post("/v1/words", json={"word": "ran"})
    assert client.post("/v1/words", json={"word": "run"}).json()["card"]["headword"] == "run"
    assert len(dictionary) == 1  # the second capture reused the shared card


def test_unknown_real_word_is_written_by_the_model(client, dictionary):
    w = client.post("/v1/words", json={"word": "rizz"}).json()
    assert w["card"]["source"] == "model" and w["definition"] == "Charm." and not w["unverified"]


def test_made_up_word_is_unverified_private_and_never_rewritten(client, dictionary):
    w = client.post("/v1/words", json={"word": "asdfgh"}).json()
    assert w["unverified"] and w["card"] is None and w["definition"] == ""
    assert any(x["word"] == "asdfgh" for x in client.get("/v1/words").json()["words"])  # in the user's list
    from service import db
    con = db.connect()
    uid = con.execute("SELECT user_id FROM words WHERE word='asdfgh'").fetchone()[0]
    assert "asdfgh" not in [x["word"] for x in db.learning_words(con, uid)]  # never offered to the engine
    assert con.execute("SELECT COUNT(*) FROM lexicon WHERE headword='asdfgh'").fetchone()[0] == 0  # not shared


def test_model_failure_still_saves_the_word(client, dictionary, monkeypatch):
    import generate as G

    def broken(*a, **k):
        raise RuntimeError("provider down")
    monkeypatch.setattr(G, "call_model", broken)
    w = client.post("/v1/words", json={"word": "linchpin"}).json()
    assert w["card"]["senses"][0]["examples"] == []  # filled by the next backfill


# ---------------------------------------------------------------- rarity (D61)

def test_inflections_come_from_wiktionary_not_guesses(dictionary):
    import service.dictionary as D
    assert D.inflections("bolster") == ["bolstered"]   # "bolsters" etc. aren't in the fixture: not counted
    assert D.inflections("protract") == ["protracted"]  # counted though it has an adjective sense of its own
    assert D.inflections("come to terms") == []


def test_rarity_counts_the_word_family(dictionary):
    from wordfreq import zipf_frequency
    from service import rarity
    assert rarity.zipf("bolster") > zipf_frequency("bolster", "en")  # + bolstered
    assert rarity.zipf("zzqxv") == 0.0


def test_rarity_bands():
    from service.rarity import band
    assert [band(z) for z in (5.6, 4.0, 3.99, 3.0, 2.0, 1.99, 1.0, 0.99, 0.0)] == [
        "common", "common", "occasional", "occasional", "uncommon", "rare", "rare", "rare", "rare"]


def test_every_card_carries_its_rarity(client, dictionary):
    w = client.post("/v1/words", json={"word": "linchpin"}).json()
    assert w["card"]["rarity"]["band"] in ("occasional", "uncommon") and w["card"]["rarity"]["zipf"] > 2
    rizz = client.post("/v1/words", json={"word": "rizz"}).json()  # a model-written card is scored too
    assert rizz["card"]["rarity"] is not None
    bad = client.post("/v1/words", json={"word": "zzqx"}).json()   # unverified: no card, no rarity
    assert bad["card"] is None


def test_cards_from_before_rarity_are_scored_on_startup(client, dictionary):
    import service.db as db
    from service import rarity
    client.post("/v1/words", json={"word": "linchpin"})
    con = db.connect()
    con.execute("UPDATE lexicon SET zipf=NULL"); con.commit()
    assert rarity.backfill(con) >= 1 and rarity.backfill(con) == 0  # idempotent
    assert con.execute("SELECT zipf FROM lexicon WHERE headword='linchpin'").fetchone()[0] > 2
    con.close()


def test_cards_show_editor_written_synonyms_most_common_first(client, dictionary):
    """D89: synonyms Wiktionary's editors wrote on a meaning, not Thesaurus clusters, archaic ones,
    pointers or the word itself; most common first, at most 3 on the card."""
    senses = client.post("/v1/words", json={"word": "linchpin"}).json()["card"]["senses"]
    assert senses[0]["synonyms"] == []
    assert senses[1]["synonyms"] == ["anchor", "keystone", "cornerstone"]  # wordfreq Zipf 4.02, 3.45, 3.39; mainstay (3.06) is 4th
    assert len(dictionary) == 1  # still one model call (examples); synonyms are a lookup


def test_cards_from_before_synonyms_get_them_on_startup(client, dictionary):
    import service.db as db
    import service.dictionary as D
    client.post("/v1/words", json={"word": "linchpin"})
    con = db.connect()
    con.execute("UPDATE senses SET synonyms=NULL"); con.commit()
    assert D.backfill_synonyms(con) == 1 and D.backfill_synonyms(con) == 0  # idempotent
    rows = [r[0] for r in con.execute("SELECT synonyms FROM senses s JOIN lexicon l ON l.id = s.lexicon_id "
                                      "WHERE l.headword='linchpin' ORDER BY ord")]
    assert rows == ["[]", '["anchor", "keystone", "cornerstone", "mainstay"]']
    con.close()


def test_synonym_backfill_waits_for_a_reference_file_with_synonyms(client, dictionary):
    import sqlite3
    import service.db as db
    import service.dictionary as D
    client.post("/v1/words", json={"word": "linchpin"})
    ref = sqlite3.connect(D.DICT_PATH)
    ref.execute("DELETE FROM meta WHERE key='synonyms'"); ref.commit(); ref.close()  # an old build
    con = db.connect()
    con.execute("UPDATE senses SET synonyms=NULL"); con.commit()
    assert D.backfill_synonyms(con) == 0
    assert con.execute("SELECT COUNT(*) FROM senses WHERE synonyms IS NULL").fetchone()[0] > 0
    con.close()


def test_looking_up_a_synonym_saves_nothing_and_calls_no_model(client, dictionary):
    """D92: tapping a synonym shows its card at once (meanings, rarity), no examples yet, nothing written."""
    r = client.get("/v1/lookup", params={"word": "Protract"})   # not in the seeded list (data/words.json)
    assert r.status_code == 200
    body = r.json()
    assert body["saved"] is None and body["card"]["headword"] == "protract"
    assert body["card"]["senses"][0]["gloss"] == "To prolong."
    assert body["card"]["rarity"]["band"] in ("common", "occasional", "uncommon", "rare")
    assert all(s["examples"] == [] for s in body["card"]["senses"])
    assert len(dictionary) == 0
    assert "protract" not in [w["word"] for w in client.get("/v1/words").json()["words"]]
    assert client.get("/v1/lookup", params={"word": "zzqx"}).status_code == 404


def test_examples_are_written_once_and_kept_for_the_save(client, dictionary):
    """D92 option A: the second call writes the shared card's examples (one model call); a later tap and the
    save reuse them free."""
    card = client.post("/v1/lookup", json={"word": "linchpin"}).json()["card"]
    assert card["senses"][1]["examples"] == ["example 2a", "example 2b"]
    assert len(dictionary) == 1
    assert client.get("/v1/lookup", params={"word": "linchpin"}).json()["card"]["senses"][1]["examples"]
    client.post("/v1/lookup", json={"word": "linchpin"})
    assert client.post("/v1/words", json={"word": "linchpin"}).status_code == 201
    assert len(dictionary) == 1  # neither the second tap nor the save called the model
    assert client.post("/v1/lookup", json={"word": "zzqx"}).status_code == 404  # no model-written card for it


def test_a_word_saved_from_a_synonym_remembers_where(client, dictionary):
    """D92: `via` records the word whose synonyms it came from; the lookup then says it's saved; saving it
    again some other way keeps where it first came from."""
    w = client.post("/v1/words", json={"word": "protract", "via": "Prolong"}).json()
    assert w["via"] == "prolong"
    assert client.get("/v1/lookup", params={"word": "protract"}).json()["saved"] == {"id": w["id"], "status": "learning"}
    assert client.post("/v1/words", json={"word": "protract"}).json()["via"] == "prolong"
    assert client.post("/v1/words", json={"word": "ran"}).json()["via"] is None


def test_dictionary_search_lists_real_words_to_look_up(client, dictionary):
    """D94: the typed word (its lemma for an inflection) first, then words starting with it; no names or
    inflections of other words; `saved` marks ones the user has; no model call."""
    hits = client.get("/v1/dictionary", params={"q": "bol"}).json()["results"]
    assert [h["headword"] for h in hits] == ["bolster"]   # "bolstered" is a form of it
    assert hits[0]["gloss"] == "To support or strengthen." and hits[0]["pos"] == "verb" and hits[0]["rarity"]["band"]
    assert [h["headword"] for h in client.get("/v1/dictionary", params={"q": "ran"}).json()["results"]] == ["run"]
    # protracted's first sense is "past participle of protract": left out of a prefix list, shown when typed in full
    assert [h["headword"] for h in client.get("/v1/dictionary", params={"q": "pro"}).json()["results"]] == ["protract"]
    assert client.get("/v1/dictionary", params={"q": "protracted"}).json()["results"][0]["headword"] == "protracted"
    assert client.get("/v1/dictionary", params={"q": "l"}).json()["results"] == []   # two letters at least
    assert client.get("/v1/dictionary", params={"q": "linch"}).json()["results"][0]["saved"]   # seeded in the dev list
    assert len(dictionary) == 0


def test_a_preview_is_recorded_by_its_text(client, dictionary):
    """D94: looking a word up before retaining is an event with the word's text (no word id until it's saved)."""
    from datetime import datetime, timezone
    now = datetime.now(timezone.utc).isoformat()
    r = client.post("/v1/events", json={"events": [
        {"id": "preview-0001", "kind": "preview", "surface": "words", "word": "Churlish", "at": now},
        {"id": "preview-0002", "kind": "preview", "surface": "reader", "word": "churlish", "at": now}]}).json()
    assert r["kept"] == 1 and r["rejected"] == [{"id": "preview-0002", "reason": "word"}]


def test_misspellings_are_corrected_and_real_spellings_kept(dictionary):
    """D96: Wiktionary's misspellings and much rarer "alternative forms" point to the word to save; a regional
    spelling (belabor) and an inflection (ran) are not corrections."""
    import service.dictionary as D
    assert D.lookup("ubiquitious")["corrects"] and D.lookup("ubiquitious")["headword"] == "ubiquitous"
    assert D.lookup("mischevious")["corrects"]           # "alternative form", but 80× rarer than mischievous
    assert not D.lookup("belabor")["corrects"]           # US spelling: stays as typed
    assert not D.lookup("ran")["corrects"]               # an inflection folds via lemma, not a correction
    assert not D.lookup("linchpin")["corrects"]


def test_near_misses_offers_real_words_closest_first(dictionary):
    """D96: candidates for the "did they mean…?" judge: real words within two edits, closest then most common."""
    import service.dictionary as D
    assert D.near_misses("aucpicious") == ["auspicious", "suspicious"]
    assert D.near_misses("linchpinn")[0] == "linchpin"
    assert D.near_misses("zzqx") == [] and D.near_misses("походка") == []


def test_a_wiktionary_misspelling_is_saved_as_the_real_word(client, dictionary):
    """D96: Wiktionary calls it a misspelling → the real word is saved, with what was typed beside it; no judge."""
    w = client.post("/v1/words", json={"word": "ubiquitious"}).json()
    assert w["word"] == "ubiquitous" and w["typed"] == "ubiquitious" and w["card"]["headword"] == "ubiquitous"
    assert not any(isinstance(c, tuple) for c in dictionary)   # Jev never asked
    assert client.post("/v1/words", json={"word": "belabor"}).json()["typed"] is None   # a variant stays as typed


def test_a_typo_both_judges_agree_on_is_corrected(client, dictionary):
    """D96: Gemma and Jev (≥ 0.7) pick the same dictionary word → saved as that word, "you typed" kept."""
    from service import db
    w = client.post("/v1/words", json={"word": "aucpicious"}).json()
    assert w["word"] == "auspicious" and w["typed"] == "aucpicious" and not w["unverified"]
    assert w["card"]["source"] == "wiktionary"
    con = db.connect()
    purposes = [r[0] for r in con.execute("SELECT purpose FROM calls ORDER BY id")]
    assert "spelling" in purposes and "spelling-jev" in purposes   # both calls are logged and costed


def test_an_unsure_or_disagreeing_judge_leaves_the_word_unverified(client, dictionary):
    """D96: a wrong correction teaches the wrong word, so without agreement the word is saved as typed."""
    for typed in ("auspicius", "suspicius"):   # Jev only 0.5 sure; Jev picks a different word
        w = client.post("/v1/words", json={"word": typed}).json()
        assert w["word"] == typed and w["unverified"] and w["typed"] is None, typed


def test_no_suggestions_means_no_jev_call(client, dictionary):
    client.post("/v1/words", json={"word": "zzqx"})
    assert ("jev", "zzqx") not in dictionary


def test_spelling_eval_set_matches_the_dictionary():
    """The frozen spelling eval set (D96, D55): ids unique, judged items carry candidates, and the items code
    decides behave as labelled on the real dictionary (skipped where the 330 MB reference file isn't built)."""
    import pathlib
    import service.dictionary as D
    items = json.loads((pathlib.Path(__file__).parent.parent / "data/evals/golden/spelling.json").read_text())["items"]
    assert len({i["id"] for i in items}) == len(items) >= 150
    assert all("candidates" in i for i in items if i["judged"])
    if not D.DICT_PATH.exists():
        pytest.skip("no reference dictionary")
    for i in items:
        if i["category"] == "wiktionary_misspelling":
            f = D.lookup(i["typed"])
            assert f["corrects"] and f["headword"] == i["expect"]["word"], i["typed"]
        elif i["category"] in ("variant", "real_word_typo"):
            f = D.lookup(i["typed"])
            assert f and not f["corrects"], i["typed"]
        elif i["judged"]:
            assert D.lookup(i["typed"]) is None, i["typed"]   # only words Wiktionary lacks reach the judge
