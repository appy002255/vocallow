"""Sync missing POS tags from words.zh_meaning into words.pos in gsat_vocab_seed.sqlite."""

from __future__ import annotations

import re
import sqlite3
from pathlib import Path

DB_PATH = Path(__file__).resolve().parents[2] / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
POS_BRACKET_RE = re.compile(r"\[([a-z./]+)\]")
VALID_POS = {
    "n", "v", "vi", "vt", "adj", "adv", "prep", "conj", "pron",
    "interj", "aux", "art", "num", "det", "phr",
}


def norm_tag(raw: str) -> str:
    return raw.strip().strip("()").rstrip(".").lower()


def main() -> None:
    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    updated = 0
    for wid, wkey, pos, zh in cur.execute(
        "SELECT id, word_key, pos, zh_meaning FROM words WHERE is_active = 1"
    ).fetchall():
        existing_parts = [p.strip() for p in pos.split("/") if p.strip()]
        existing_norm = {norm_tag(p) for p in existing_parts}

        zh_order: list[str] = []
        for match in POS_BRACKET_RE.findall(zh):
            for sub in match.split("/"):
                t = norm_tag(sub)
                if t in VALID_POS and t not in existing_norm and t not in zh_order:
                    zh_order.append(t)

        if not zh_order:
            continue

        new_parts = list(existing_parts) + [f"{t}." for t in zh_order]
        new_pos = "/".join(new_parts)
        cur.execute("UPDATE words SET pos = ? WHERE id = ?", (new_pos, wid))
        updated += 1
        if updated <= 10 or wkey == "fast::adv_adj":
            print(f"  {wkey}: {pos} -> {new_pos}")

    conn.commit()

    # Verify 0 remaining mismatches
    remaining = 0
    for wid, wkey, pos, zh in cur.execute(
        "SELECT id, word_key, pos, zh_meaning FROM words WHERE is_active = 1"
    ).fetchall():
        existing_norm = {norm_tag(p) for p in pos.split("/") if p.strip()}
        for match in POS_BRACKET_RE.findall(zh):
            for sub in match.split("/"):
                t = norm_tag(sub)
                if t in VALID_POS and t not in existing_norm:
                    remaining += 1

    print(f"Updated {updated} words. Remaining mismatches: {remaining}")
    assert remaining == 0, f"Still have {remaining} POS mismatches!"


if __name__ == "__main__":
    main()
