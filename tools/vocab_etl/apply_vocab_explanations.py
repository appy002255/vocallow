"""Validate and apply the 125 vocabulary exam explanations to SQLite & Web JSON."""

from __future__ import annotations

import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EXP_DIR = ROOT / "tools" / "vocab_etl" / "data" / "explanations"
ETL_DB = ROOT / "tools" / "vocab_etl" / "data" / "output" / "gsat_vocab_seed.sqlite"
APP_DB = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"

SHARDS = [
    ("shard_106_108.json", "explained_106_108.json"),
    ("shard_109_110.json", "explained_109_110.json"),
    ("shard_111_113.json", "explained_111_113.json"),
    ("shard_114_115.json", "explained_114_115.json"),
]


def main() -> None:
    by_key: dict[tuple[int, str, int], str] = {}
    errors: list[str] = []

    for raw_name, exp_name in SHARDS:
        raw_items = json.loads((EXP_DIR / raw_name).read_text(encoding="utf-8"))
        exp_path = EXP_DIR / exp_name
        if not exp_path.exists():
            raise SystemExit(f"Missing explained shard: {exp_path}")
        exp_items = json.loads(exp_path.read_text(encoding="utf-8"))

        raw_map = {
            (int(x["exam_year"]), str(x["section"]), int(x["question_no"])): x
            for x in raw_items
        }
        exp_map = {
            (int(x["exam_year"]), str(x["section"]), int(x["question_no"])): x
            for x in exp_items
        }

        if set(raw_map) != set(exp_map):
            missing = sorted(set(raw_map) - set(exp_map))
            extra = sorted(set(exp_map) - set(raw_map))
            errors.append(f"{exp_name}: missing={missing}, extra={extra}")
            continue

        for k, raw in raw_map.items():
            exp = exp_map[k]
            ans = str(exp.get("answer_label", "")).strip().upper()
            if ans != raw["answer_label"]:
                errors.append(f"{k}: answer_label mismatch {ans} != {raw['answer_label']}")
            zh = str(exp.get("explanation_zh", "")).strip()
            if not zh or "【中譯】" not in zh or "【解析】" not in zh or "【選項】" not in zh:
                errors.append(f"{k}: missing required 【中譯】/【解析】/【選項】 sections")
            if "..." in zh:
                errors.append(f"{k}: contains half-width '...'")
            by_key[k] = zh

    if errors:
        for e in errors[:20]:
            print("ERROR:", e)
        raise SystemExit(f"Validation failed with {len(errors)} error(s)")

    if len(by_key) != 125:
        raise SystemExit(f"Expected 125 unique explanations, got {len(by_key)}")

    for db_path in (ETL_DB, APP_DB):
        con = sqlite3.connect(str(db_path))
        cur = con.cursor()
        updated_rows = 0
        for (yr, sec, qno), zh in by_key.items():
            cur.execute(
                """
                UPDATE word_exam_questions
                SET explanation_zh = ?
                WHERE exam_year = ? AND section = ? AND question_no = ?
                """,
                (zh, yr, sec, qno),
            )
            updated_rows += cur.rowcount
        con.commit()
        con.close()
        print(f"Updated {updated_rows} rows in {db_path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
