"""Word anatomy (D103): the code checks on the model's answer, and writing it once per card after a save."""
import json

import pytest

EQUANIMITY = {"source": "etymikon", "layer": "classical", "lang": "la", "lemma": "aequanimitās",
              "parts": [{"form": "aequus", "key": "la:aequus", "kind": "root", "gloss": "equal", "lang": "la"},
                        {"form": "animus", "key": "la:animus", "kind": "root", "gloss": "mind", "lang": "la"},
                        {"form": "-tās", "key": "la:-tas", "kind": "suffix", "gloss": "-ness", "lang": "la"}]}
GOOD = {"parts": [{"text": "equ", "kind": "root", "gloss": "equal"}, {"text": "anim", "kind": "root", "gloss": "mind"},
                  {"text": "-ity", "kind": "suffix", "gloss": None}], "literal": "evenness of mind"}


def test_parse_strips_hyphens_and_checks_the_letters_join_to_the_word():
    from service import anatomy
    a = anatomy.parse("```json\n" + json.dumps(GOOD) + "\n```", "equanimity")
    assert [p["text"] for p in a["parts"]] == ["equ", "anim", "ity"] and a["literal"] == "evenness of mind"
    bad = dict(GOOD, parts=[{"text": "equa", "kind": "root", "gloss": "equal"}] + GOOD["parts"][1:])
    with pytest.raises(ValueError):
        anatomy.parse(json.dumps(bad), "equanimity")   # equaanimity
    with pytest.raises(ValueError):
        anatomy.parse(json.dumps({"none": "because"}), "equanimity")


def test_decide_turns_unusable_or_empty_answers_into_none():
    from service import anatomy
    assert anatomy.decide("not json", "banal") == {"none": "invalid"}
    blank = {"parts": [{"text": "ban", "kind": "root", "gloss": None}, {"text": "al", "kind": "suffix", "gloss": None}],
             "literal": "common"}
    assert anatomy.decide(json.dumps(blank), "banal") == {"none": "no_glosses"}
    assert anatomy.decide(json.dumps({"none": "misleads"}), "banal") == {"none": "misleads"}


@pytest.fixture()
def anatomy_client(client, monkeypatch):
    """The service with Etymikon facts for equanimity only, and the anatomy model stubbed."""
    import generate as G
    from service import anatomy
    anatomy._facts = {"equanimity": EQUANIMITY}
    asked = []

    def fake(system, user, env, purpose="generate", primary=None):
        if purpose != "anatomy":
            raise RuntimeError("only the anatomy step is stubbed here")
        asked.append(json.loads(user))
        G._LAST.row = (purpose, primary["model"], 10, 10, 5)
        G.CALL_LOG.append(G._LAST.row)
        return json.dumps(GOOD), primary["model"]
    monkeypatch.setattr(G, "call_model", fake)
    return client, asked


def test_save_writes_the_anatomy_once_and_the_card_shows_it(anatomy_client):
    from service import anatomy, db
    client, asked = anatomy_client
    con = db.connect()
    lid = con.execute("INSERT INTO lexicon (headword, source, created_at) VALUES ('equanimity', 'model', 'now')").lastrowid
    con.execute("INSERT INTO senses (lexicon_id, ord, pos, gloss) VALUES (?, 1, 'noun', 'Calmness under stress.')", (lid,))
    con.commit()
    assert anatomy.write(con, lid, {}) and asked[0]["meaning"] == "(noun) Calmness under stress."
    assert asked[0]["facts"]["from"] == "la aequanimitās"
    assert anatomy.write(con, lid, {}) == [] and len(asked) == 1        # once per card, shared
    card = __import__("service.dictionary", fromlist=["x"]).cards(con, {lid})[lid]
    assert card["anatomy"]["literal"] == "evenness of mind"
    con.close()


def test_a_word_without_parts_is_none_without_a_model_call(anatomy_client):
    from service import anatomy, db, dictionary
    client, asked = anatomy_client
    con = db.connect()
    lid = con.execute("INSERT INTO lexicon (headword, source, created_at) VALUES ('clout', 'model', 'now')").lastrowid
    con.commit()
    assert anatomy.write(con, lid, {}) == [] and asked == []
    assert json.loads(con.execute("SELECT anatomy FROM lexicon WHERE id=?", (lid,)).fetchone()[0]) == {"none": "no_facts"}
    assert dictionary.cards(con, {lid})[lid]["anatomy"] is None   # the card shows the plain headword
    con.close()


def test_a_gloss_keeps_only_its_first_sense():
    from service import anatomy
    assert anatomy.first_sense("toward, to") == "toward" and anatomy.first_sense("one's own; peculiar") == "one's own"
    assert anatomy.first_sense("") is None and anatomy.first_sense(None) is None
