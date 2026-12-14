"""Points (D76, D101): the XP table per exercise, XP only for each exercise's first 5 words a day (no reads, no daily
bonus), perfect days, and the summary (today, best day, week, all-time) worked out from the logs."""
from datetime import datetime, timedelta, timezone

from test_practice import stubs, today  # noqa: F401  (pytest fixture + helper)
from test_stats import ev, piece


def pts(client) -> dict:
    return client.get("/v1/points").json()


# ---------------------------------------------------------------- the table

def test_fill_in_scores_the_first_try_and_the_hint():
    from service.points import fill_xp
    right, wrong = {"correct": 1, "hint": None}, {"correct": 0, "hint": None}
    hinted = {"correct": 1, "hint": '["a"]'}
    assert fill_xp([right]) == 12
    assert fill_xp([hinted]) == 7
    assert fill_xp([wrong, right]) == 5
    assert fill_xp([wrong, wrong, wrong, right]) == 5               # one miss costs the same as three
    assert fill_xp([wrong, hinted]) == 3
    assert fill_xp([wrong]) is None                                  # not solved yet: nothing


def test_sentence_and_hangman_scores():
    from service.points import hangman_xp, write_xp
    verdicts = ("natural", "could-be-better", "wrong")
    assert [write_xp({"kind": "write", "verdict": v, "hint": None}) for v in verdicts] == [15, 9, 2]
    assert [write_xp({"kind": "write", "verdict": v, "hint": '"meaning"'}) for v in verdicts] == [10, 6, 2]
    assert [write_xp({"kind": "write", "verdict": v, "hint": '"note"'}) for v in verdicts] == [10, 6, 2]
    assert hangman_xp({"won": 1, "wrong": 0, "hint": 0}) == 6
    assert hangman_xp({"won": 1, "wrong": 3, "hint": 0}) == 3
    assert hangman_xp({"won": 1, "wrong": 3, "hint": 1}) == 1
    assert hangman_xp({"won": 1, "wrong": 5, "hint": 1}) == 0        # never below 0
    assert hangman_xp({"won": 0, "wrong": 6, "hint": 0}) == 0


def test_an_explanation_scores_less_than_a_sentence_without_a_hint():
    """D78: pay for what the answer proves: a no-hint sentence shows recall + use, an explanation recall only."""
    from service.points import write_xp
    assert [write_xp({"kind": "meaning", "verdict": v, "hint": None}) for v in ("right", "close", "wrong")] == [10, 6, 2]


def test_use_it_or_explain_it_earns_once_per_word_per_day(client, stubs):
    a = today(client)["items"][0]
    client.post("/v1/practice/write", json={"word_id": a["word_id"], "answer": "to make stronger"})
    r = client.post("/v1/practice/write", json={"word_id": a["word_id"], "answer": f"They {a['word']} it."}).json()
    assert r["points"]["today"] == 10           # the explanation; the sentence after it: 0


def test_past_the_fifth_word_an_exercise_pays_nothing():
    """D101: an exercise's first 5 words a day are the goal's share; from the 6th, free practice."""
    from service.points import PERFECT_DAY, capped
    assert capped([12] * 7) == [12] * 5 + [0, 0]
    assert PERFECT_DAY == 5 * (12 + 6 + 15) == 165


# ---------------------------------------------------------------- through the service

def test_answers_carry_the_days_points_with_no_daily_bonus(client, stubs):
    assert pts(client)["today"] == 0
    a, b = today(client)["items"][:2]
    r = client.post("/v1/practice/fill", json={"word_id": a["word_id"], "answer": a["word"]}).json()
    assert r["points"]["today"] == 12                                # a clean fill-in, nothing for the day's first
    r = client.post("/v1/practice/write", json={"word_id": b["word_id"], "answer": f"They {b['word']} it."}).json()
    assert r["points"]["today"] == 12 + 15
    assert pts(client) == r["points"]


def test_a_resent_answer_adds_nothing(client, stubs):
    a, b = today(client)["items"][:2]
    for _ in range(2):  # a lost reply, sent again
        client.post("/v1/practice/fill", json={"word_id": a["word_id"], "answer": a["word"]})
        client.post("/v1/practice/write", json={"word_id": b["word_id"], "answer": f"They {b['word']} it."})
    assert pts(client)["today"] == 12 + 15


def test_a_wrong_fill_in_scores_only_once_solved(client, stubs):
    a = today(client)["items"][0]
    r = client.post("/v1/practice/fill", json={"word_id": a["word_id"], "answer": "nope"}).json()
    assert r["points"]["today"] == 0                                 # answered, not yet solved
    r = client.post("/v1/practice/fill", json={"word_id": a["word_id"], "answer": a["word"]}).json()
    assert r["points"]["today"] == 5


def test_the_sixth_word_of_an_exercise_is_free_practice(client, stubs):
    items = today(client)["items"] + client.post("/v1/practice/round", json={}).json()["items"][5:]
    for i in items[:6]:
        client.post("/v1/practice/fill", json={"word_id": i["word_id"], "answer": i["word"]})
    assert pts(client)["today"] == 5 * 12                            # the 6th: 0
    client.post("/v1/practice/write", json={"word_id": items[0]["word_id"], "answer": f"They {items[0]['word']} it."})
    assert pts(client)["today"] == 5 * 12 + 15                       # each exercise has its own five


def test_a_read_earns_nothing(client):
    pid = piece(client)
    client.post("/v1/events", json={"events": [ev("open", surface="reader", piece_id=pid)]})
    assert pts(client)["today"] == 0 and pts(client)["best"] is None  # it still counts for the streak (test_stats)


def test_a_perfect_day_is_every_answer_at_the_top(client, stubs):
    items = today(client)["items"][:5]
    for i in items:
        client.post("/v1/practice/fill", json={"word_id": i["word_id"], "answer": i["word"]})
        client.post("/v1/practice/write", json={"word_id": i["word_id"], "answer": f"They {i['word']} it."})
    assert pts(client)["perfect"] is False                           # hangman still to do
    for i in items[:4]:
        client.post("/v1/practice/hangman", json={"word_id": i["word_id"], "guesses": list(dict.fromkeys(i["word"]))})
    last = items[4]
    client.post("/v1/practice/hangman", json={"word_id": last["word_id"], "guesses": ["q"] + list(dict.fromkeys(last["word"]))})
    p = pts(client)
    assert p["today"] == 164 and p["perfect"] is False and p["perfect_days"] == 0   # one wrong letter: not perfect


def test_five_of_each_at_the_top_is_a_perfect_day(client, stubs):
    for i in today(client)["items"][:5]:
        client.post("/v1/practice/fill", json={"word_id": i["word_id"], "answer": i["word"]})
        client.post("/v1/practice/write", json={"word_id": i["word_id"], "answer": f"They {i['word']} it."})
        client.post("/v1/practice/hangman", json={"word_id": i["word_id"], "guesses": list(dict.fromkeys(i["word"]))})
    p = pts(client)
    assert (p["today"], p["perfect"], p["perfect_days"]) == (165, True, 1)
    assert p["best"]["xp"] == 165


def test_no_activity_no_points(client):
    assert pts(client) == {"day": pts(client)["day"], "today": 0, "best": None, "week": 0, "total": 0,
                           "perfect": False, "perfect_days": 0}
