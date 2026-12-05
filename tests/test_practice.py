"""Daily practice (D56): set building, the fill-in check, the Jev-first judge and the schedule,
with every model stubbed (no calls leave the machine)."""
import json

import pytest


@pytest.fixture()
def stubs(client, monkeypatch):
    import service.practice as practice
    state = {"p": 0.95, "llm": 0, "verdict": "wrong", "meaning": "wrong", "look": 0, "fits": set(), "spawned": [], "fix_p": 0.9}

    def fake_model(system, user, env, purpose="generate", primary=None):
        def log(raw):  # as the real call logs it: this thread's row + the shared log
            practice.G._LAST.row = (purpose, "stub", 500, 100, 900, 0.00007, None, raw, "p1")
            practice.G.CALL_LOG.append(practice.G._LAST.row)
            return raw, "stub"

        if purpose == "meaning":  # D78: its own input ("Word: …"), verdict right | close | wrong
            state["llm"] += 1
            return log(json.dumps({"verdict": state["meaning"], "reason": "r"}))
        word = user.split("Target word: ", 1)[1].split(" —", 1)[0]
        if purpose == "lookalikes":
            state["look"] += 1
            word = word.split(" (")[0]  # "Target word: bolster (verb) — …"
            return log(json.dumps({"lookalikes": [c + word[1:] for c in "qzkjv"]}))  # look alike, not forms
        if purpose == "fill-sentence":
            return log(json.dumps({"sentence": f"The new plan will {word} the team's confidence this year.",
                                   "answer": word}))
        state["llm"] += 1
        raw = json.dumps({"verdict": state["verdict"], "reason": "r", "fix": "f " + word.split("\n")[0]})  # D82: keeps the word
        return log(raw)

    monkeypatch.setattr(practice.G, "call_model", fake_model)
    def fake_jev(w, d, s):
        p = (0.9 if w in state["fits"] else 0.01) if d == "g" else state["p"]  # "g": a lookalike's gloss
        if s.startswith("f "):  # the stub judge's fix (D83: Jev checks it)
            if state["fix_p"] is None:
                raise RuntimeError("Jev down")
            p = state["fix_p"]
        return p, ("judge-jev", "jev-1.13.0", 300, 0, 200, 0.0000126, None, json.dumps({"natural": p}), "q1")
    monkeypatch.setattr(practice.typesafe, "p_natural", fake_jev)
    monkeypatch.setattr(practice.typesafe, "p_right", lambda w, m, a: (
        state["p"], ("meaning-jev", "jev-1.13.0", 300, 0, 200, 0.0000126, None, json.dumps({"right": state["p"]}), "q2")))
    monkeypatch.setattr(practice.lookalikes, "dictionary_pos", lambda w: {"verb", "noun", "adj"})
    monkeypatch.setattr(practice.lookalikes, "gloss", lambda w, pos: "g")
    monkeypatch.setattr(practice.lookalikes.typesafe, "p_natural", fake_jev)
    monkeypatch.setattr(practice, "spawn", lambda fn, *a: state["spawned"].append((fn, a)))  # run on demand
    return state


def answer(r) -> dict:
    """An answer's reply without the points it carries (D76; tests/test_points.py checks those)."""
    out = r.json() if hasattr(r, "json") else r
    assert "points" in out
    return {k: v for k, v in out.items() if k != "points"}


def today(client):
    r = client.get("/v1/practice/today")
    assert r.status_code == 200
    return r.json()


def test_set_is_built_once_per_day_with_answers_hidden(client, stubs):
    s = today(client)
    assert len(s["items"]) == 5 and {i["part"] for i in s["items"]} == {"today"}
    learning = sum(w["status"] == "learning" for w in client.get("/v1/words").json()["words"])
    assert s["remaining"] == {"today": learning - 5, "ahead": 0}  # every word is new: all in today's set
    assert all(i["fill"] and "_____" in i["fill"]["text"] and "answer" not in i["fill"] for i in s["items"])
    assert all(i["fill"]["letters"] == len(i["word"]) for i in s["items"])  # D65: the gap's letter count only
    assert today(client)["items"] == s["items"]  # same set on the second open


def test_fill_retries_until_right_without_revealing_the_word(client, stubs):
    item = today(client)["items"][0]
    wrong = client.post("/v1/practice/fill", json={"word_id": item["word_id"], "answer": "Zzz"}).json()
    assert answer(wrong) == {"correct": False, "answer": "zzz", "meaning": "g"}  # its own meaning, not the word
    after = today(client)["items"][0]
    assert "answer" not in after["fill"] and "fill" not in after["attempts"]  # not done, not revealed
    assert after["fill"]["wrong"] == [{"answer": "zzz", "meaning": "g"}]
    ok = client.post("/v1/practice/fill", json={"word_id": item["word_id"], "answer": item["word"].upper()}).json()
    assert ok["correct"] is True
    done = today(client)["items"][0]
    assert done["fill"]["answer"] and done["attempts"]["fill"]["correct"] == 0  # solved, but not first time


def test_fill_judged_on_the_first_try(client, stubs):
    from service.practice import add_days
    s = today(client)
    late, first = s["items"][0], s["items"][1]
    client.post("/v1/practice/fill", json={"word_id": late["word_id"], "answer": "nope"})
    client.post("/v1/practice/fill", json={"word_id": late["word_id"], "answer": late["word"]})
    client.post("/v1/practice/hint", json={"word_id": first["word_id"]})  # a hint isn't a try
    client.post("/v1/practice/fill", json={"word_id": first["word_id"], "answer": first["word"]})
    rows = boxes([late["word_id"], first["word_id"]])
    assert rows[late["word_id"]] == (0, add_days(s["day"], 1))
    assert rows[first["word_id"]] == (1, add_days(s["day"], 3))


def test_any_form_of_the_word_counts(client, stubs, monkeypatch):
    import service.practice as practice
    item = today(client)["items"][0]
    monkeypatch.setattr(practice.dictionary, "lemma", lambda w: item["word"] if w == item["word"] + "ed" else w)
    r = client.post("/v1/practice/fill", json={"word_id": item["word_id"], "answer": item["word"] + "ed"}).json()
    assert r["correct"] is True and r["note"]


def test_confident_jev_gives_natural_without_an_llm_call(client, stubs):
    item = today(client)["items"][0]
    r = client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": f"They {item['word']} it well."})
    out = answer(r)
    assert {k: out[k] for k in ("kind", "verdict", "reason", "fix")} == {"kind": "write", "verdict": "natural",
                                                                        "reason": None, "fix": None}
    assert out["meanings"] and stubs["llm"] == 0


def test_unsure_jev_hands_the_sentence_to_the_llm(client, stubs):
    stubs["p"] = 0.4
    item = today(client)["items"][0]
    r = client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": f"They {item['word']} it badly."})
    assert {k: answer(r)[k] for k in ("verdict", "reason", "fix")} == {"verdict": "wrong", "reason": "r", "fix": "f " + item["word"]}
    assert stubs["llm"] == 1


def test_a_judged_sentence_keeps_the_whole_record(client, stubs):
    import service.db as db
    stubs["p"] = 0.4
    item = today(client)["items"][0]
    sentence = f"They {item['word']} it badly."
    client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": sentence})
    con = db.connect()
    a = con.execute("SELECT * FROM practice_attempts WHERE kind='write' ORDER BY id DESC LIMIT 1").fetchone()
    calls = con.execute("SELECT purpose, response, prompt_sha FROM calls WHERE attempt_id=? ORDER BY id", (a["id"],)).fetchall()
    con.close()
    assert (a["answer"], a["verdict"], a["p_natural"], a["judged_by"]) == (sentence, "wrong", 0.4, "llm")
    assert [c["purpose"] for c in calls] == ["judge-jev", "feedback", "fix-jev"]
    assert json.loads(calls[0]["response"]) == {"natural": 0.4} and calls[0]["prompt_sha"] == "q1"
    assert '"verdict": "wrong"' in calls[1]["response"]


def test_hint_shows_the_word_among_lookalikes_that_dont_fit(client, stubs):
    import service.db as db
    s = today(client)
    assert stubs["look"] == len(s["items"])  # written once per lemma during prep
    item = s["items"][0]
    w = item["word"]
    stubs["fits"] = {"q" + w[1:]}  # Jev says this one reads naturally in the blank: dropped
    opts = client.post("/v1/practice/hint", json={"word_id": item["word_id"]}).json()["options"]
    assert sorted(opts) == sorted([w, "z" + w[1:], "k" + w[1:], "j" + w[1:]])
    assert client.post("/v1/practice/hint", json={"word_id": item["word_id"]}).json()["options"] == opts  # same, free
    assert today(client)["items"][0]["fill"]["hint"] == opts
    r = client.post("/v1/practice/fill", json={"word_id": item["word_id"], "answer": w}).json()
    assert r["correct"] is True  # a pill counts exactly like typing it
    con = db.connect()
    a = con.execute("SELECT hint FROM practice_attempts WHERE kind='fill' ORDER BY id DESC LIMIT 1").fetchone()
    con.close()
    assert json.loads(a["hint"]) == opts


def test_lookalikes_are_shared_across_days_and_users(client, stubs):
    import service.db as db
    from service import lookalikes
    s = today(client)
    con = db.connect()
    calls = lookalikes.ensure(con, s["items"][0]["word"], "verb", "d", {})
    con.close()
    assert calls == [] and stubs["look"] == len(s["items"])  # already stored: no new call


def test_parallel_prep_records_each_call_once(client, stubs):
    import service.db as db
    today(client)  # five words prepared on four threads
    con = db.connect()
    rows = con.execute("SELECT purpose, count(*) FROM calls GROUP BY purpose").fetchall()
    con.close()
    assert dict(rows)["lookalikes"] == stubs["look"]


def test_after_a_hint_an_answer_without_the_word_is_refused(client, stubs):
    """D78: the hint shows the meaning, so explaining it no longer counts; nothing is recorded."""
    import service.db as db
    item = today(client)["items"][0]
    for hint in ("meaning", "note"):
        r = client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": "to make stronger", "hint": hint})
        assert r.status_code == 422 and item["word"] in r.json()["detail"]
    r = client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": f"{item['word']} means to support",
                                                "hint": "meaning"})
    assert r.status_code == 422                                       # a definition is still an explanation
    con = db.connect()
    assert con.execute("SELECT COUNT(*) FROM practice_attempts").fetchone()[0] == 0
    con.close()


def test_schedule_up_a_box_on_clean_pass_back_to_tomorrow_on_a_miss(client, stubs):
    import service.db as db
    s = today(client)
    good, bad = s["items"][0], s["items"][1]
    client.post("/v1/practice/fill", json={"word_id": good["word_id"], "answer": good["word"]})
    client.post("/v1/practice/write", json={"word_id": good["word_id"], "answer": f"We {good['word']} it."})
    client.post("/v1/practice/fill", json={"word_id": bad["word_id"], "answer": "nope"})
    con = db.connect()
    rows = {r["id"]: dict(r) for r in con.execute("SELECT id, box, due_day FROM words WHERE id IN (?,?)",
                                                  (good["word_id"], bad["word_id"]))}
    from service.practice import add_days
    assert rows[good["word_id"]]["box"] == 1 and rows[good["word_id"]]["due_day"] == add_days(s["day"], 3)
    assert rows[bad["word_id"]]["box"] == 0 and rows[bad["word_id"]]["due_day"] == add_days(s["day"], 1)
    con.close()


def boxes(ids):
    import service.db as db
    con = db.connect()
    rows = {r["id"]: (r["box"], r["due_day"]) for r in con.execute(
        f"SELECT id, box, due_day FROM words WHERE id IN ({','.join('?' * len(ids))})", ids)}
    con.close()
    return rows


def test_either_exercise_alone_moves_a_word_and_both_count_once(client, stubs):
    from service.practice import add_days
    s = today(client)
    fill_only, write_only, both, slip = (i["word_id"] for i in s["items"][:4])
    words = {i["word_id"]: i["word"] for i in s["items"]}
    client.post("/v1/practice/fill", json={"word_id": fill_only, "answer": words[fill_only]})
    client.post("/v1/practice/write", json={"word_id": write_only, "answer": f"We {words[write_only]} it."})
    client.post("/v1/practice/fill", json={"word_id": both, "answer": words[both]})
    client.post("/v1/practice/write", json={"word_id": both, "answer": f"We {words[both]} it."})
    client.post("/v1/practice/write", json={"word_id": slip, "answer": f"We {words[slip]} it."})
    client.post("/v1/practice/fill", json={"word_id": slip, "answer": "nope"})  # a miss after a clean pass
    rows = boxes([fill_only, write_only, both, slip])
    for w in (fill_only, write_only, both):
        assert rows[w] == (1, add_days(s["day"], 3))
    assert rows[slip] == (0, add_days(s["day"], 1))


def test_could_be_better_holds_the_gap(client, stubs):
    from service.practice import add_days
    stubs["p"], stubs["verdict"] = 0.4, "could-be-better"
    item = today(client)["items"][0]
    client.post("/v1/practice/fill", json={"word_id": item["word_id"], "answer": item["word"]})
    client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": f"We {item['word']} it."})
    assert boxes([item["word_id"]])[item["word_id"]] == (0, add_days(today(client)["day"], 1))


def test_retained_words_leave_practice(client, stubs):
    import service.db as db
    import service.practice as practice
    me = client.get("/v1/me").json()
    con = db.connect()
    first = practice.queue(con, me["user_id"], me["day"])[0]
    client.patch(f"/v1/words/{first['id']}", json={"status": "retained"})
    assert first["id"] not in [w["id"] for w in practice.queue(con, me["user_id"], me["day"])]
    con.close()


def test_the_note_shows_live_and_never_reaches_a_model(client, stubs, monkeypatch):
    import service.practice as practice
    secret = "MY-PRIVATE-NOTE"
    for w in client.get("/v1/words").json()["words"]:
        client.patch(f"/v1/words/{w['id']}", json={"note": f"{secret} {w['word']}"})
    seen = []  # every prompt any model or Jev gets
    model, jev = practice.G.call_model, practice.typesafe.p_natural
    def spy_model(system, user, env, **kw):
        seen.append(system + user); return model(system, user, env, **kw)
    def spy_jev(w, d, s):
        seen.append(w + d + s); return jev(w, d, s)
    monkeypatch.setattr(practice.G, "call_model", spy_model)
    monkeypatch.setattr(practice.typesafe, "p_natural", spy_jev)
    monkeypatch.setattr(practice.lookalikes.typesafe, "p_natural", spy_jev)
    stubs["p"] = 0.4  # the sentence goes on to the LLM too
    item = today(client)["items"][0]
    assert item["note"] == f"{secret} {item['word']}"
    client.post(f"/v1/practice/hint", json={"word_id": item["word_id"]})
    client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": f"They {item['word']} it badly."})
    assert seen and not any(secret in p for p in seen)
    client.patch(f"/v1/words/{item['word_id']}", json={"note": "changed today"})
    assert today(client)["items"][0]["note"] == "changed today"  # not frozen in the day's set


# ---------------------------------------------------------------- D60/D66: one list, rounds, the sentence bank

def set_due(days: dict):
    """{word_id: due_day or None} straight into the words table."""
    import service.db as db
    con = db.connect()
    for wid, due in days.items():
        con.execute("UPDATE words SET due_day=?, box=? WHERE id=?", (due, 0 if due is None else 2, wid))
    con.commit(); con.close()


def test_one_list_due_then_new_then_the_rest_soonest_first(client, stubs):
    import service.db as db
    from service.practice import add_days, queue
    me = client.get("/v1/me").json()
    day = me["day"]
    ids = [w["id"] for w in client.get("/v1/words").json()["words"] if w["status"] == "learning"]
    set_due({wid: add_days(day, 9) for wid in ids})  # everything ahead…
    a, b, c, d, e = ids[:5]
    set_due({a: add_days(day, -1), b: add_days(day, -4), c: None, d: add_days(day, 2), e: day})
    con = db.connect()
    q = queue(con, me["user_id"], day)
    assert [w["id"] for w in q][:5] == [b, a, e, c, d]  # most overdue first, then new, then soonest due
    assert [w["part"] for w in q][:5] == ["today"] * 4 + ["ahead"] and len(q) == len(ids)  # every word, D66
    con.close()


def test_rounds_add_the_next_words_of_the_list(client, stubs):
    left = sum(today(client)["remaining"].values())
    r = client.post("/v1/practice/round", json={}).json()
    assert len(r["items"]) == 10 and sum(r["remaining"].values()) == left - 5
    assert len({i["word_id"] for i in r["items"]}) == 10  # no word twice in a day
    assert all(i["rounds"] == {} for i in r["items"])  # app builds before D79: no exercise claims them
    assert client.post("/v1/practice/round", json={"part": "today"}).status_code == 200  # app builds before D66
    assert client.post("/v1/practice/round", json={"exercise": "bogus"}).status_code == 422
    assert client.post("/v1/practice/round", json={"part": "bogus"}).status_code == 422


def test_rounds_run_past_the_due_words_into_the_rest(client, stubs):
    """D66: no limit — 2 due words, then the not-yet-due ones come in the same rounds, no gate."""
    from service.practice import add_days
    day = client.get("/v1/me").json()["day"]
    ids = [w["id"] for w in client.get("/v1/words").json()["words"] if w["status"] == "learning"]
    set_due({wid: add_days(day, 5) for wid in ids})
    set_due({ids[0]: day, ids[1]: add_days(day, -2)})
    s = today(client)
    assert [i["part"] for i in s["items"]] == ["today", "today", "ahead", "ahead", "ahead"]
    s = client.post("/v1/practice/round", json={}).json()
    assert len(s["items"]) == 10 and sum(s["remaining"].values()) == len(ids) - 10


# ---------------------------------------------------------------- D79: each exercise claims its own rounds

def claim(client, exercise):
    r = client.post("/v1/practice/round", json={"exercise": exercise})
    assert r.status_code == 200
    return r.json()


def mine(s, exercise, n=None):
    """The word ids this exercise has claimed (in its round n), in set order."""
    return [i["word_id"] for i in s["items"] if exercise in i["rounds"] and (n is None or i["rounds"][exercise] == n)]


def test_each_exercise_starts_on_words_no_exercise_has_had(client, stubs):
    first = [i["word_id"] for i in today(client)["items"]]
    s = claim(client, "write")
    assert mine(s, "write") == first and len(s["items"]) == 5  # round one, prepared on the first open
    s = claim(client, "fill")
    assert len(mine(s, "fill")) == 5 and not set(mine(s, "fill")) & set(first) and len(s["items"]) == 10
    s = claim(client, "hangman")
    assert len(mine(s, "hangman")) == 5 and len(s["items"]) == 15
    assert not set(mine(s, "hangman")) & (set(mine(s, "write")) | set(mine(s, "fill")))
    for wid in first:  # write's round done: its next one is new words again, numbered 2
        word = next(i["word"] for i in s["items"] if i["word_id"] == wid)
        client.post("/v1/practice/write", json={"word_id": wid, "answer": f"We {word} it."})
    s = claim(client, "write")
    assert len(mine(s, "write", 2)) == 5 and len(s["items"]) == 20
    assert not set(mine(s, "write", 2)) & {i["word_id"] for i in s["items"][:15]}


def test_a_round_asked_for_twice_is_claimed_once(client, stubs):
    today(client)
    once = claim(client, "hangman")
    twice = claim(client, "hangman")
    assert mine(twice, "hangman") == mine(once, "hangman") and len(twice["items"]) == 5
    assert {i["rounds"]["hangman"] for i in twice["items"]} == {1}


def test_a_half_done_rounds_words_stay_with_their_exercise(client, stubs):
    """Founder 2026-11-30: claimed = had, answered or not, so leaving mid-round doesn't hand its words on."""
    s = today(client)
    claim(client, "write")
    for i in s["items"][:2]:
        client.post("/v1/practice/write", json={"word_id": i["word_id"], "answer": f"We {i['word']} it."})
    s = claim(client, "fill")
    assert not set(mine(s, "fill")) & set(mine(s, "write"))


def test_when_fresh_words_run_out_exercises_share_them_in_priority_order(client, stubs):
    """7 learning words: write takes A–E; fill takes F, G, then A, B, C; hangman gets A–E."""
    import service.db as db
    ids = [w["id"] for w in client.get("/v1/words").json()["words"] if w["status"] == "learning"]
    con = db.connect()
    con.execute(f"UPDATE words SET status='retained' WHERE id IN ({','.join('?' * len(ids[7:]))})", ids[7:])
    con.commit(); con.close()
    a_to_e = [i["word_id"] for i in today(client)["items"]]
    s = claim(client, "write")
    s = claim(client, "fill")
    f_g = [i["word_id"] for i in s["items"][5:]]
    assert len(f_g) == 2 and mine(s, "fill") == a_to_e[:3] + f_g
    s = claim(client, "hangman")
    assert mine(s, "hangman") == a_to_e and s["remaining"] == {"today": 0, "ahead": 0}


def test_fill_in_skips_words_without_a_sentence(client, stubs):
    import service.db as db
    today(client)
    con = db.connect()
    items = json.loads(con.execute("SELECT items FROM practice_sets").fetchone()["items"])
    items[0]["fill"] = None  # every sentence for it was rejected (D66)
    con.execute("UPDATE practice_sets SET items=?", (json.dumps(items),)); con.commit(); con.close()
    s = claim(client, "fill")
    assert items[0]["word_id"] not in mine(s, "fill") and len(mine(s, "fill")) == 5
    s = claim(client, "write")
    assert items[0]["word_id"] in mine(s, "write")  # still fresh for the others


def test_a_word_saved_mid_day_joins_todays_set(client, stubs):
    left = sum(today(client)["remaining"].values())
    client.post("/v1/words", json={"word": "perspicacious", "definition": "Having keen insight."})
    assert sum(today(client)["remaining"].values()) == left + 1


def test_a_word_not_yet_due_never_moves_up_but_a_miss_brings_it_back(client, stubs):
    from service.practice import add_days
    day = client.get("/v1/me").json()["day"]
    ids = [w["id"] for w in client.get("/v1/words").json()["words"] if w["status"] == "learning"]
    set_due({wid: add_days(day, 5) for wid in ids})  # nothing due, nothing new
    s = today(client)  # nothing due: the first round is simply the next words of the list (D66)
    assert len(s["items"]) == 5 and {i["part"] for i in s["items"]} == {"ahead"}
    assert s["remaining"] == {"today": 0, "ahead": len(ids) - 5}
    right, wrote, missed = s["items"][:3]
    client.post("/v1/practice/fill", json={"word_id": right["word_id"], "answer": right["word"]})
    client.post("/v1/practice/write", json={"word_id": wrote["word_id"], "answer": f"We {wrote['word']} it."})
    client.post("/v1/practice/fill", json={"word_id": missed["word_id"], "answer": "nope"})
    rows = boxes([right["word_id"], wrote["word_id"], missed["word_id"]])
    assert rows[right["word_id"]] == (2, add_days(day, 5)) and rows[wrote["word_id"]] == (2, add_days(day, 5))
    assert rows[missed["word_id"]] == (0, add_days(day, 1))


def bank(word):
    import service.db as db
    con = db.connect()
    n = con.execute("SELECT COUNT(*) FROM practice_sentences WHERE word=?", (word,)).fetchone()[0]
    con.close()
    return n


def test_the_bank_serves_unseen_sentences_and_writes_only_when_all_are_seen(client, stubs):
    import service.db as db
    import service.practice as practice
    me = client.get("/v1/me").json()["user_id"]
    con = db.connect()
    other = db.upsert_user(con, "other", "o@x")[0]["id"]; con.commit()
    first, _ = practice.model_sentence(con, me, "bolster", "to support", {})
    assert bank("bolster") == 1
    again, _ = practice.model_sentence(con, me, "bolster", "to support", {})
    assert again["sentence_id"] == first["sentence_id"] and bank("bolster") == 1  # not answered: still unseen
    con.execute("INSERT INTO sentence_views VALUES (?, ?, '2026-10-01')", (me, first["sentence_id"])); con.commit()
    fresh, _ = practice.model_sentence(con, me, "bolster", "to support", {})
    assert fresh["sentence_id"] != first["sentence_id"] and bank("bolster") == 2  # all seen → one new one
    theirs, _ = practice.model_sentence(con, other, "bolster", "to support", {})
    assert theirs["sentence_id"] == first["sentence_id"] and bank("bolster") == 2  # shared: no write for them
    con.close()


def test_answering_a_fill_in_marks_its_sentence_seen(client, stubs):
    import service.db as db
    item = today(client)["items"][0]
    client.post("/v1/practice/fill", json={"word_id": item["word_id"], "answer": "nope"})
    client.post("/v1/practice/fill", json={"word_id": item["word_id"], "answer": item["word"]})
    con = db.connect()
    seen = con.execute("SELECT COUNT(*) FROM sentence_views").fetchone()[0]
    con.close()
    assert seen == 1 and "sentence_id" not in item["fill"]  # once, however many tries; the id stays server-side


def test_the_next_round_is_written_in_the_background(client, stubs):
    import service.db as db
    today(client)
    con = db.connect()
    written = lambda: con.execute("SELECT COUNT(*) FROM practice_sentences").fetchone()[0]
    assert written() == 5
    fn, args = stubs["spawned"].pop()
    fn(*args)  # the warm-up the server would run on a thread
    assert written() == 10
    client.post("/v1/practice/round", json={})
    assert written() == 10  # round two came straight from the bank
    con.close()


def test_a_deleted_word_leaves_todays_practice(client, stubs):
    first = today(client)["items"][0]
    client.delete(f"/v1/words/{first['word_id']}")
    assert first["word_id"] not in [i["word_id"] for i in today(client)["items"]]


def test_a_word_without_a_fill_in_gets_one_more_try_a_day(client, stubs, monkeypatch):
    """D66: a word whose sentences were all rejected is retried in the background on the next open, once."""
    import service.practice as practice
    real = practice.write_sentence
    monkeypatch.setattr(practice, "write_sentence", lambda *a: (None, []))  # every sentence rejected
    s = today(client)
    assert all(i["fill"] is None for i in s["items"])
    stubs["spawned"].clear()
    monkeypatch.setattr(practice, "write_sentence", real)
    today(client)
    refills = [(fn, a) for fn, a in stubs["spawned"] if fn is practice.refill]
    assert len(refills) == 1
    refills[0][0](*refills[0][1])
    s = today(client)
    assert all(i["fill"] and "_____" in i["fill"]["text"] for i in s["items"])
    stubs["spawned"].clear()
    monkeypatch.setattr(practice, "write_sentence", lambda *a: (None, []))
    today(client)
    assert not [fn for fn, _ in stubs["spawned"] if fn is practice.refill]  # nothing missing now


def test_the_judge_sees_every_meaning_of_the_word(client, stubs, monkeypatch):
    """D67: a sentence is right if ANY of the card's meanings fits, so the LLM judge gets them all."""
    import service.db as db
    import service.practice as practice
    item = today(client)["items"][0]
    con = db.connect()
    lex = con.execute("INSERT INTO lexicon (headword, source, created_at) VALUES (?, 'wiktionary', ?)",
                      (item["word"] + "-test", db.now())).lastrowid
    con.executemany("INSERT INTO senses (lexicon_id, ord, pos, gloss) VALUES (?,?,?,?)",
                    [(lex, 0, "adj", "Clumsy, awkward."), (lex, 1, "adj", "Unrefined, crude.")])
    con.execute("UPDATE words SET lexicon_id=? WHERE id=?", (lex, item["word_id"])); con.commit(); con.close()
    seen, real = [], practice.G.call_model
    monkeypatch.setattr(practice.G, "call_model", lambda s, u, *a, **k: (seen.append(u), real(s, u, *a, **k))[1])
    stubs["p"] = 0.1  # Jev unsure: the LLM judges
    client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": f"He was not {item['word']} at all."})
    assert "Meanings:\n1. (adj) Clumsy, awkward.\n2. (adj) Unrefined, crude.\n" in seen[-1]


def test_the_shown_sentence_is_polish_when_the_meaning_is_right():
    """D68: grammar never decides the verdict; a natural verdict shows the polished sentence, if it changed."""
    from service.practice import shown_fix
    s = "Exigency of his trauma called for an immediate medical assistance"
    polished = "The exigency of his trauma called for immediate medical assistance."
    assert shown_fix({"verdict": "natural", "polished": polished, "fix": None}, s) == polished
    assert shown_fix({"verdict": "natural", "polished": s + ".", "fix": None}, s) is None  # nothing changed
    assert shown_fix({"verdict": "wrong", "polished": polished, "fix": "usage fix"}, s) == "usage fix"
    assert shown_fix({"verdict": "could-be-better", "polished": polished, "fix": None}, s) == polished



def test_a_fix_must_keep_the_word():
    """D82: a fix that swaps the target word teaches nothing about it: one retry, then no fix at all."""
    from service.practice import word_fix
    s = "He abdicated the bus at the last stop."
    wrong = {"verdict": "wrong", "polished": s, "fix": "He abandoned the bus at the last stop."}
    asked = []
    retry = lambda: (asked.append(1), '{"fix": "He abdicated his seat on the bus at the last stop."}')[1]
    assert word_fix(wrong, s, "abdicate", retry) == "He abdicated his seat on the bus at the last stop."
    assert word_fix(wrong, s, "abdicate", lambda: '{"fix": "He left the bus."}') is None      # dropped again
    assert word_fix(wrong, s, "abdicate", lambda: "not json") is None                         # retry broke
    asked.clear()
    kept = {"verdict": "could-be-better", "polished": s, "fix": "He abdicated responsibility on the bus."}
    assert word_fix(kept, s, "abdicate", retry) == kept["fix"] and not asked                   # no retry needed
    natural = {"verdict": "natural", "polished": "The bus left.", "fix": None}
    assert word_fix(natural, s, "abdicate", retry) is None and not asked                      # polish only: dropped


def test_jev_checks_a_fix_before_it_is_shown(client, stubs):
    """D83: a "Try:" fix Jev scores below FIX_AT is hidden (verdict and reason stay); Jev down → shown unchecked."""
    stubs["p"] = 0.4
    item = today(client)["items"][0]
    send = lambda: answer(client.post("/v1/practice/write", json={"word_id": item["word_id"],
                                                                  "answer": f"They {item['word']} it badly."}))
    stubs["fix_p"] = 0.3
    out = send()
    assert (out["verdict"], out["reason"], out["fix"]) == ("wrong", "r", None)
    stubs["fix_p"] = None
    assert send()["fix"] == "f " + item["word"]

# ---------------------------------------------------------------- D69: hangman

def test_hangman_replays_the_guess_log():
    from service.practice import hangman_result
    assert hangman_result("gait", list("gait")) == {"won": True, "wrong": 0}
    assert hangman_result("gait", list("eagoti")) == {"won": True, "wrong": 2}       # e, o miss
    assert hangman_result("gait", list("aaaa")) == {"won": False, "wrong": 0}        # repeats don't count
    assert hangman_result("gait", list("bcdefhj")) == {"won": False, "wrong": 6}     # the 7th guess is past the end
    assert hangman_result("ad hoc", list("adhoc")) == {"won": True, "wrong": 0}      # the space is shown, not guessed


def test_a_lost_game_is_a_miss_and_a_won_game_moves_a_word_up(client, stubs):
    """D79 amends D69: a won game is a clean pass like the other exercises (it earns less XP instead)."""
    import service.db as db
    from service.practice import GAPS, add_days
    items = today(client)["items"]
    won, lost = items[0], items[1]
    before = boxes([won["word_id"], lost["word_id"]])
    r = client.post("/v1/practice/hangman", json={"word_id": won["word_id"], "guesses": list(dict.fromkeys(won["word"])),
                                                  "hint": True, "seconds": 31.5}).json()
    assert answer(r) == {"won": True, "wrong": 0, "word": won["word"]}
    r = client.post("/v1/practice/hangman", json={"word_id": lost["word_id"], "guesses": list("qxzjvkw")}).json()
    assert r["won"] is False
    day = client.get("/v1/me").json()["day"]
    after = boxes([won["word_id"], lost["word_id"]])
    up = before[won["word_id"]][0] + 1
    assert after[won["word_id"]] == (up, add_days(day, GAPS[up]))  # a win: up one box, like any clean pass
    assert after[lost["word_id"]] == (0, add_days(day, 1))          # a loss: top of tomorrow's list
    con = db.connect()
    games = con.execute("SELECT word, guesses, wrong, hint, won, seconds FROM hangman_games ORDER BY id").fetchall()
    con.close()
    assert tuple(games[0]) == (won["word"], json.dumps(list(dict.fromkeys(won["word"]))), 0, 1, 1, 31.5)
    s = {i["word_id"]: i for i in today(client)["items"]}
    assert s[won["word_id"]]["attempts"]["hangman"]["correct"] == 1 and s[lost["word_id"]]["attempts"]["hangman"]["correct"] == 0
    assert client.post("/v1/practice/hangman", json={"word_id": won["word_id"], "guesses": ["a"]}).status_code == 409


def test_a_words_new_sentences_rotate_through_settings(client, stubs, monkeypatch):
    """D73: each new bank sentence for a word is offered the next settings of the list."""
    import service.db as db
    import service.practice as practice
    me = client.get("/v1/me").json()["user_id"]
    sent, real = [], practice.G.call_model
    monkeypatch.setattr(practice.G, "call_model", lambda s, u, *a, **k: (sent.append(u), real(s, u, *a, **k))[1])
    con = db.connect()
    for _ in range(3):
        f, _ = practice.model_sentence(con, me, "bolster", "to support", {})
        con.execute("INSERT INTO sentence_views VALUES (?, ?, '2026-10-01')", (me, f["sentence_id"])); con.commit()
    topics = [r[0] for r in con.execute("SELECT topic FROM practice_sentences WHERE word='bolster' ORDER BY id")]
    con.close()
    offered = [practice.topics_for("bolster", n) for n in range(3)]
    assert topics == [" | ".join(o) for o in offered] and len({t for o in offered for t in o}) == 9  # no repeats
    assert all(f"\nSettings to choose from: {t}" in u for t, u in zip(topics, sent))
    assert len(practice.TOPICS) >= 20


# ---------------------------------------------------------------- D78: use it or explain it

def mean(client, item, answer="to make stronger", hint=None):
    return client.post("/v1/practice/write", json={"word_id": item["word_id"], "answer": answer, "hint": hint})


def test_code_tells_a_sentence_from_an_explanation():
    from service.practice import answer_kind
    assert answer_kind("They squandered the money.", "squander") == "write"
    assert answer_kind("Squandering money is a bad habit.", "squander") == "write"
    assert answer_kind("to waste money", "squander") == "meaning"
    assert answer_kind("when you spend it all on nothing", "squander") == "meaning"
    for definition in ("Squander means to waste", "To squander is to waste money.", "squander: waste",
                       "Squandering - wasting", "squander = waste", "squandered refers to wasting",
                       "To squander is when you waste it"):
        assert answer_kind(definition, "squander") == "meaning", definition


def test_confident_jev_says_right_and_the_meanings_come_back(client, stubs):
    item = today(client)["items"][0]
    out = answer(mean(client, item))
    assert out["kind"] == "meaning" and out["verdict"] == "right" and out["reason"] is None and out["fix"] is None
    assert out["meanings"] and stubs["llm"] == 0


def test_unsure_or_failing_jev_hands_the_meaning_to_the_llm(client, stubs, monkeypatch):
    import service.db as db
    import service.practice as practice
    a, b = today(client)["items"][:2]
    stubs["p"], stubs["meaning"] = 0.4, "close"
    assert answer(mean(client, a))["verdict"] == "close" and stubs["llm"] == 1
    con = db.connect()
    row = con.execute("SELECT * FROM practice_attempts WHERE kind='meaning'").fetchone()
    calls = [c["purpose"] for c in con.execute("SELECT purpose FROM calls WHERE attempt_id=? ORDER BY id", (row["id"],))]
    con.close()
    assert (row["answer"], row["verdict"], row["reason"], row["p_natural"], row["judged_by"], row["hint"]) == (
        "to make stronger", "close", "r", 0.4, "llm", None) and calls == ["meaning-jev", "meaning"]

    def down(*a):
        raise OSError("Jev down")
    monkeypatch.setattr(practice.typesafe, "p_right", down)
    assert answer(mean(client, b))["verdict"] == "close" and stubs["llm"] == 2


def test_an_answer_not_in_english_or_empty_is_refused_and_not_recorded(client, stubs):
    import service.db as db
    item = today(client)["items"][0]
    assert mean(client, item, "укреплять, поддерживать").status_code == 422
    assert mean(client, item, "   ").status_code == 422
    assert mean(client, item, "to strengthen, as in a café").status_code == 200   # Latin accents are fine
    con = db.connect()
    assert con.execute("SELECT COUNT(*) FROM practice_attempts WHERE kind='meaning'").fetchone()[0] == 1
    con.close()


def test_an_explanation_moves_the_word_like_a_sentence(client, stubs):
    """Right → up a box; close → same box (like "could be better"); wrong → box 0, tomorrow."""
    from service.practice import add_days
    s = today(client)
    wrong, right, close = s["items"][:3]
    before = boxes([right["word_id"], close["word_id"]])
    stubs["p"], stubs["meaning"] = 0.4, "wrong"
    mean(client, wrong)
    stubs["p"] = 0.95
    mean(client, right)
    stubs["p"], stubs["meaning"] = 0.4, "close"
    mean(client, close)
    after = boxes([wrong["word_id"], right["word_id"], close["word_id"]])
    assert after[wrong["word_id"]] == (0, add_days(s["day"], 1))
    assert after[right["word_id"]][0] == before[right["word_id"]][0] + 1
    assert after[close["word_id"]][0] == before[close["word_id"]][0]


def test_a_sentence_after_a_hint_records_which_hint(client, stubs):
    import service.db as db
    item = today(client)["items"][0]
    out = answer(mean(client, item, f"They {item['word']} it well.", hint="note"))
    assert out["kind"] == "write" and out["verdict"] == "natural"
    con = db.connect()
    assert con.execute("SELECT hint FROM practice_attempts WHERE kind='write'").fetchone()[0] == '"note"'
    con.close()
