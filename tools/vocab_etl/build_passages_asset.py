"""Merge, validate, and export 106-115 GSAT Cloze & Fill-in-the-Blank passages to app/assets/db/gsat_passages.json."""

from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
PASSAGES_DIR = ROOT / "tools" / "vocab_etl" / "data" / "passages"
OUT_JSON = ROOT / "app" / "assets" / "db" / "gsat_passages.json"


def polish_passage_en(text: str) -> str:
    text = text.replace("sh own", "shown").replace("hab itual", "habitual")
    text = re.sub(r"\s+([.,;:!?])", r"\1", text)
    return text

SHARD_PAIRS = [
    ("raw_106_107.json", "explained_106_107.json"),
    ("raw_108_109.json", "explained_108_109.json"),
    ("raw_110_111.json", "explained_110_111.json"),
    ("raw_112_113.json", "explained_112_113.json"),
    ("raw_114_115.json", "explained_114_115.json"),
]


def main() -> None:
    merged: list[dict[str, Any]] = []
    errors: list[str] = []

    for raw_name, exp_name in SHARD_PAIRS:
        raw_list = json.loads((PASSAGES_DIR / raw_name).read_text(encoding="utf-8"))
        exp_path = PASSAGES_DIR / exp_name
        if not exp_path.exists():
            raise SystemExit(f"Missing explained shard: {exp_path}")
        exp_list = json.loads(exp_path.read_text(encoding="utf-8"))

        raw_by_id = {x["id"]: x for x in raw_list}
        exp_by_id = {x["id"]: x for x in exp_list}
        if set(raw_by_id) != set(exp_by_id):
            errors.append(
                f"{exp_name}: id mismatch missing={sorted(set(raw_by_id) - set(exp_by_id))}"
            )
            continue

        for pid, raw in raw_by_id.items():
            exp = exp_by_id[pid]
            title_zh = str(exp.get("title_zh", "")).strip()
            translation_zh = str(exp.get("translation_zh", "")).strip()
            if not title_zh or not translation_zh:
                errors.append(f"{pid}: missing title_zh or translation_zh")
            if "..." in title_zh or "..." in translation_zh:
                errors.append(f"{pid}: contains half-width '...'")

            raw_blanks = {b["question_no"]: b for b in raw["blanks"]}
            exp_blanks = {b["question_no"]: b for b in exp.get("blanks", [])}
            if set(raw_blanks) != set(exp_blanks):
                errors.append(f"{pid}: blank question_no mismatch")
                continue

            clean_blanks = []
            for qno in sorted(raw_blanks):
                rb = raw_blanks[qno]
                eb = exp_blanks[qno]
                if eb.get("answer_label") != rb["answer_label"]:
                    errors.append(f"{pid} Q{qno}: answer mismatch")
                ezh = str(eb.get("explanation_zh", "")).strip()
                if not ezh:
                    errors.append(f"{pid} Q{qno}: empty explanation_zh")
                if "..." in ezh:
                    errors.append(f"{pid} Q{qno}: explanation_zh contains '...'")

                blank_obj: dict[str, Any] = {
                    "question_no": qno,
                    "answer_label": rb["answer_label"],
                    "explanation_zh": ezh,
                }
                if raw["section"] == "綜合測驗":
                    eb_opts = {o["label"]: o for o in eb.get("options", [])}
                    clean_opts = []
                    for ro in rb["options"]:
                        lbl = ro["label"]
                        eo = eb_opts.get(lbl, {})
                        clean_opts.append(
                            {
                                "label": lbl,
                                "text": ro["text"],
                                "zh": str(eo.get("zh", "")).strip(),
                            }
                        )
                    blank_obj["options"] = clean_opts
                clean_blanks.append(blank_obj)

            item: dict[str, Any] = {
                "id": pid,
                "exam_year": raw["exam_year"],
                "section": raw["section"],
                "start_q": raw["start_q"],
                "end_q": raw["end_q"],
                "title_zh": title_zh,
                "passage_en": polish_passage_en(raw["passage_en"]),
                "translation_zh": translation_zh,
                "blanks": clean_blanks,
            }

            if raw["section"] == "文意選填":
                eb_bank = {o["label"]: o for o in exp.get("word_bank", [])}
                clean_bank = []
                for rw in raw["word_bank"]:
                    lbl = rw["label"]
                    ew = eb_bank.get(lbl, {})
                    clean_bank.append(
                        {
                            "label": lbl,
                            "text": rw["text"],
                            "zh": str(ew.get("zh", "")).strip(),
                        }
                    )
                item["word_bank"] = clean_bank

            merged.append(item)

    if errors:
        for e in errors[:25]:
            print("ERROR:", e)
        raise SystemExit(f"Validation failed with {len(errors)} error(s)")

    merged.sort(key=lambda x: (-x["exam_year"], x["start_q"]))
    payload = {
        "version": 1,
        "passage_count": len(merged),
        "blank_count": sum(len(x["blanks"]) for x in merged),
        "passages": merged,
    }
    OUT_JSON.write_text(
        json.dumps(payload, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    print(
        f"Exported {OUT_JSON.relative_to(ROOT)}: "
        f"{payload['passage_count']} passages, {payload['blank_count']} blanks "
        f"({OUT_JSON.stat().st_size} bytes)"
    )


if __name__ == "__main__":
    main()
