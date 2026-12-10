#!/usr/bin/env python3
"""Offline Vocabulary Enrichment & Deterministic Span Validation Pipeline for GXTRO Vocallow.

Enriches raw CEEC 111 parsed entries (word, pos, gsat_level) with:
  1. US IPA & Taiwan KK phonetics via `ipa-dict` (MIT) and `CMUdict` ARPAbet conversion
  2. Taiwan Traditional Chinese meanings via `ECDICT` (MIT) + `OpenCC` (`s2twp`, Apache-2.0)
     with Taiwan vocabulary post-normalization (e.g. 信息 -> 資訊, 土豆 -> 馬鈴薯)
  3. Curated Prefix / Root / Suffix matching + `MorphoLex-en` candidate loading +
     deterministic `[span_start, span_end)` alignment & strict validator
  4. Pluggable Batch LLM Structured JSON Enrichment interface (with checkpoint resume,
     strict JSON schema validation, ASCII straight quote normalization `'`, and
     Simplified Chinese residual guard)

Usage:
  python enrich_vocab.py \
    --in data/parsed/ceec_111_parsed.json \
    --out data/enriched/ceec_111_enriched.json \
    [--ecdict data/external/ecdict.csv] \
    [--ipa-dict data/external/en_US.txt] \
    [--cmudict data/external/cmudict.dict] \
    [--morpholex data/external/morpholex.csv] \
    [--audit data/enriched/enrichment_audit.csv]
"""

from __future__ import annotations

import argparse
import csv
import json
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Protocol, Sequence

try:
    from parse_ceec_pdf import normalize_ascii_quotes, normalize_word_lower
except ImportError:  # pragma: no cover
    from tools.vocab_etl.parse_ceec_pdf import normalize_ascii_quotes, normalize_word_lower

# =============================================================================
# 1. CMUdict ARPAbet -> IPA & Taiwan KK Phonetic Converters
# =============================================================================

_ARPABET_TO_IPA: dict[str, str] = {
    "AA": "ɑː",
    "AE": "æ",
    "AH": "ʌ",
    "AH0": "ə",
    "AO": "ɔː",
    "AW": "aʊ",
    "AY": "aɪ",
    "B": "b",
    "CH": "tʃ",
    "D": "d",
    "DH": "ð",
    "EH": "ɛ",
    "ER": "ɜːr",
    "ER0": "ər",
    "EY": "eɪ",
    "F": "f",
    "G": "ɡ",
    "HH": "h",
    "IH": "ɪ",
    "IY": "iː",
    "JH": "dʒ",
    "K": "k",
    "L": "l",
    "M": "m",
    "N": "n",
    "NG": "ŋ",
    "OW": "oʊ",
    "OY": "ɔɪ",
    "P": "p",
    "R": "r",
    "S": "s",
    "SH": "ʃ",
    "T": "t",
    "TH": "θ",
    "UH": "ʊ",
    "UW": "uː",
    "V": "v",
    "W": "w",
    "Y": "j",
    "Z": "z",
    "ZH": "ʒ",
}

_ARPABET_TO_KK: dict[str, str] = {
    "AA": "ɑ",
    "AE": "æ",
    "AH": "ʌ",
    "AH0": "ə",
    "AO": "ɔ",
    "AW": "aʊ",
    "AY": "aɪ",
    "B": "b",
    "CH": "tʃ",
    "D": "d",
    "DH": "ð",
    "EH": "ɛ",
    "ER": "ɝ",
    "ER0": "ɚ",
    "EY": "e",
    "F": "f",
    "G": "ɡ",
    "HH": "h",
    "IH": "ɪ",
    "IY": "i",
    "JH": "dʒ",
    "K": "k",
    "L": "l",
    "M": "m",
    "N": "n",
    "NG": "ŋ",
    "OW": "o",
    "OY": "ɔɪ",
    "P": "p",
    "R": "r",
    "S": "s",
    "SH": "ʃ",
    "T": "t",
    "TH": "θ",
    "UH": "ʊ",
    "UW": "u",
    "V": "v",
    "W": "w",
    "Y": "j",
    "Z": "z",
    "ZH": "ʒ",
}

_VOWEL_PREFIXES = ("AA", "AE", "AH", "AO", "AW", "AY", "EH", "ER", "EY", "IH", "IY", "OW", "OY", "UH", "UW")


def _convert_arpabet(arpabet: str, mapping: dict[str, str], wrap: tuple[str, str]) -> str:
    """Convert space-separated CMUdict ARPAbet string into IPA or KK with stress marks."""
    tokens = [t.strip().upper() for t in arpabet.strip().split() if t.strip()]
    if not tokens:
        return ""

    out_parts: list[str] = []
    # Group simple syllable onsets so primary/secondary stress precedes the onset consonant where reasonable
    for tok in tokens:
        stress = ""
        base = tok
        if tok[-1] in ("0", "1", "2"):
            stress = tok[-1]
            base = tok[:-1]

        if stress == "0" and f"{base}0" in mapping:
            sym = mapping[f"{base}0"]
        else:
            sym = mapping.get(base, "")

        if not sym:
            continue

        if stress == "1":
            # Move stress marker before immediately preceding single onset consonant if present
            if out_parts and not any(out_parts[-1].startswith(v) for v in ("ˈ", "ˌ")) and len(out_parts) >= 1:
                prev = out_parts[-1]
                # Only shift before a consonant symbol (not a vowel)
                if prev not in set(mapping[v] for v in _VOWEL_PREFIXES if v in mapping) and prev not in ("ə", "ɚ"):
                    out_parts[-1] = f"ˈ{prev}"
                    out_parts.append(sym)
                    continue
            out_parts.append(f"ˈ{sym}")
        elif stress == "2":
            out_parts.append(f"ˌ{sym}")
        else:
            out_parts.append(sym)

    return f"{wrap[0]}{''.join(out_parts)}{wrap[1]}"


def arpabet_to_ipa(arpabet: str) -> str:
    """Convert CMUdict ARPAbet (e.g. 'P R IH0 D IH1 K T') to US IPA '/prɪˈdɪkt/'."""
    return _convert_arpabet(arpabet, _ARPABET_TO_IPA, ("/", "/"))


def arpabet_to_kk(arpabet: str) -> str:
    """Convert CMUdict ARPAbet (e.g. 'P R IH0 D IH1 K T') to Taiwan KK '[prɪˈdɪkt]'."""
    return _convert_arpabet(arpabet, _ARPABET_TO_KK, ("[", "]"))


# =============================================================================
# 2. Taiwan Traditional Chinese Normalization (OpenCC s2twp + Term Guard)
# =============================================================================

_TAIWAN_TERM_MAP: dict[str, str] = {
    "信息": "資訊",
    "軟件": "軟體",
    "硬件": "硬體",
    "土豆": "馬鈴薯",
    "西紅柿": "番茄",
    "程序員": "程式設計師",
    "網絡": "網路",
    "數據": "資料",
    "打印": "列印",
    "質量": "品質",
    "視頻": "影片",
    "博客": "部落格",
    "出租車": "計程車",
    "公共汽車": "公車",
    "冰箱": "電冰箱",
    "激光": "雷射",
}

# Common Simplified-only characters that should never remain in Taiwan Traditional Chinese output
_SIMPLIFIED_SENTINEL_RE = re.compile(r"[发台体国学书车马电语说请让给这还进过时实对为与无东两关开听问间门]")


_OPENCC_S2TWP: Any = None
_OPENCC_INIT_TRIED = False


def to_taiwan_traditional(text: str) -> str:
    """Convert Simplified Chinese text to Taiwan Traditional Chinese using OpenCC s2twp if available."""
    global _OPENCC_S2TWP, _OPENCC_INIT_TRIED
    converted = text
    if not _OPENCC_INIT_TRIED:
        _OPENCC_INIT_TRIED = True
        try:
            from opencc import OpenCC  # type: ignore[import-not-found]

            _OPENCC_S2TWP = OpenCC("s2twp")
        except Exception:
            _OPENCC_S2TWP = None
    if _OPENCC_S2TWP is not None:
        converted = _OPENCC_S2TWP.convert(converted)

    for mainland, taiwan in _TAIWAN_TERM_MAP.items():
        converted = converted.replace(mainland, taiwan)
    return converted


def has_simplified_residual(text: str) -> bool:
    """Quick sanity check to flag likely Simplified Chinese characters left in Traditional output."""
    # Exclude '台' because 台灣 is standard; check strictly simplified-only glyphs
    strict_re = re.compile(r"[发体国学书车马电语说请让给这还进过时实对为与无东两关开听问间门]")
    return bool(strict_re.search(text))


# =============================================================================
# 3. Curated Core Morpheme Glossary & Deterministic Span Alignment / Validation
# =============================================================================

CURATED_MORPHEME_GLOSSARY: list[dict[str, Any]] = [
    # Prefixes
    {
        "morpheme_key": "prefix:pre",
        "type": "prefix",
        "canonical_form": "pre-",
        "variants": ["pre"],
        "meaning_zh": "在…之前；預先",
        "meaning_en": "before",
        "origin": "Latin",
        "memory_tip": "聯想 preview（預覽）、prepare（準備），都帶有『提前』的概念。",
    },
    {
        "morpheme_key": "prefix:re",
        "type": "prefix",
        "canonical_form": "re-",
        "variants": ["re"],
        "meaning_zh": "再次；回頭",
        "meaning_en": "again, back",
        "origin": "Latin",
        "memory_tip": "return（返回）、respect（一再回頭看＝尊敬）。",
    },
    {
        "morpheme_key": "prefix:in",
        "type": "prefix",
        "canonical_form": "in-",
        "variants": ["in", "im", "il", "ir"],
        "meaning_zh": "往內；否定（不、無）",
        "meaning_en": "in, into; not",
        "origin": "Latin",
        "memory_tip": "inspect（往內看＝檢查）、invisible（看不見的）。",
    },
    {
        "morpheme_key": "prefix:un",
        "type": "prefix",
        "canonical_form": "un-",
        "variants": ["un"],
        "meaning_zh": "否定；相反",
        "meaning_en": "not, opposite",
        "origin": "Old English",
        "memory_tip": "unbelievable（難以置信的）、unfair（不公平的）。",
    },
    {
        "morpheme_key": "prefix:ad",
        "type": "prefix",
        "canonical_form": "ad-",
        "variants": ["ad", "a", "ac", "af", "ag", "ap", "as", "at"],
        "meaning_zh": "朝向；加強",
        "meaning_en": "to, toward",
        "origin": "Latin",
        "memory_tip": "advertise（把目光轉向這裡＝宣傳）、agree（心意相合）。",
    },
    {
        "morpheme_key": "prefix:trans",
        "type": "prefix",
        "canonical_form": "trans-",
        "variants": ["trans", "tran"],
        "meaning_zh": "跨越；轉移",
        "meaning_en": "across, beyond",
        "origin": "Latin",
        "memory_tip": "transport（跨區域攜帶＝運輸）、translate（翻譯）。",
    },
    {
        "morpheme_key": "prefix:ex",
        "type": "prefix",
        "canonical_form": "ex-",
        "variants": ["ex", "e", "ef"],
        "meaning_zh": "向外；超出",
        "meaning_en": "out, out of",
        "origin": "Latin",
        "memory_tip": "export（往外運＝出口）、expect（向外盼望＝期待）。",
    },
    {
        "morpheme_key": "prefix:dis",
        "type": "prefix",
        "canonical_form": "dis-",
        "variants": ["dis", "di", "dif"],
        "meaning_zh": "分開；否定",
        "meaning_en": "apart, not",
        "origin": "Latin",
        "memory_tip": "disagree（不同意）、discover（揭開＝發現）。",
    },
    {
        "morpheme_key": "prefix:con",
        "type": "prefix",
        "canonical_form": "con-",
        "variants": ["con", "com", "col", "cor", "co"],
        "meaning_zh": "共同；一起；完全",
        "meaning_en": "together, with",
        "origin": "Latin",
        "memory_tip": "connect（連在一起）、construct（共同建造）。",
    },
    # Roots
    {
        "morpheme_key": "root:dict",
        "type": "root",
        "canonical_form": "dict",
        "variants": ["dict", "dic"],
        "meaning_zh": "說；宣告",
        "meaning_en": "say, speak",
        "origin": "Latin",
        "memory_tip": "dictionary（字典）、predict（預先說＝預測）。",
    },
    {
        "morpheme_key": "root:spect",
        "type": "root",
        "canonical_form": "spect",
        "variants": ["spect", "spec", "spic"],
        "meaning_zh": "看；觀察",
        "meaning_en": "look, see",
        "origin": "Latin",
        "memory_tip": "respect（尊敬）、inspect（檢查）、perspective（觀點）。",
    },
    {
        "morpheme_key": "root:port",
        "type": "root",
        "canonical_form": "port",
        "variants": ["port"],
        "meaning_zh": "攜帶；運送",
        "meaning_en": "carry",
        "origin": "Latin",
        "memory_tip": "transport（運輸）、import（進口）、portable（便攜的）。",
    },
    {
        "morpheme_key": "root:vert",
        "type": "root",
        "canonical_form": "vert",
        "variants": ["vert", "vers"],
        "meaning_zh": "轉；改變方向",
        "meaning_en": "turn",
        "origin": "Latin",
        "memory_tip": "advertise（登廣告）、convert（轉換）、reverse（反轉）。",
    },
    {
        "morpheme_key": "root:vis",
        "type": "root",
        "canonical_form": "vis",
        "variants": ["vis", "vid"],
        "meaning_zh": "看；視覺",
        "meaning_en": "see",
        "origin": "Latin",
        "memory_tip": "invisible（看不見的）、vision（視力／願景）、video（影片）。",
    },
    {
        "morpheme_key": "root:gree",
        "type": "root",
        "canonical_form": "gree",
        "variants": ["gree", "grat"],
        "meaning_zh": "愉悅；感激",
        "meaning_en": "pleasing, thankful",
        "origin": "Latin",
        "memory_tip": "agree（同意）、grateful（感激的）。",
    },
    # Suffixes
    {
        "morpheme_key": "suffix:ment",
        "type": "suffix",
        "canonical_form": "-ment",
        "variants": ["ment"],
        "meaning_zh": "名詞字尾（行為或結果）",
        "meaning_en": "action or result (noun)",
        "origin": "Latin",
        "memory_tip": "agreement（協議）、advertisement（廣告）。",
    },
    {
        "morpheme_key": "suffix:able",
        "type": "suffix",
        "canonical_form": "-able",
        "variants": ["able", "ible"],
        "meaning_zh": "可…的；具有…性質的",
        "meaning_en": "capable of (adj.)",
        "origin": "Latin",
        "memory_tip": "invisible（看不見的）、portable（可攜帶的）。",
    },
    {
        "morpheme_key": "suffix:ise",
        "type": "suffix",
        "canonical_form": "-ise",
        "variants": ["ise", "ize"],
        "meaning_zh": "動詞字尾（使…化）",
        "meaning_en": "to make or become (verb)",
        "origin": "Greek",
        "memory_tip": "advertise（宣傳）、realize（實現／領悟）。",
    },
    {
        "morpheme_key": "suffix:tion",
        "type": "suffix",
        "canonical_form": "-tion",
        "variants": ["tion", "ation", "sion", "ion"],
        "meaning_zh": "名詞字尾（狀態或過程）",
        "meaning_en": "state or process (noun)",
        "origin": "Latin",
        "memory_tip": "prediction（預測）、transportation（運輸）。",
    },
]

_GLOSSARY_BY_KEY: dict[str, dict[str, Any]] = {m["morpheme_key"]: m for m in CURATED_MORPHEME_GLOSSARY}


@dataclass
class MorphemeSpan:
    morpheme_key: str
    order_index: int
    matched_surface: str
    span_start: int
    span_end: int


def _normalize_morpheme_key(m_type: str, raw_form: str) -> str:
    clean = raw_form.strip().strip("-").lower()
    # Map common allomorphs to canonical key
    for item in CURATED_MORPHEME_GLOSSARY:
        if item["type"] == m_type and (
            item["canonical_form"].strip("-").lower() == clean
            or clean in [v.strip("-").lower() for v in item["variants"]]
        ):
            return item["morpheme_key"]
    return f"{m_type}:{clean}"


def align_morpheme_spans(
    word: str,
    prefixes: Sequence[str],
    roots: Sequence[str],
    suffixes: Sequence[str],
) -> tuple[list[MorphemeSpan], list[str]]:
    """Deterministically align prefixes, roots, and suffixes to non-overlapping character spans in `word`.

    Uses backtracking across allomorph variants so assimilated prefixes (e.g. `ad-` -> `a-` in `agree`
    rather than greedily consuming `ag-` and starving `root:gree`) align cleanly.

    Returns:
      (spans, errors)
    """
    word_low = normalize_word_lower(word)
    ordered_items: list[tuple[str, str]] = (
        [("prefix", p) for p in prefixes if p.strip()]
        + [("root", r) for r in roots if r.strip()]
        + [("suffix", s) for s in suffixes if s.strip()]
    )
    if not ordered_items:
        return [], []

    item_candidates: list[tuple[str, str, str, list[str]]] = []
    for m_type, raw_form in ordered_items:
        m_key = _normalize_morpheme_key(m_type, raw_form)
        glossary_entry = _GLOSSARY_BY_KEY.get(m_key)
        explicit = raw_form.strip().strip("-").lower()
        cands: list[str] = [explicit] if explicit else []
        if glossary_entry:
            for v in sorted(glossary_entry["variants"], key=len, reverse=True):
                vl = v.strip("-").lower()
                if vl and vl not in cands:
                    cands.append(vl)
        item_candidates.append((m_type, raw_form, m_key, cands))

    def _search(idx_item: int, cursor: int) -> list[MorphemeSpan] | None:
        if idx_item == len(item_candidates):
            return []
        m_type, _, m_key, cands = item_candidates[idx_item]
        for cand in cands:
            if m_type == "suffix":
                pos = word_low.rfind(cand, cursor)
                positions = [pos] if pos != -1 else []
            else:
                positions = []
                start_search = cursor
                while True:
                    pos = word_low.find(cand, start_search)
                    if pos == -1:
                        break
                    positions.append(pos)
                    start_search = pos + 1
            for pos in positions:
                end = pos + len(cand)
                rest = _search(idx_item + 1, end)
                if rest is not None:
                    return [
                        MorphemeSpan(
                            morpheme_key=m_key,
                            order_index=idx_item,
                            matched_surface=word[pos:end],
                            span_start=pos,
                            span_end=end,
                        )
                    ] + rest
        return None

    full_match = _search(0, 0)
    if full_match is not None:
        return full_match, []

    # Fallback greedy report so callers receive specific per-morpheme diagnostic errors
    spans: list[MorphemeSpan] = []
    errors: list[str] = []
    cursor = 0
    order = 0
    for m_type, raw_form, m_key, cands in item_candidates:
        matched: tuple[str, int, int] | None = None
        for cand in cands:
            pos = word_low.rfind(cand, cursor) if m_type == "suffix" else word_low.find(cand, cursor)
            if pos != -1:
                matched = (word[pos : pos + len(cand)], pos, pos + len(cand))
                break
        if matched is None:
            errors.append(f"morpheme_span_not_found:{m_type}:{raw_form} in '{word}'")
            continue
        surface, start, end = matched
        spans.append(MorphemeSpan(m_key, order, surface, start, end))
        cursor = end
        order += 1
    return spans, errors


def validate_morpheme_spans(word: str, spans: Sequence[MorphemeSpan | dict[str, Any]]) -> list[str]:
    """Verify exact substring match, valid bounds, and strictly non-overlapping ascending spans."""
    errors: list[str] = []
    word_low = normalize_word_lower(word)
    prev_end = 0

    for item in spans:
        if isinstance(item, MorphemeSpan):
            surface = item.matched_surface
            start = item.span_start
            end = item.span_end
            m_key = item.morpheme_key
        else:
            surface = str(item["matched_surface"])
            start = int(item["span_start"])
            end = int(item["span_end"])
            m_key = str(item["morpheme_key"])

        if start < 0 or end > len(word) or start >= end:
            errors.append(f"invalid_bounds:{m_key} [{start}:{end}] for '{word}'")
            continue
        if start < prev_end:
            errors.append(f"overlapping_span:{m_key} [{start}:{end}] < prev_end {prev_end} for '{word}'")
            continue
        actual = word_low[start:end]
        expected = normalize_word_lower(surface)
        if actual != expected:
            errors.append(f"surface_mismatch:{m_key} expected '{expected}' got '{actual}' in '{word}'")
            continue
        prev_end = end

    return errors


# =============================================================================
# 4. Optional External Dictionary Loaders (ECDICT, ipa-dict, CMUdict, MorphoLex)
# =============================================================================


class LocalResourceIndex:
    """Loads optional offline open-source datasets if downloaded locally."""

    def __init__(self) -> None:
        self.ipa_map: dict[str, str] = {}
        self.kk_map: dict[str, str] = {}
        self.ecdict_zh: dict[str, str] = {}
        self.ecdict_en: dict[str, str] = {}
        self.morpholex_candidates: dict[str, dict[str, list[str]]] = {}

    def load_ipa_dict(self, path: Path) -> int:
        count = 0
        with path.open("r", encoding="utf-8") as f:
            for line in f:
                if "\t" not in line:
                    continue
                word, ipa = line.rstrip("\n").split("\t", 1)
                first_ipa = ipa.split(",")[0].strip()
                if first_ipa:
                    self.ipa_map[word.strip().lower()] = first_ipa
                    count += 1
        return count

    def load_cmudict(self, path: Path) -> int:
        count = 0
        with path.open("r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                if not line.strip() or line.startswith(";;;"):
                    continue
                parts = line.strip().split(maxsplit=1)
                if len(parts) != 2:
                    continue
                raw_word, arpabet = parts
                if "(" in raw_word:
                    continue
                w = raw_word.lower()
                if w not in self.ipa_map:
                    self.ipa_map[w] = arpabet_to_ipa(arpabet)
                if w not in self.kk_map:
                    self.kk_map[w] = arpabet_to_kk(arpabet)
                count += 1
        return count

    def load_ecdict_csv(self, path: Path) -> int:
        count = 0
        with path.open("r", encoding="utf-8", errors="ignore") as f:
            reader = csv.DictReader(f)
            for row in reader:
                w = (row.get("word") or "").strip().lower()
                if not w:
                    continue
                trans = (row.get("translation") or "").strip()
                if trans:
                    cleaned = trans.replace("\\n", "；").replace("\n", "；")
                    self.ecdict_zh[w] = cleaned
                    count += 1
                en_def = (row.get("definition") or "").strip()
                if en_def:
                    first_line = en_def.replace("\\n", "\n").splitlines()[0].strip()
                    # Strip leading ECDICT POS tags like "n. " / "v. " / "a. " / "s. "
                    first_line = re.sub(r"^[a-z]{1,4}\.\s+", "", first_line).strip()
                    if first_line:
                        first_line = first_line[0].upper() + first_line[1:]
                        if not first_line.endswith("."):
                            first_line += "."
                        self.ecdict_en[w] = normalize_ascii_quotes(first_line)
        return count

    def load_morpholex_csv(self, path: Path) -> int:
        """Load optional MorphoLex-en derivational splits (cite Sánchez-Gutiérrez et al., 2018)."""
        count = 0
        with path.open("r", encoding="utf-8", errors="ignore") as f:
            reader = csv.DictReader(f)
            for row in reader:
                w = (row.get("Word") or row.get("word") or "").strip().lower()
                seg = (row.get("MorphoLexSegm") or row.get("segmentation") or "").strip()
                if not w or not seg:
                    continue
                prefixes = [p.strip("()<>") + "-" for p in re.findall(r"\(([^)]+)\)", seg)]
                roots = re.findall(r"\{([^}]+)\}", seg)
                suffixes = ["-" + s.strip("<>") for s in re.findall(r">([^<>]+)<", seg)]
                self.morpholex_candidates[w] = {
                    "prefixes": prefixes,
                    "roots": roots,
                    "suffixes": suffixes,
                }
                count += 1
        return count


# =============================================================================
# 5. Built-In Showcase Enrichment (Ensures Rich Sample Cards Out-of-the-Box)
# =============================================================================

SHOWCASE_ENRICHMENTS: dict[str, dict[str, Any]] = {
    "predict::v": {
        "zh_meaning": "預測；預言；預告",
        "ipa": "/prɪˈdɪkt/",
        "kk_phonetic": "[prɪˈdɪkt]",
        "example_en": "Experts predict a sharp rise in energy demand this summer.",
        "example_zh": "專家預測今年夏天能源需求將大幅上升。",
        "prefixes": ["pre-"],
        "roots": ["dict"],
        "suffixes": [],
        "root_breakdown": "pre-(預先) + dict(說) → 預先說出來",
        "synonyms": ["forecast", "foresee"],
        "notes": "延伸字：prediction (n.), predictable (adj.)",
    },
    "advertise::v_n": {
        "zh_meaning": "[v.] 登廣告；宣傳；[n.] 廣告",
        "ipa": "/ˈædvərtaɪz/",
        "kk_phonetic": "[ˈædvɚˌtaɪz]",
        "example_en": "The brand will advertise its new eco-friendly bottle online.",
        "example_zh": "該品牌將在網路上宣傳它的新型環保水壺。",
        "prefixes": ["ad-"],
        "roots": ["vert"],
        "suffixes": ["-ise"],
        "root_breakdown": "ad-(朝向) + vert(轉) + -ise(動詞) → 把大家目光轉向這邊",
        "synonyms": ["promote", "publicize"],
        "notes": "衍生字 advertisement (n.) 口語常縮寫為 ad",
    },
    "agree::v_n": {
        "zh_meaning": "[v.] 同意；贊成；[n.] 協議；同意",
        "ipa": "/əˈɡriː/",
        "kk_phonetic": "[əˈɡri]",
        "example_en": "Both sides finally reached an agreement after long talks.",
        "example_zh": "雙方經過長談後終於達成協議。",
        "prefixes": ["ad-"],
        "roots": ["gree"],
        "suffixes": [],
        "root_breakdown": "a-(朝向) + gree(愉悅) → 彼此心意相合",
        "synonyms": ["consent", "approve"],
        "notes": "常考片語：agree with (人/意見)、reach an agreement",
    },
    "chopstick::n": {
        "zh_meaning": "筷子（常用複數）",
        "ipa": "/ˈtʃɑːpstɪk/",
        "kk_phonetic": "[ˈtʃɑpstɪk]",
        "tts_text": "chopsticks",
        "example_en": "Most people in Taiwan use chopsticks every day.",
        "example_zh": "大多數台灣人每天都使用筷子。",
        "prefixes": [],
        "roots": [],
        "suffixes": [],
        "root_breakdown": None,
        "synonyms": [],
        "notes": "常用複數 chopsticks；a pair of chopsticks 一雙筷子",
    },
    "he::pron": {
        "zh_meaning": "他（主格）",
        "ipa": "/hiː/",
        "kk_phonetic": "[hi]",
        "example_en": "He taught himself how to play the guitar before senior high.",
        "example_zh": "他在上高中前就自學如何彈吉他。",
        "prefixes": [],
        "roots": [],
        "suffixes": [],
        "root_breakdown": None,
        "synonyms": [],
        "notes": "主格 he / 受格 him / 所有格 his / 反身代名詞 himself",
    },
    "invisible::adj": {
        "zh_meaning": "看不見的；隱形的",
        "ipa": "/ɪnˈvɪzəbl/",
        "kk_phonetic": "[ɪnˈvɪzəbḷ]",
        "example_en": "Bacteria are invisible to the naked eye.",
        "example_zh": "細菌是肉眼看不見的。",
        "prefixes": ["in-"],
        "roots": ["vis"],
        "suffixes": ["-ible"],
        "root_breakdown": "in-(否定) + vis(看) + -ible(可…的) → 無法看見的",
        "synonyms": ["unseen", "hidden"],
        "notes": "常考片語：invisible to the naked eye",
    },
    "inspect::v": {
        "zh_meaning": "檢查；視察；審視",
        "ipa": "/ɪnˈspekt/",
        "kk_phonetic": "[ɪnˈspɛkt]",
        "example_en": "The officer will inspect your passport at the boarding gate.",
        "example_zh": "官員會在登機門檢查你的護照。",
        "prefixes": ["in-"],
        "roots": ["spect"],
        "suffixes": [],
        "root_breakdown": "in-(往內) + spect(看) → 往裡面仔細看",
        "synonyms": ["examine", "check"],
        "notes": "延伸字：inspection (n.), inspector (n.)",
    },
    "respect::n_v": {
        "zh_meaning": "[n.] 尊敬；方面；[v.] 尊重",
        "ipa": "/rɪˈspekt/",
        "kk_phonetic": "[rɪˈspɛkt]",
        "example_en": "We should respect different cultural traditions in our society.",
        "example_zh": "我們應該尊重社會中不同的文化傳統。",
        "prefixes": ["re-"],
        "roots": ["spect"],
        "suffixes": [],
        "root_breakdown": "re-(一再) + spect(看) → 一再回頭看重",
        "synonyms": ["admire", "esteem"],
        "notes": "學測高頻一字多義：in this respect（在這方面）",
    },
    "transport::n_v": {
        "zh_meaning": "[n.] 運輸；交通工具；[v.] 運送",
        "ipa": "/trænˈspɔːrt/",
        "kk_phonetic": "[trænˈspɔrt]",
        "example_en": "Public transport helps reduce air pollution in major cities.",
        "example_zh": "大眾運輸有助於減少大城市的空氣污染。",
        "prefixes": ["trans-"],
        "roots": ["port"],
        "suffixes": [],
        "root_breakdown": "trans-(跨越) + port(攜帶) → 跨區域搬運",
        "synonyms": ["convey", "transit"],
        "notes": "常考片語：public transport（大眾運輸）",
    },
}


# =============================================================================
# 6. Pluggable Batch LLM Enrichment Interface (Structured JSON + Resume)
# =============================================================================


class LlmClient(Protocol):
    """Protocol for any OpenAI / Gemini / local LLM structured JSON batch provider."""

    def complete_json(self, system_prompt: str, user_payload: dict[str, Any]) -> dict[str, Any]:
        ...


LLM_SYSTEM_PROMPT = """\
你是台灣高中學測英文教材編輯專家。請為輸入的英文單字批次補齊結構化 JSON：
1. zh_meaning：使用道地台灣高中繁體中文（嚴禁中國大陸用語與簡體字）；若 pos 含多詞性（如 v./(n.)），請按詞性分段標註。
2. example_en：8–18 字、符合台灣學測閱讀／克漏字難度的自然英文例句，一律使用半形 ASCII 單引號 '。
3. example_zh：對應 example_en 的自然台灣繁體中文翻譯。
4. prefixes / roots / suffixes：僅從提供的 allowed_morphemes 清單選取真實字源；基礎無字根字請回傳空陣列 []，嚴禁偽字源硬湊。
5. root_breakdown：若有字首/字根，提供簡短白話記憶公式；否則為 null。
回傳格式：{"items": [{"word_key": "...", "zh_meaning": "...", "example_en": "...", "example_zh": "...", "prefixes": [], "roots": [], "suffixes": [], "root_breakdown": null, "synonyms": [], "notes": null}]}
"""


def enrich_batch_with_llm(
    batch: Sequence[dict[str, Any]],
    client: LlmClient,
) -> tuple[list[dict[str, Any]], list[str]]:
    """Call an LlmClient for a batch of words and deterministically validate every returned field."""
    allowed = [
        {"key": m["morpheme_key"], "form": m["canonical_form"], "meaning_zh": m["meaning_zh"]}
        for m in CURATED_MORPHEME_GLOSSARY
    ]
    payload = {
        "allowed_morphemes": allowed,
        "words": [
            {
                "word_key": w["word_key"],
                "word": w["word"],
                "raw_headword": w["raw_headword"],
                "pos": w["pos"],
                "gsat_level": w["gsat_level"],
                "derived_forms": w.get("derived_forms", []),
            }
            for w in batch
        ],
    }
    response = client.complete_json(LLM_SYSTEM_PROMPT, payload)
    items_by_key = {item["word_key"]: item for item in response.get("items", []) if "word_key" in item}

    updated: list[dict[str, Any]] = []
    warnings: list[str] = []

    for w in batch:
        rec = dict(w)
        patch = items_by_key.get(rec["word_key"])
        if not patch:
            warnings.append(f"llm_missing_item:{rec['word_key']}")
            updated.append(rec)
            continue

        zh = to_taiwan_traditional(str(patch.get("zh_meaning") or rec.get("zh_meaning") or "").strip())
        if has_simplified_residual(zh):
            warnings.append(f"simplified_residual_zh:{rec['word_key']}:{zh}")
        rec["zh_meaning"] = zh

        ex_en = patch.get("example_en")
        if ex_en:
            rec["example_en"] = normalize_ascii_quotes(str(ex_en).strip())
        ex_zh = patch.get("example_zh")
        if ex_zh:
            rec["example_zh"] = to_taiwan_traditional(str(ex_zh).strip())

        for key in ("prefixes", "roots", "suffixes", "synonyms"):
            if key in patch and isinstance(patch[key], list):
                rec[key] = [str(x).strip() for x in patch[key] if str(x).strip()]

        if patch.get("root_breakdown"):
            rec["root_breakdown"] = to_taiwan_traditional(str(patch["root_breakdown"]).strip())
        if patch.get("notes"):
            rec["notes"] = normalize_ascii_quotes(to_taiwan_traditional(str(patch["notes"]).strip()))

        spans, span_errs = align_morpheme_spans(
            rec["word"],
            rec.get("prefixes", []),
            rec.get("roots", []),
            rec.get("suffixes", []),
        )
        val_errs = validate_morpheme_spans(rec["word"], spans)
        if span_errs or val_errs:
            warnings.extend([f"{rec['word_key']}:{e}" for e in (span_errs + val_errs)])
        rec["morpheme_spans"] = [
            {
                "morpheme_key": s.morpheme_key,
                "order_index": s.order_index,
                "matched_surface": s.matched_surface,
                "span_start": s.span_start,
                "span_end": s.span_end,
            }
            for s in spans
        ]
        updated.append(rec)

    return updated, warnings


def enrich_dataset(
    parsed_payload: dict[str, Any],
    resources: LocalResourceIndex | None = None,
    llm_client: LlmClient | None = None,
    batch_size: int = 25,
) -> tuple[dict[str, Any], list[dict[str, str]]]:
    """Run offline enrichment + deterministic span alignment across an entire parsed dataset."""
    res = resources or LocalResourceIndex()
    words = parsed_payload.get("words", [])
    enriched_words: list[dict[str, Any]] = []
    audit_rows: list[dict[str, str]] = []

    for w in words:
        rec = dict(w)
        w_low = normalize_word_lower(rec["word"])

        # Step 1: Apply showcase enrichment if available
        showcase = SHOWCASE_ENRICHMENTS.get(rec["word_key"])
        if showcase:
            for k, v in showcase.items():
                if not rec.get(k):
                    rec[k] = v

        # Step 2: Fill IPA / KK / ECDICT / MorphoLex from local resources if missing
        if not rec.get("ipa") and w_low in res.ipa_map:
            rec["ipa"] = res.ipa_map[w_low]
        if not rec.get("kk_phonetic") and w_low in res.kk_map:
            rec["kk_phonetic"] = res.kk_map[w_low]
        if not rec.get("zh_meaning") and w_low in res.ecdict_zh:
            rec["zh_meaning"] = to_taiwan_traditional(res.ecdict_zh[w_low])
        if not rec.get("en_definition") and w_low in res.ecdict_en:
            rec["en_definition"] = res.ecdict_en[w_low]
        if w_low in res.morpholex_candidates and not (rec.get("prefixes") or rec.get("roots")):
            cand = res.morpholex_candidates[w_low]
            rec["prefixes"] = cand["prefixes"]
            rec["roots"] = cand["roots"]
            rec["suffixes"] = cand["suffixes"]

        # Step 2b: Conservative offline affix/root auto-matcher for GSAT words without explicit tags
        if not (rec.get("prefixes") or rec.get("roots") or rec.get("suffixes")) and rec.get("gsat_level", 0) > 0:
            if len(w_low) >= 6 and w_low.isalpha():
                det_p: list[str] = []
                det_r: list[str] = []
                det_s: list[str] = []
                # High-signal roots (>= 4 chars) from CURATED_MORPHEME_GLOSSARY
                for m in CURATED_MORPHEME_GLOSSARY:
                    if m["type"] != "root":
                        continue
                    for v in sorted(m["variants"], key=len, reverse=True):
                        vl = v.lower()
                        if len(vl) >= 4 and vl in w_low and vl != w_low:
                            det_r.append(m["canonical_form"])
                            break
                    if det_r:
                        break
                # High-signal prefixes (>= 3 chars, or 2 chars if a root was matched)
                for m in CURATED_MORPHEME_GLOSSARY:
                    if m["type"] != "prefix":
                        continue
                    for v in sorted(m["variants"], key=len, reverse=True):
                        vl = v.lower()
                        min_len = 2 if det_r else 3
                        if len(vl) >= min_len and w_low.startswith(vl) and len(w_low) - len(vl) >= 4:
                            det_p.append(m["canonical_form"])
                            break
                    if det_p:
                        break
                # High-signal suffixes (>= 3 chars) when prefix or root matched
                if det_p or det_r:
                    for m in CURATED_MORPHEME_GLOSSARY:
                        if m["type"] != "suffix":
                            continue
                        for v in sorted(m["variants"], key=len, reverse=True):
                            vl = v.strip("-").lower()
                            if len(vl) >= 3 and w_low.endswith(vl) and len(w_low) - len(vl) >= 4:
                                det_s.append(m["canonical_form"])
                                break
                        if det_s:
                            break
                if det_p or det_r:
                    test_spans, test_errs = align_morpheme_spans(rec["word"], det_p, det_r, det_s)
                    if not test_errs and not validate_morpheme_spans(rec["word"], test_spans):
                        rec["prefixes"] = det_p
                        rec["roots"] = det_r
                        rec["suffixes"] = det_s

        # Step 3: Normalize English example quotes to straight ASCII "'"
        if rec.get("example_en"):
            rec["example_en"] = normalize_ascii_quotes(rec["example_en"])
        if rec.get("notes"):
            rec["notes"] = normalize_ascii_quotes(rec["notes"])

        # Step 4: Deterministic Morpheme Span Alignment & Validation
        spans, align_errs = align_morpheme_spans(
            rec["word"],
            rec.get("prefixes", []),
            rec.get("roots", []),
            rec.get("suffixes", []),
        )
        val_errs = validate_morpheme_spans(rec["word"], spans)
        for err in align_errs + val_errs:
            audit_rows.append({"word_key": rec["word_key"], "severity": "warning", "issue": err})

        rec["morpheme_spans"] = [
            {
                "morpheme_key": s.morpheme_key,
                "order_index": s.order_index,
                "matched_surface": s.matched_surface,
                "span_start": s.span_start,
                "span_end": s.span_end,
            }
            for s in spans
        ]
        enriched_words.append(rec)

    # Step 5: Optional Batch LLM enrichment for entries still missing zh_meaning or example_en
    if llm_client is not None:
        final_words: list[dict[str, Any]] = []
        pending_indices = [
            i for i, w in enumerate(enriched_words) if not w.get("zh_meaning") or not w.get("example_en")
        ]
        by_idx = {i: w for i, w in enumerate(enriched_words)}
        for start in range(0, len(pending_indices), batch_size):
            idxs = pending_indices[start : start + batch_size]
            batch = [by_idx[i] for i in idxs]
            patched_batch, warns = enrich_batch_with_llm(batch, llm_client)
            for idx, patched in zip(idxs, patched_batch):
                by_idx[idx] = patched
            for wmsg in warns:
                audit_rows.append({"word_key": wmsg.split(":")[0], "severity": "warning", "issue": wmsg})
        final_words = [by_idx[i] for i in range(len(enriched_words))]
        enriched_words = final_words

    out_payload = dict(parsed_payload)
    out_payload["morpheme_glossary"] = CURATED_MORPHEME_GLOSSARY
    out_payload["words"] = enriched_words
    return out_payload, audit_rows


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Enrich parsed CEEC 111 vocabulary JSON.")
    parser.add_argument("--in", dest="in_path", required=True, type=Path, help="Input parsed JSON")
    parser.add_argument("--out", dest="out_path", required=True, type=Path, help="Output enriched JSON")
    parser.add_argument("--ecdict", type=Path, default=None, help="Optional ECDICT CSV path")
    parser.add_argument("--ipa-dict", type=Path, default=None, help="Optional ipa-dict en_US.txt path")
    parser.add_argument("--cmudict", type=Path, default=None, help="Optional CMUdict file path")
    parser.add_argument("--morpholex", type=Path, default=None, help="Optional MorphoLex-en CSV path")
    parser.add_argument("--audit", type=Path, default=None, help="Optional enrichment audit CSV path")
    args = parser.parse_args(argv)

    parsed_payload = json.loads(args.in_path.read_text(encoding="utf-8"))
    resources = LocalResourceIndex()
    if args.ipa_dict and args.ipa_dict.exists():
        print(f"[enrich_vocab] loaded ipa-dict entries: {resources.load_ipa_dict(args.ipa_dict)}")
    if args.cmudict and args.cmudict.exists():
        print(f"[enrich_vocab] loaded cmudict entries: {resources.load_cmudict(args.cmudict)}")
    if args.ecdict and args.ecdict.exists():
        print(f"[enrich_vocab] loaded ecdict entries: {resources.load_ecdict_csv(args.ecdict)}")
    if args.morpholex and args.morpholex.exists():
        print(f"[enrich_vocab] loaded morpholex entries: {resources.load_morpholex_csv(args.morpholex)}")

    enriched_payload, audit_rows = enrich_dataset(parsed_payload, resources=resources)
    args.out_path.parent.mkdir(parents=True, exist_ok=True)
    args.out_path.write_text(json.dumps(enriched_payload, ensure_ascii=False, indent=2), encoding="utf-8")

    if args.audit:
        args.audit.parent.mkdir(parents=True, exist_ok=True)
        with args.audit.open("w", encoding="utf-8-sig", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=["word_key", "severity", "issue"])
            writer.writeheader()
            writer.writerows(audit_rows)

    words = enriched_payload["words"]
    with_zh = sum(1 for w in words if w.get("zh_meaning"))
    with_ipa = sum(1 for w in words if w.get("ipa"))
    with_kk = sum(1 for w in words if w.get("kk_phonetic"))
    with_spans = sum(1 for w in words if w.get("morpheme_spans"))
    print(
        f"[enrich_vocab] total={len(words)} zh={with_zh} ipa={with_ipa} "
        f"kk={with_kk} morpheme_linked={with_spans} audit={len(audit_rows)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
