#!/usr/bin/env python3
"""CEEC 111 GSAT English Reference Vocabulary PDF Parser for GXTRO Vocallow.

Parses:
  財團法人大學入學考試中心《高中英文參考詞彙表 — 111 學年度起適用》(108 年版) PDF
  - Alphabetical core table (~6,000 entries across GSAT Levels 1–6)
  - 9 Appendix categories (numbers, weekdays, months, seasons, countries_regions,
    continents, oceans, religions, pos_terms)

PDF extraction backends:
  1. Primary: `pdfplumber` (X-coordinate 3-column slicing)
  2. Fallback: `pypdf` (works out of the box when pdfplumber is not yet installed)

Usage:
  python parse_ceec_pdf.py \
    --pdf "../../高中英文參考詞彙表(111學年度起適用).pdf" \
    --out data/parsed/ceec_111_parsed.json \
    --csv data/parsed/ceec_111_parsed.csv \
    --audit data/parsed/etl_audit.csv
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import sys
import unicodedata
from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Iterable, Sequence

CEEC_ATTRIBUTION = (
    "詞彙表來源：財團法人大學入學考試中心基金會《高中英文參考詞彙表（111學年度起適用）》"
    "（僅供非營利目的使用，轉載請註明出處）"
)

# Valid POS abbreviations used in CEEC 111 (including parenthetical derivative POS)
POS_ATOMS = (
    "adj",
    "adv",
    "art",
    "aux",
    "conj",
    "det",
    "int",
    "n",
    "num",
    "phr",
    "prep",
    "pron",
    "v",
    "vi",
    "vt",
)
_POS_ATOM_ALT = "|".join(sorted(POS_ATOMS, key=len, reverse=True))
# Matches POS tokens like "v./(n.)", "adj./adv./n./v.", and tolerates official PDF typo "v./adj./n"
POS_TOKEN_RE = re.compile(
    rf"^(?:\(?(?:{_POS_ATOM_ALT})\.?\)?(?:/\(?(?:{_POS_ATOM_ALT})\.?\)?)*)$"
)
# Full entry line: <headword> <pos> <level 1-6>
ENTRY_LINE_RE = re.compile(
    rf"^(?P<head>.+?)\s+"
    rf"(?P<pos>(?:\(?(?:{_POS_ATOM_ALT})\.?\)?(?:/\(?(?:{_POS_ATOM_ALT})\.?\)?)*))"
    rf"\s+(?P<level>[1-6])$"
)
# Fragment line that starts with a short word-tail before POS (e.g. "n n. 6" after "sportsman/sportswoma")
MIDWORD_TAIL_RE = re.compile(
    rf"^(?P<tail>[a-z]{{1,3}})\s+(?P<pos>(?:\(?(?:{_POS_ATOM_ALT})\.?\)?(?:/\(?(?:{_POS_ATOM_ALT})\.?\)?)*))\s+(?P<level>[1-6])$"
)

# Canonical overrides for slash variants where the first token is not the cleanest pronunciation/headword
SLASH_PRIMARY_OVERRIDES: dict[str, str] = {
    "o.k./ok/okay": "okay",
    "ok/o.k./okay": "okay",
}

# Plural-parenthesis nouns whose natural spoken form in Taiwan GSAT is plural
PLURAL_PREFERRED_TTS: set[str] = {
    "chopstick",
    "saving",
    "jean",
    "trouser",
    "scissor",
    "short",
    "pant",
    "belonging",
    "congratulation",
    "headphone",
    "earphone",
    "sunglass",
    "goggle",
    "binocular",
    "stair",
    "outskirt",
    "proceed",
}

# Appendix headings in CEEC 111 PDF -> SQLite CHECK enum values
APPENDIX_HEADING_MAP: dict[str, str] = {
    "cardinal numbers": "numbers",
    "ordinal numbers": "numbers",
    "days of the week": "weekdays",
    "months": "months",
    "seasons": "seasons",
    "countries and areas": "countries_regions",
    "continents": "continents",
    "the principal oceans of the world": "oceans",
    "religions": "religions",
    "parts of speech": "pos_terms",
}

VALID_APPENDIX_CATEGORIES = (
    "numbers",
    "weekdays",
    "months",
    "seasons",
    "countries_regions",
    "continents",
    "oceans",
    "religions",
    "pos_terms",
)


@dataclass
class ParsedWord:
    word_key: str
    raw_headword: str
    word: str
    word_lower: str
    pos: str
    gsat_level: int
    appendix_category: str | None = None
    zh_meaning: str = ""
    ipa: str | None = None
    kk_phonetic: str | None = None
    tts_text: str | None = None
    variants: list[str] = field(default_factory=list)
    derived_forms: list[dict[str, str]] = field(default_factory=list)
    inflections: list[str] = field(default_factory=list)
    example_en: str | None = None
    example_zh: str | None = None
    prefixes: list[str] = field(default_factory=list)
    roots: list[str] = field(default_factory=list)
    suffixes: list[str] = field(default_factory=list)
    root_breakdown: str | None = None
    synonyms: list[str] = field(default_factory=list)
    notes: str | None = None
    frequency_rank: int = 99999
    source: str = "bundled"


def normalize_ascii_quotes(text: str) -> str:
    """Convert curly quotes/apostrophes to straight ASCII quotes."""
    return (
        text.replace("\u2019", "'")
        .replace("\u2018", "'")
        .replace("\u201c", '"')
        .replace("\u201d", '"')
        .replace("\u02bc", "'")
    )


def strip_diacritics(text: str) -> str:
    """Remove diacritics (e.g., café -> cafe) while preserving ASCII characters."""
    decomposed = unicodedata.normalize("NFD", text)
    return "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn")


def normalize_word_lower(word: str) -> str:
    """Lowercase, ASCII-quote, diacritic-stripped search key."""
    cleaned = normalize_ascii_quotes(unicodedata.normalize("NFC", word.strip()))
    cleaned = strip_diacritics(cleaned).lower()
    cleaned = re.sub(r"\s+", " ", cleaned)
    return cleaned


def normalize_pos(pos_raw: str) -> str:
    """Normalize CEEC POS string, fixing missing trailing periods like 'v./adj./n'."""
    parts = [p.strip() for p in pos_raw.strip().split("/") if p.strip()]
    fixed: list[str] = []
    for part in parts:
        wrapped = part.startswith("(") and part.endswith(")")
        inner = part[1:-1].strip() if wrapped else part
        if inner and not inner.endswith("."):
            inner = f"{inner}."
        fixed.append(f"({inner})" if wrapped else inner)
    return "/".join(fixed)


def make_pos_group(pos: str) -> str:
    """Produce stable pos slug for word_key, e.g., 'v./(n.)' -> 'v_n'."""
    atoms = re.findall(r"[a-z]+", pos.lower())
    seen: list[str] = []
    for atom in atoms:
        if atom not in seen:
            seen.append(atom)
    return "_".join(seen) if seen else "all"


def make_word_key(
    primary_word: str,
    pos: str,
    appendix_category: str | None = None,
) -> str:
    """Generate a stable natural key decoupled from SQLite autoincrement IDs."""
    slug = normalize_word_lower(primary_word)
    slug = re.sub(r"[^a-z0-9\-']+", "_", slug).strip("_")
    if appendix_category:
        return f"appendix:{appendix_category}::{slug}"
    return f"{slug}::{make_pos_group(pos)}"


def _extract_parenthetical_pos(pos: str) -> str:
    """Return the parenthetical POS if present (e.g. 'v./(n.)' -> 'n.'), else first POS."""
    m = re.search(r"\(([^)]+)\)", pos)
    if m:
        return normalize_pos(m.group(1))
    first = pos.split("/")[0]
    return normalize_pos(first)


def _expand_parenthetical_token(token: str, pos: str) -> tuple[str, list[str], list[dict[str, str]], str | None, str | None]:
    """Parse a single token that may contain parentheses, e.g.:
    - chopstick(s) -> word='chopstick', variants=['chopsticks'], tts_text='chopsticks' (if plural-preferred)
    - agree(ment)  -> word='agree', derived_forms=[{'word': 'agreement', 'pos': 'n.'}]
    - argue(argument) -> word='argue', derived_forms=[{'word': 'argument', 'pos': 'n.'}]
    - capital(ism) -> word='capital', derived_forms=[{'word': 'capitalism', 'pos': 'n.'}]
    - (tele)phone  -> word='telephone', variants=['phone']
    """
    variants: list[str] = []
    derived: list[dict[str, str]] = []
    tts_text: str | None = None
    note: str | None = None

    # Leading optional prefix like "(tele)phone" or "(the) Philippines"
    lead_m = re.fullmatch(r"\(([^)]+)\)\s*(.+)", token)
    if lead_m:
        opt_prefix = lead_m.group(1).strip()
        rest = lead_m.group(2).strip()
        if opt_prefix.lower() == "the":
            return rest, [f"the {rest}"], [], None, "常加定冠詞 the"
        full_word = f"{opt_prefix}{rest}"
        return full_word, [rest], [], None, None

    # Trailing parenthetical like "agree(ment)", "argue(argument)", "chopstick(s)", "advertise(ment)"
    trail_m = re.fullmatch(r"([^(]+?)\(([^)]+)\)", token)
    if not trail_m:
        return token, variants, derived, tts_text, note

    base = trail_m.group(1).strip()
    inside = trail_m.group(2).strip()

    # Case 1: Plural parenthesis (s) or (es)
    if inside.lower() in ("s", "es"):
        plural_form = f"{base}{inside}"
        variants.append(plural_form)
        note = f"常用複數 {plural_form}"
        if base.lower() in PLURAL_PREFERRED_TTS:
            tts_text = plural_form
        return base, variants, derived, tts_text, note

    # Case 2: Derivative noun/adjective/etc. in parentheses
    deriv_pos = _extract_parenthetical_pos(pos)
    base_low = base.lower()
    inside_low = inside.lower()

    # Detect full replacement word vs suffix attachment:
    # e.g. argue(argument), explain(explanation), pronounce(pronunciation) share leading 3+ chars
    # or inside starts with base[:-1] (for silent-e drop like argue -> argument).
    is_full_word = False
    if len(base_low) >= 3 and inside_low.startswith(base_low[:3]):
        is_full_word = True
    elif len(base_low) >= 4 and inside_low.startswith(base_low[:-1]):
        is_full_word = True
    elif len(base_low) >= 2 and inside_low.startswith(base_low) and len(inside_low) > len(base_low):
        is_full_word = True

    derived_word = inside if is_full_word else f"{base}{inside}"
    derived.append({"word": derived_word, "pos": deriv_pos})
    return base, variants, derived, tts_text, note


def parse_ceec_entry(raw_headword: str, raw_pos: str, level: int) -> ParsedWord:
    """Parse a single CEEC alphabetical entry into a structured ParsedWord."""
    head = normalize_ascii_quotes(unicodedata.normalize("NFC", raw_headword.strip()))
    head = re.sub(r"\s+", " ", head)
    pos = normalize_pos(raw_pos)

    variants: list[str] = []
    derived_forms: list[dict[str, str]] = []
    inflections: list[str] = []
    notes_parts: list[str] = []
    tts_text: str | None = None

    # 1. Pronoun inflection group: "he (him, his, himself)" or "I (me, my, mine, myself)"
    pron_m = re.fullmatch(r"([A-Za-z]+)\s+\(([^)]+,[^)]+)\)", head)
    if pron_m:
        primary = pron_m.group(1).strip()
        inflections = [x.strip() for x in pron_m.group(2).split(",") if x.strip()]
        word_key = make_word_key(primary, pos)
        return ParsedWord(
            word_key=word_key,
            raw_headword=head,
            word=primary,
            word_lower=normalize_word_lower(primary),
            pos=pos,
            gsat_level=level,
            inflections=inflections,
            notes=f"詞形變化：{', '.join(inflections)}",
        )

    # 2. Split slash-separated variants (e.g. "advertise(ment)/ad", "O.K./OK/okay", "café/cafe")
    slash_parts = [p.strip() for p in head.split("/") if p.strip()]
    override_primary = SLASH_PRIMARY_OVERRIDES.get(head.lower())

    if override_primary:
        primary = override_primary
        for part in slash_parts:
            if part.lower() != primary.lower():
                variants.append(part)
    else:
        first_token = slash_parts[0]
        primary, p_vars, p_deriv, p_tts, p_note = _expand_parenthetical_token(first_token, pos)
        variants.extend(p_vars)
        derived_forms.extend(p_deriv)
        if p_tts:
            tts_text = p_tts
        if p_note:
            notes_parts.append(p_note)

        for extra_token in slash_parts[1:]:
            e_base, e_vars, e_deriv, _, e_note = _expand_parenthetical_token(extra_token, pos)
            if e_base.lower() != primary.lower() and e_base not in variants:
                variants.append(e_base)
            for v in e_vars:
                if v.lower() != primary.lower() and v not in variants:
                    variants.append(v)
            derived_forms.extend(e_deriv)
            if e_note and e_note not in notes_parts:
                notes_parts.append(e_note)

    # Deduplicate variants while preserving order
    dedup_variants: list[str] = []
    seen_v: set[str] = {primary.lower()}
    for v in variants:
        if v.lower() not in seen_v:
            seen_v.add(v.lower())
            dedup_variants.append(v)

    word_key = make_word_key(primary, pos)
    return ParsedWord(
        word_key=word_key,
        raw_headword=head,
        word=primary,
        word_lower=normalize_word_lower(primary),
        pos=pos,
        gsat_level=level,
        tts_text=tts_text,
        variants=dedup_variants,
        derived_forms=derived_forms,
        inflections=inflections,
        notes="；".join(notes_parts) if notes_parts else None,
    )


def _is_header_or_divider(line: str, line_index: int) -> bool:
    """Filter page headers, printed page numbers (at top of page), and A–Z section letters."""
    s = line.strip()
    if not s:
        return True
    if s.startswith("依字母排序") or s.startswith("依級別排序") or s == "高中英文參考詞彙表":
        return True
    # Printed page numbers (53..104) appear in the top 3 lines of each page
    if line_index <= 3 and re.fullmatch(r"\d{1,3}", s):
        return True
    # Standalone A..Z alphabet divider (never matches "I (me, my, ...)")
    if re.fullmatch(r"[A-Z]", s):
        return True
    return False


def heal_wrapped_lines(raw_lines: Sequence[str]) -> tuple[list[tuple[str, str, int]], list[str]]:
    """Stitch wrapped PDF lines in a page/column and parse into (headword, pos, level) tuples.

    Handles all real CEEC 111 PDF wrapping anomalies:
    - Dangling level digit on its own line: "accomplish(ment) v./(n.)" + "4"
    - Trailing slash wrap: "chairperson/chair/" + "chairman/" + "chairwoman n. 6"
    - Trailing POS slash wrap: "neither adj./adv./pron./" + "conj. 2"
    - Mid-word wrap: "sportsman/sportswoma" + "n n. 6" -> "sportsman/sportswoman n. 6"
    - Multi-line pronoun table: "they (them, their," + "theirs, themselves)" + "pron. 1"
    - Missing period in POS: "calm v./adj./n 2"
    """
    filtered = [
        line.strip()
        for idx, line in enumerate(raw_lines)
        if not _is_header_or_divider(line, idx)
    ]

    entries: list[tuple[str, str, int]] = []
    unparsed: list[str] = []
    buf = ""

    for line in filtered:
        if not buf:
            candidate = line
        else:
            # Rule A: Previous buffer ends with "/" -> join without space
            if buf.endswith("/"):
                candidate = f"{buf}{line}"
            # Rule B: Mid-word split like "sportsman/sportswoma" + "n n. 6"
            elif re.search(r"[A-Za-z]$", buf) and MIDWORD_TAIL_RE.match(line):
                candidate = f"{buf}{line}"
            else:
                candidate = f"{buf} {line}"

        m = ENTRY_LINE_RE.match(candidate)
        if m:
            entries.append((m.group("head").strip(), m.group("pos").strip(), int(m.group("level"))))
            buf = ""
        else:
            # Guard against runaway buffer if an unrecognized standalone line precedes a valid entry
            if buf and ENTRY_LINE_RE.match(line):
                unparsed.append(buf)
                m2 = ENTRY_LINE_RE.match(line)
                assert m2 is not None
                entries.append((m2.group("head").strip(), m2.group("pos").strip(), int(m2.group("level"))))
                buf = ""
            else:
                buf = candidate

    if buf:
        unparsed.append(buf)

    return entries, unparsed


def parse_appendix_text(appendix_text: str) -> list[ParsedWord]:
    """Parse the CEEC 111 Appendix page into structured ParsedWord entries across 9 categories."""
    lines = [l.strip() for l in appendix_text.splitlines() if l.strip()]
    sections: list[tuple[str, str, list[str]]] = []  # (heading, category, raw_lines)
    current_heading: str | None = None
    current_cat: str | None = None
    current_lines: list[str] = []

    for idx, line in enumerate(lines):
        if idx <= 3 and (line == "附錄" or re.fullmatch(r"\d{1,3}", line)):
            continue
        low = line.lower()
        if low in APPENDIX_HEADING_MAP:
            if current_cat and current_lines:
                sections.append((current_heading or "", current_cat, current_lines))
            current_heading = line
            current_cat = APPENDIX_HEADING_MAP[low]
            current_lines = []
        elif current_cat:
            current_lines.append(line)

    if current_cat and current_lines:
        sections.append((current_heading or "", current_cat, current_lines))

    results: list[ParsedWord] = []
    seen_keys: set[str] = set()

    for heading, category, body_lines in sections:
        # Join wrapped lines: heal hyphen line breaks like "twenty-\nthree" -> "twenty-three"
        joined = ""
        for bl in body_lines:
            if not joined:
                joined = bl
            elif joined.endswith("-"):
                joined = f"{joined}{bl}"
            else:
                joined = f"{joined} {bl}"

        raw_items = [item.strip() for item in joined.split(",") if item.strip()]
        for raw_item in raw_items:
            if raw_item.lower() in ("etc.", "etc"):
                continue
            item = normalize_ascii_quotes(unicodedata.normalize("NFC", raw_item))
            item = re.sub(r"\s+", " ", item).strip()

            # Infer POS for appendix items
            if category == "numbers":
                pos = "num." if "cardinal" in heading.lower() else "num./adj."
            elif category == "pos_terms":
                pos = "n."
            else:
                pos = "n."

            parsed = parse_ceec_entry(item, pos, level=0)
            parsed.appendix_category = category
            parsed.word_key = make_word_key(parsed.word, pos, appendix_category=category)
            if "ordinal" in heading.lower():
                parsed.notes = "序數 (Ordinal Number)"
            elif "cardinal" in heading.lower():
                parsed.notes = "基數 (Cardinal Number)"

            if parsed.word_key not in seen_keys:
                seen_keys.add(parsed.word_key)
                results.append(parsed)

    return results


def _extract_alphabetical_pages_pdfplumber(pdf_path: Path) -> tuple[list[list[str]], str]:
    """Extract 3-column alphabetical pages and appendix page using pdfplumber X-coordinate slicing."""
    import pdfplumber  # type: ignore[import-not-found]

    column_streams: list[list[str]] = []
    appendix_text = ""

    with pdfplumber.open(str(pdf_path)) as pdf:
        in_alpha = False
        for page in pdf.pages:
            full_text = page.extract_text() or ""
            top_lines = [l.strip() for l in full_text.splitlines()[:4] if l.strip()]
            top_joined = " ".join(top_lines)

            if "附錄" in top_joined and ("Cardinal Numbers" in full_text or "Days of the Week" in full_text):
                appendix_text = full_text
                in_alpha = False
                continue

            if "依字母排序" in top_joined:
                in_alpha = True

            if not in_alpha:
                continue

            # Slice page into 3 equal horizontal columns (excluding top header strip)
            w, h = page.width, page.height
            col_bounds = [
                (0, 55, w / 3.0, h),
                (w / 3.0, 55, 2.0 * w / 3.0, h),
                (2.0 * w / 3.0, 55, w, h),
            ]
            for bbox in col_bounds:
                cropped = page.crop(bbox)
                col_text = cropped.extract_text(x_tolerance=2, y_tolerance=3) or ""
                col_lines = [l.strip() for l in col_text.splitlines() if l.strip()]
                if col_lines:
                    column_streams.append(col_lines)

    return column_streams, appendix_text


def _extract_alphabetical_pages_pypdf(pdf_path: Path) -> tuple[list[list[str]], str]:
    """Fallback extractor using pypdf when pdfplumber is not installed."""
    import pypdf  # type: ignore[import-not-found]

    reader = pypdf.PdfReader(str(pdf_path))
    page_streams: list[list[str]] = []
    appendix_text = ""
    in_alpha = False

    for page in reader.pages:
        full_text = page.extract_text() or ""
        lines = [l.strip() for l in full_text.splitlines() if l.strip()]
        top_joined = " ".join(lines[:4])

        if "附錄" in top_joined and ("Cardinal Numbers" in full_text or "Days of the Week" in full_text):
            appendix_text = full_text
            in_alpha = False
            continue

        if "依字母排序" in top_joined:
            in_alpha = True

        if in_alpha and lines:
            page_streams.append(lines)

    return page_streams, appendix_text


def parse_ceec_pdf(
    pdf_path: Path,
    prefer_backend: str = "auto",
) -> tuple[list[ParsedWord], list[dict[str, Any]], str]:
    """Parse the full CEEC 111 PDF into core words + appendix words + audit records.

    Returns:
      (words, audit_records, backend_used)
    """
    backend_used = ""
    streams: list[list[str]] = []
    appendix_text = ""

    if prefer_backend in ("auto", "pdfplumber"):
        try:
            streams, appendix_text = _extract_alphabetical_pages_pdfplumber(pdf_path)
            backend_used = "pdfplumber"
        except ImportError:
            if prefer_backend == "pdfplumber":
                raise

    if not backend_used:
        streams, appendix_text = _extract_alphabetical_pages_pypdf(pdf_path)
        backend_used = "pypdf"

    core_words: list[ParsedWord] = []
    audit_records: list[dict[str, Any]] = []
    key_counts: dict[str, int] = {}

    for stream_idx, raw_lines in enumerate(streams):
        parsed_tuples, unparsed_lines = heal_wrapped_lines(raw_lines)
        for u in unparsed_lines:
            audit_records.append(
                {
                    "stream_index": stream_idx,
                    "severity": "warning",
                    "issue": "unparsed_line",
                    "raw_text": u,
                }
            )
        for head, pos, level in parsed_tuples:
            pw = parse_ceec_entry(head, pos, level)
            # Ensure global uniqueness of word_key for rare same-word/same-pos homographs
            if pw.word_key in key_counts:
                key_counts[pw.word_key] += 1
                suffix_n = key_counts[pw.word_key]
                audit_records.append(
                    {
                        "stream_index": stream_idx,
                        "severity": "info",
                        "issue": "duplicate_word_key_disambiguated",
                        "raw_text": f"{pw.raw_headword} {pw.pos} L{pw.gsat_level} -> {pw.word_key}::{suffix_n}",
                    }
                )
                pw.word_key = f"{pw.word_key}::{suffix_n}"
            else:
                key_counts[pw.word_key] = 1
            core_words.append(pw)

    appendix_words = parse_appendix_text(appendix_text) if appendix_text else []
    all_words = core_words + appendix_words
    return all_words, audit_records, backend_used


def export_parsed_outputs(
    words: Sequence[ParsedWord],
    audit_records: Sequence[dict[str, Any]],
    json_out: Path,
    csv_out: Path | None = None,
    audit_out: Path | None = None,
    backend_used: str = "pypdf",
) -> None:
    """Write canonical JSON, optional CSV, and optional audit report."""
    json_out.parent.mkdir(parents=True, exist_ok=True)
    level_counts = {str(lv): sum(1 for w in words if w.gsat_level == lv and not w.appendix_category) for lv in range(1, 7)}
    appendix_counts = {
        cat: sum(1 for w in words if w.appendix_category == cat)
        for cat in VALID_APPENDIX_CATEGORIES
    }
    payload = {
        "schema_version": 1,
        "deck_meta": {
            "pack_id": "ceec-gsat-111-core",
            "title": "大考中心 111 學年度高中英文參考詞彙表（含附錄）",
            "source_attribution": CEEC_ATTRIBUTION,
            "parser_backend": backend_used,
            "version": "1.0.0",
            "updated_at": datetime.now(timezone.utc).isoformat(),
            "stats": {
                "total_entries": len(words),
                "core_entries": sum(level_counts.values()),
                "appendix_entries": sum(appendix_counts.values()),
                "by_level": level_counts,
                "by_appendix": appendix_counts,
            },
        },
        "morpheme_glossary": [],
        "words": [asdict(w) for w in words],
    }
    json_out.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")

    if csv_out:
        csv_out.parent.mkdir(parents=True, exist_ok=True)
        fieldnames = [
            "word_key",
            "word",
            "raw_headword",
            "pos",
            "zh_meaning",
            "gsat_level",
            "appendix_category",
            "ipa",
            "kk_phonetic",
            "tts_text",
            "variants",
            "derived_forms",
            "inflections",
            "example_en",
            "example_zh",
            "prefixes",
            "roots",
            "suffixes",
            "root_breakdown",
            "synonyms",
            "notes",
            "frequency_rank",
        ]
        with csv_out.open("w", encoding="utf-8-sig", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=fieldnames)
            writer.writeheader()
            for w in words:
                writer.writerow(
                    {
                        "word_key": w.word_key,
                        "word": w.word,
                        "raw_headword": w.raw_headword,
                        "pos": w.pos,
                        "zh_meaning": w.zh_meaning,
                        "gsat_level": w.gsat_level,
                        "appendix_category": w.appendix_category or "",
                        "ipa": w.ipa or "",
                        "kk_phonetic": w.kk_phonetic or "",
                        "tts_text": w.tts_text or "",
                        "variants": "|".join(w.variants),
                        "derived_forms": "|".join(f"{d['word']}:{d['pos']}" for d in w.derived_forms),
                        "inflections": "|".join(w.inflections),
                        "example_en": w.example_en or "",
                        "example_zh": w.example_zh or "",
                        "prefixes": "|".join(w.prefixes),
                        "roots": "|".join(w.roots),
                        "suffixes": "|".join(w.suffixes),
                        "root_breakdown": w.root_breakdown or "",
                        "synonyms": "|".join(w.synonyms),
                        "notes": w.notes or "",
                        "frequency_rank": w.frequency_rank,
                    }
                )

    if audit_out:
        audit_out.parent.mkdir(parents=True, exist_ok=True)
        with audit_out.open("w", encoding="utf-8-sig", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=["stream_index", "severity", "issue", "raw_text"])
            writer.writeheader()
            for rec in audit_records:
                writer.writerow(rec)


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Parse CEEC 111 GSAT English Vocabulary PDF.")
    parser.add_argument("--pdf", required=True, type=Path, help="Path to CEEC 111 PDF file")
    parser.add_argument("--out", required=True, type=Path, help="Output JSON path")
    parser.add_argument("--csv", type=Path, default=None, help="Optional output CSV path")
    parser.add_argument("--audit", type=Path, default=None, help="Optional audit report CSV path")
    parser.add_argument(
        "--backend",
        choices=("auto", "pdfplumber", "pypdf"),
        default="auto",
        help="PDF extraction backend",
    )
    args = parser.parse_args(argv)

    words, audit, backend = parse_ceec_pdf(args.pdf, prefer_backend=args.backend)
    export_parsed_outputs(words, audit, args.out, args.csv, args.audit, backend_used=backend)

    core = [w for w in words if not w.appendix_category]
    appendix = [w for w in words if w.appendix_category]
    print(f"[parse_ceec_pdf] backend={backend} total={len(words)} core={len(core)} appendix={len(appendix)} audit={len(audit)}")
    for lv in range(1, 7):
        cnt = sum(1 for w in core if w.gsat_level == lv)
        print(f"  Level {lv}: {cnt}")
    for cat in VALID_APPENDIX_CATEGORIES:
        cnt = sum(1 for w in appendix if w.appendix_category == cat)
        print(f"  Appendix[{cat}]: {cnt}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
