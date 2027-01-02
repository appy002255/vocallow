"""Export the 125 unique 106-115 GSAT vocabulary questions into 4 JSON shards."""

from __future__ import annotations

import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ETL_DB = ROOT / "tools" / "vocab_etl" / "data" / "output" / "gsat_vocab_seed.sqlite"
APP_DB = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
OUT_DIR = ROOT / "tools" / "vocab_etl" / "data" / "explanations"


def load_unique_questions(db_path: Path) -> list[dict]:
    con = sqlite3.connect(str(db_path))
    con.row_factory = sqlite3.Row
    rows = con.execute(
        """
        SELECT exam_year, section, question_no, stem_en, options_json, answer_label
        FROM word_exam_questions
        ORDER BY exam_year ASC, question_no ASC
        """
    ).fetchall()
    con.close()

    seen: set[tuple[int, str, int]] = set()
    unique: list[dict] = []
    for r in rows:
        key = (int(r["exam_year"]), str(r["section"]), int(r["question_no"]))
        if key in seen:
            continue
        seen.add(key)
        unique.append(
            {
                "exam_year": key[0],
                "section": key[1],
                "question_no": key[2],
                "stem_en": str(r["stem_en"]),
                "options": json.loads(r["options_json"]),
                "answer_label": str(r["answer_label"]).strip().upper(),
            }
        )
    return unique


def main() -> None:
    etl_qs = load_unique_questions(ETL_DB)
    app_qs = load_unique_questions(APP_DB)
    if len(etl_qs) != len(app_qs):
        raise SystemExit(
            f"DB mismatch: ETL has {len(etl_qs)} unique Qs, App has {len(app_qs)}"
        )

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    buckets = {
        "shard_106_108.json": [q for q in etl_qs if 106 <= q["exam_year"] <= 108],
        "shard_109_110.json": [q for q in etl_qs if 109 <= q["exam_year"] <= 110],
        "shard_111_113.json": [q for q in etl_qs if 111 <= q["exam_year"] <= 113],
        "shard_114_115.json": [q for q in etl_qs if 114 <= q["exam_year"] <= 115],
    }

    total = 0
    for fname, items in buckets.items():
        out_path = OUT_DIR / fname
        out_path.write_text(
            json.dumps(items, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        total += len(items)
        print(f"Wrote {out_path.name}: {len(items)} questions")
    print(f"Total exported: {total}")


if __name__ == "__main__":
    main()
