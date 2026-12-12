#!/usr/bin/env python3
"""Restore missing _____ blanks in 10 CEEC GSAT questions (111 Q4, 112 Q1-3, Q5-10)
where the original PDF drew blanks as vector lines instead of underscore characters.
"""

from __future__ import annotations

import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

FIXES: dict[tuple[int, int], str] = {
    (111, 4): "The new vaccine was banned by the Food and Drug Administration due to its _____ fatal side effects.",
    (112, 1): "The bus driver often complains about chewing gum found under passenger seats because it is _____ and very hard to remove.",
    (112, 2): "Jesse is a talented model. He can easily adopt an elegant _____ for a camera shoot.",
    (112, 3): "In order to draw her family tree, Mary tried to trace her _____ back to their arrival in North America.",
    (112, 5): 'Even though Jack said "Sorry!" to me in person, I did not feel any _____ in his apology.',
    (112, 6): "My grandfather has astonishing powers of _____. He can still vividly describe his first day at school as a child.",
    (112, 7): 'Recent research has found lots of evidence to _____ the drug company\'s claims about its "miracle" tablets for curing cancer.',
    (112, 8): "Corrupt officials and misguided policies have _____ the country's economy and burdened its people with enormous foreign debts.",
    (112, 9): "As a record number of fans showed up for the baseball final, the highways around the stadium were _____ with traffic all day.",
    (112, 10): "Studies show that the _____ unbiased media are in fact often deeply influenced by political ideology.",
}


def main() -> None:
    for rel in [
        "app/assets/db/gsat_vocab_seed.sqlite",
        "tools/vocab_etl/data/output/gsat_vocab_seed.sqlite",
    ]:
        db_path = ROOT / rel
        if not db_path.exists():
            continue
        conn = sqlite3.connect(str(db_path))
        for (yr, qno), stem in FIXES.items():
            conn.execute(
                "UPDATE word_exam_questions SET stem_en = ? WHERE exam_year = ? AND question_no = ?;",
                (stem, yr, qno),
            )
        conn.commit()
        missing = conn.execute(
            "SELECT COUNT(DISTINCT exam_year || '-' || question_no) "
            "FROM word_exam_questions WHERE stem_en NOT LIKE '%___%';"
        ).fetchone()[0]
        conn.close()
        print(f"{db_path.name}: missing blanks remaining = {missing}")


if __name__ == "__main__":
    main()
