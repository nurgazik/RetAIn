"""Points (D76, D101): XP, a score that only goes up and is never spent (a currency comes later, as its own ledger).
XP is earned only inside the daily goal, 5 of each exercise (D101): each exercise's first 5 words a day; past them is
free practice. Reads and the day's first activity earn nothing (they still count for the streak, D74). Worked out from
the answers and hangman games when asked, like every stat (D74): nothing is stored, so changing a number below
rescores all history. See docs/points-research.md."""
from collections import defaultdict
from datetime import date, timedelta

XP = {   # placeholder numbers (D76): change here, history follows
    # "Use it or explain it" (D78): pay for what the answer proves. A sentence with no hint proves recall + use;
    # an explanation proves recall; a sentence after a hint (the meaning was shown) proves use.
    "write": {"natural": 15, "could-be-better": 9, "wrong": 2},       # a wrong answer still earns a little
    "meaning": {"right": 10, "close": 6, "wrong": 2},
    "write-hinted": {"natural": 10, "could-be-better": 6, "wrong": 2},
    "fill": {"clean": 12, "hint": 7, "wrong": 5, "both": 3},      # judged on the first try; one miss = three
    "hangman": {"won": 6, "per_wrong": 1, "hint": 2},             # never below 0; a lost game is 0
}
FULL_WORDS = 5   # per exercise per day: the daily goal's share (D101); from the 6th word, free practice (0 XP)
# A perfect day (D101): every one of the goal's answers at its exercise's top score.
PERFECT_DAY = FULL_WORDS * (XP["fill"]["clean"] + XP["hangman"]["won"] + XP["write"]["natural"])


def fill_xp(tries: list) -> int | None:
    """One word's fill-in tries on one day, in order → its XP; None until it's solved (D58: retries until right)."""
    if not any(t["correct"] for t in tries):
        return None
    wrong, hinted = not tries[0]["correct"], any(t["hint"] for t in tries)
    return XP["fill"]["both" if wrong and hinted else "wrong" if wrong else "hint" if hinted else "clean"]


def write_xp(first: dict) -> int:
    """A word's first "Use it or explain it" answer of the day (the one the schedule judges): a sentence
    (kind "write") or an explanation (kind "meaning", only possible before a hint)."""
    table = "meaning" if first["kind"] == "meaning" else "write-hinted" if first["hint"] else "write"
    return XP[table].get(first["verdict"], 0)


def hangman_xp(game: dict) -> int:
    if not game["won"]:
        return 0
    h = XP["hangman"]
    return max(0, h["won"] - h["per_wrong"] * game["wrong"] - h["hint"] * bool(game["hint"]))


def capped(xps: list) -> list:
    """An exercise's words on one day, in the order they were first tried → XP: the first FULL_WORDS pay, the rest 0."""
    return [x if n < FULL_WORDS else 0 for n, x in enumerate(xps)]


def by_day(con, user_id: str) -> dict:
    """{day: XP} for every day the user earned any."""
    done = defaultdict(list)                 # (day, exercise) → [(order, xp)]
    fills, firsts = defaultdict(list), {}
    for a in con.execute("SELECT id, word_id, day, kind, correct, verdict, hint FROM practice_attempts "
                         "WHERE user_id=? AND kind IN ('fill', 'write', 'meaning') ORDER BY id", (user_id,)):
        if a["kind"] == "fill":
            fills[(a["day"], a["word_id"])].append(a)
        else:
            firsts.setdefault((a["day"], a["word_id"]), a)   # one card (D78): each word scores once a day, its first answer
    for (day, _), tries in fills.items():
        if (x := fill_xp(tries)) is not None:
            done[(day, "fill")].append((tries[0]["id"], x))
    for (day, _), a in firsts.items():
        done[(day, "write")].append((a["id"], write_xp(a)))
    games = {}
    for g in con.execute("SELECT id, word_id, day, wrong, hint, won FROM hangman_games WHERE user_id=? ORDER BY id",
                         (user_id,)):
        games.setdefault((g["day"], g["word_id"]), g)        # one game a word a day (the route refuses more)
    for (day, _), g in games.items():
        done[(day, "hangman")].append((g["id"], hangman_xp(g)))

    out = defaultdict(int)
    for (day, _), rows in done.items():
        out[day] += sum(capped([x for _, x in sorted(rows)]))
    return {d: x for d, x in out.items() if x > 0}


def summary(con, user: dict) -> dict:
    """Today against the best day (Practice's card), whether today is perfect, this week (from Monday), all-time and
    the count of perfect days (Profile, D101)."""
    days, today = by_day(con, user["id"]), user["day"]
    monday = (date.fromisoformat(today) - timedelta(days=date.fromisoformat(today).weekday())).isoformat()
    best = max(sorted(days.items()), key=lambda kv: kv[1], default=None)   # the earliest of equal days
    return {"day": today, "today": days.get(today, 0),
            "best": {"day": best[0], "xp": best[1]} if best else None,
            "week": sum(x for d, x in days.items() if monday <= d <= today),
            "total": sum(days.values()),
            "perfect": days.get(today, 0) >= PERFECT_DAY,
            "perfect_days": sum(x >= PERFECT_DAY for x in days.values())}
