#!/usr/bin/env python3
# Makes My Word Games' bundled word lists (answers and allowed guesses, 4/5/6 letters)
# from a built SCOWL/ESDB database (scowl.db). Run once on the Mac; the app never runs this.
#
# Usage: python3 tools/make_wordlists.py --db /path/to/scowl.db
# Words in tools/blocklist.txt are removed
# from the answer lists. SpellItOut/Words/sensitive-words.txt is kept by hand: those words stay
# in the answer lists, but the app uses them only when "Include sensitive words" is on.

import argparse
import re
import sqlite3
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
OUT_DIR = REPO / "SpellItOut" / "Words"
BLOCKLIST = REPO / "tools" / "blocklist.txt"
LENGTHS = (4, 5, 6)
ONLY_LOWERCASE_LETTERS = re.compile(r"^[a-z]+$")  # also drops proper nouns (capitalised)

# Words carrying these notes in any sense are never used, not even as guesses.
BANNED_NOTES = ("offensive-1", "offensive-2", "vulgar-1")

# Answers: common, everyday, Australian spelling, base forms only (no plurals, -s/-ed/-ing
# forms, possessives, abbreviations, prefixes or suffixes).
ANSWER_SQL = """
select distinct word from scowl_v0
where size <= 50
  and spelling in ('_', 'D') and variant_level <= 1
  and region in ('', 'AU') and category = '' and usage_note = '' and tag = ''
  and pos in ('n0', 'm0', 'v0', 'aj0', 'av0', 'a0', 'c', 'd', 'i', 'pn0', 'pp')
"""

# Guesses: any real word up to size 80 in any main spelling, minus archaic, uncommon and
# invalid variants. Size 80 is the ceiling: above it the UKACD licence notice applies.
GUESS_SQL = """
select distinct word from scowl_v0
where size <= 80 and variant_level <= 6 and pos not in ('abbr', 'x')
"""

ANY_NOTE_SQL = "select distinct word from scowl_v0 where usage_note in ({})"
OTHER_NOTE_SQL = "select distinct word from scowl_v0 where usage_note <> ''"


def words(db, sql, params=()):
    return {row[0] for row in db.execute(sql, params) if ONLY_LOWERCASE_LETTERS.match(row[0])}


def read_blocklist():
    if not BLOCKLIST.exists():
        return set()
    lines = BLOCKLIST.read_text(encoding="utf-8").splitlines()
    return {w.lower() for line in lines if not line.startswith("#") for w in line.split()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", required=True, type=Path)
    args = parser.parse_args()
    if not args.db.is_file():
        sys.exit(f"No database at {args.db}. Build SCOWL first (make in its folder).")

    db = sqlite3.connect(f"file:{args.db}?mode=ro", uri=True)
    banned = words(db, ANY_NOTE_SQL.format(",".join("?" * len(BANNED_NOTES))), BANNED_NOTES)
    noted = words(db, OTHER_NOTE_SQL)  # vulgar-3, informal, slang...: fine to guess, not answers
    answers_all = words(db, ANSWER_SQL) - banned - noted - read_blocklist()
    guesses_all = (words(db, GUESS_SQL) - banned) | answers_all

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for n in LENGTHS:
        answers = sorted(w.upper() for w in answers_all if len(w) == n)
        guesses = sorted(w.upper() for w in guesses_all if len(w) == n)
        (OUT_DIR / f"answers-{n}.txt").write_text("\n".join(answers) + "\n", encoding="utf-8")
        (OUT_DIR / f"guesses-{n}.txt").write_text("\n".join(guesses) + "\n", encoding="utf-8")
        print(f"{n} letters: {len(answers)} answers, {len(guesses)} allowed guesses")


if __name__ == "__main__":
    main()
