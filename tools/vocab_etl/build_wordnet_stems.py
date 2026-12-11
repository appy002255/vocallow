#!/usr/bin/env python3
"""Build a Princeton WordNet-verified stem decomposition map for all 6,166 GSAT words.

Uses WordNet `derivationally_related_forms()`, `pertainyms()`, and `antonyms()`
to verify genuine morphological parent stems (eliminating false friends like
`flourish -> flour` or `manage -> man` while capturing irregular Latinate
derivations like `decision -> decide`, `explanation -> explain`, `reception -> receive`).

Outputs `app/lib/utils/verified_stem_map.dart`.
"""

from __future__ import annotations

import json
import re
import sqlite3
from pathlib import Path

from nltk.corpus import wordnet as wn

# Curated high-frequency GSAT etymological pairs where WordNet lacks a direct
# derivational link (e.g. semantic drift from shared Latin verb).
CURATED_SUPPLEMENTS: dict[str, tuple[str, str, str, bool]] = {
    "convenient": ("convene", "suffix:-ant", "ent", False),
    "convenience": ("convene", "suffix:-ance", "ence", False),
    "inconvenient": ("convenient", "prefix:in-", "in", True),
    "inconvenience": ("convenience", "prefix:in-", "in", True),
}


def clean_alpha(word: str) -> str:
    w = re.sub(r"\([^)]*\)", "", word).strip().lower()
    return w if w.isalpha() else ""


def common_prefix_len(a: str, b: str) -> int:
    n = min(len(a), len(b))
    i = 0
    while i < n and a[i] == b[i]:
        i += 1
    return i


def get_wordnet_relatives(word: str) -> set[str]:
    relatives: set[str] = set()
    for syn in wn.synsets(word):
        for lemma in syn.lemmas():
            if lemma.name().lower() != word:
                continue
            for rel in lemma.derivationally_related_forms():
                name = rel.name().lower()
                if name.isalpha() and name != word:
                    relatives.add(name)
            for pert in lemma.pertainyms():
                name = pert.name().lower()
                if name.isalpha() and name != word:
                    relatives.add(name)
            for ant in lemma.antonyms():
                name = ant.name().lower()
                if name.isalpha() and name != word:
                    relatives.add(name)
    return relatives


def main() -> None:
    root = Path(__file__).resolve().parents[2]
    db_path = root / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
    out_dart = root / "app" / "lib" / "utils" / "verified_stem_map.dart"

    conn = sqlite3.connect(str(db_path))
    words_rows = conn.execute(
        "SELECT DISTINCT word FROM words WHERE is_active = 1 AND gsat_level BETWEEN 1 AND 6;"
    ).fetchall()
    morpheme_rows = conn.execute(
        "SELECT morpheme_key, type, variants_json FROM morphemes;"
    ).fetchall()
    conn.close()

    vocab_set = {clean_alpha(r[0]) for r in words_rows}
    vocab_set.discard("")

    prefixes: list[tuple[str, str]] = []  # (variant, morpheme_key)
    suffixes: list[tuple[str, str]] = []  # (variant, morpheme_key)
    for mkey, mtype, vjson in morpheme_rows:
        variants = [v.replace("-", "").lower() for v in json.loads(vjson) if v]
        for v in variants:
            if mtype == "prefix" and len(v) >= 2:
                prefixes.append((v, mkey))
            elif mtype == "suffix" and len(v) >= 1:
                suffixes.append((v, mkey))

    prefixes.sort(key=lambda x: len(x[0]), reverse=True)
    suffixes.sort(key=lambda x: len(x[0]), reverse=True)

    verified: dict[str, tuple[str, str, str, bool]] = {}

    for word in sorted(vocab_set):
        if len(word) < 5:
            continue

        relatives = get_wordnet_relatives(word)
        shorter_relatives = sorted(
            [r for r in relatives if r in vocab_set and 3 <= len(r) < len(word)],
            key=len,
            reverse=True,
        )
        if not shorter_relatives:
            continue

        chosen: tuple[str, str, str, bool] | None = None

        # 1. Check prefix + exact relative base (e.g. unhappy -> un + happy, disagree -> dis + agree)
        for base in shorter_relatives:
            if word.endswith(base):
                pre_str = word[: len(word) - len(base)]
                for v, mkey in prefixes:
                    if pre_str == v:
                        chosen = (base, mkey, v, True)
                        break
                if chosen:
                    break

        # 2. Check relative base + suffix (handles regular & irregular Latinate stems like
        #    decision -> decide + sion, explanation -> explain + ation, reversible -> reverse + ible)
        if not chosen:
            for base in shorter_relatives:
                # Require strong prefix overlap between word and base so unrelated antonyms
                # like `good <-> bad` or `hot <-> cold` are never paired.
                min_overlap = 3 if len(base) <= 4 else max(3, int(len(base) * 0.6))
                if common_prefix_len(word, base) < min_overlap:
                    continue
                for v, mkey in suffixes:
                    if word.endswith(v) and len(word) - len(v) >= 3:
                        chosen = (base, mkey, v, False)
                        break
                if chosen:
                    break

        if chosen:
            verified[word] = chosen

    # Merge curated etymological supplements (only if both words exist in vocab)
    for w, entry in CURATED_SUPPLEMENTS.items():
        if w in vocab_set and entry[0] in vocab_set and w not in verified:
            verified[w] = entry

    # Emit Dart file
    lines = [
        "// GENERATED FILE — DO NOT EDIT BY HAND.",
        "// Built by `tools/vocab_etl/build_wordnet_stems.py` using Princeton WordNet",
        "// derivational/pertainym/antonym verification across all 6,166 GSAT words.",
        "",
        "/// Verified parent-stem decomposition entry.",
        "typedef VerifiedStemEntry = ({",
        "  String base,",
        "  String affixKey,",
        "  String affixSurface,",
        "  bool isPrefix,",
        "});",
        "",
        "const Map<String, VerifiedStemEntry> verifiedStemMap =",
        "    <String, VerifiedStemEntry>{",
    ]
    for w in sorted(verified):
        base, mkey, surf, is_pre = verified[w]
        lines.append(
            f"  '{w}': (base: '{base}', affixKey: '{mkey}', "
            f"affixSurface: '{surf}', isPrefix: {'true' if is_pre else 'false'}),"
        )
    lines.append("};")
    lines.append("")

    out_dart.write_text("\n".join(lines), encoding="utf-8")

    print(f"Generated {out_dart.name} with {len(verified)} WordNet-verified stem pairs.")
    spot_checks = [
        "convenient",
        "convenience",
        "decision",
        "explanation",
        "pronunciation",
        "reversible",
        "unhappy",
        "official",
        "commercial",
        "destruction",
        "flourish",
        "manage",
        "damage",
    ]
    for sc in spot_checks:
        print(f"  {sc:15s} -> {verified.get(sc, 'NO_STEM (morphemes/syllables)')}")


if __name__ == "__main__":
    main()
