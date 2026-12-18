#!/usr/bin/env python3
"""Generate app/lib/utils/extra_derivations_map.dart from vocallow_v5_rootless_review.csv."""

from __future__ import annotations

import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CSV_PATH = Path(r"c:\Users\appy002255\Desktop\vocallow_v5_rootless_review.csv")
OUT_PATH = ROOT / "app" / "lib" / "utils" / "extra_derivations_map.dart"


def dart_str(s: str) -> str:
    return s.replace("\\", "\\\\").replace("'", "\\'")


def main() -> None:
    with open(CSV_PATH, encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))

    entries: dict[str, tuple[str, str, str, bool]] = {}
    for r in rows:
        verdict = (r.get("verdict") or "").strip().upper()
        if verdict not in ("KEEP", "FIX"):
            continue
        deriv = (r.get("deriv") or "").strip().lower()
        base = (r.get("base") or "").strip().lower()
        affix_key = (r.get("affixKey") or "").strip()
        affix_surf = (r.get("affixSurface") or "").strip()
        is_prefix = (r.get("isPrefix") or "").strip().lower() == "true"
        if not deriv or not base or not affix_key:
            continue
        entries[deriv] = (base, affix_key, affix_surf, is_prefix)

    lines = [
        "// GENERATED FILE — DO NOT EDIT BY HAND.",
        "// Curated extra & overridden parent-stem derivations from vocallow_v5_rootless_review.csv.",
        "// Kept separate from verified_stem_map.dart so re-running build_wordnet_stems.py",
        "// never overwrites these entries.",
        "",
        "import 'verified_stem_map.dart';",
        "",
        "const Map<String, VerifiedStemEntry> extraDerivationsMap =",
        "    <String, VerifiedStemEntry>{",
    ]
    for deriv in sorted(entries):
        base, akey, asurf, is_pref = entries[deriv]
        pref_str = "true" if is_pref else "false"
        lines.append(
            f"  '{dart_str(deriv)}': (base: '{dart_str(base)}', affixKey: '{dart_str(akey)}', affixSurface: '{dart_str(asurf)}', isPrefix: {pref_str}),"
        )
    lines.append("};")
    OUT_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Generated {OUT_PATH} with {len(entries)} entries.")


if __name__ == "__main__":
    main()
