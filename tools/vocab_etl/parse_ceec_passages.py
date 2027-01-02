"""Parse CEEC GSAT 106-115 Cloze (二、綜合測驗) & Fill-in-the-Blank (三、文意選填) PDFs.

Outputs 5 two-year raw JSON shards into tools/vocab_etl/data/passages/:
  raw_106_107.json .. raw_114_115.json
Total expected: 25 Cloze passages (125 blanks) + 10 Fill-in-the-Blank passages (100 blanks).
"""

from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any

from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[2]
EXAMS_DIR = ROOT / "tools" / "vocab_etl" / "data" / "exams"
OUT_DIR = ROOT / "tools" / "vocab_etl" / "data" / "passages"

NOISE_LINE_RE = re.compile(
    r"^(第\s*\d+\s*頁|共\s*\d+\s*頁|-\s*\d+\s*-|1\d\d年學測|英\s*文\s*考\s*科|請記得|說明[：:]|※)"
)


def clean_text(text: str) -> str:
    text = (
        text.replace("\u2019", "'")
        .replace("\u2018", "'")
        .replace("\u201c", '"')
        .replace("\u201d", '"')
        .replace("\u2014", " — ")
        .replace("\u2013", "-")
    )
    # Fix PDF spacing around hyphens like "modern -day", "mid -afternoon", "circle-within-a-circle"
    text = re.sub(r"\s+-\s*", "-", text)
    text = re.sub(r"\s*-\s+", "-", text)
    # Collapse spaces inside lines, preserve paragraph breaks
    lines = [re.sub(r"[ \t]+", " ", ln).strip() for ln in text.splitlines()]
    return "\n".join(ln for ln in lines if ln)


def strip_noise_lines(text: str) -> str:
    kept = []
    for raw_ln in text.splitlines():
        s = raw_ln.strip()
        if not s:
            continue
        if NOISE_LINE_RE.match(s):
            continue
        kept.append(s)
    return "\n".join(kept)


def parse_answer_pdf(ans_pdf: Path) -> dict[int, str]:
    reader = PdfReader(str(ans_pdf))
    full_text = "\n".join(page.extract_text() or "" for page in reader.pages)
    answers: dict[int, str] = {}
    for m in re.finditer(r"(?<!\d)(\d{1,2})\s+([A-J])(?![A-Za-z])", full_text):
        qno = int(m.group(1))
        ans = m.group(2).upper()
        if 1 <= qno <= 60 and qno not in answers:
            answers[qno] = ans
    return answers


def inject_blank_markers(body: str, start_q: int, end_q: int) -> str:
    # Join broken lines into clean paragraphs/sentences, then replace blank numbers
    joined = re.sub(r"\s+", " ", body).strip()
    for qno in range(start_q, end_q + 1):
        # Match standalone question number (e.g. " 16 " or " 16." / " 16," / start)
        pat = re.compile(rf"(?<![A-Za-z0-9]){qno}(?=\s|[.,;:!?\)\"'\u201d—-])")
        joined, n = pat.subn(f"{{{{{qno}}}}}", joined, count=1)
        if n == 0:
            raise ValueError(f"Could not find blank marker for Q{qno} in passage")
    return joined


def parse_cloze_section(
    sec2_text: str, year: int, answers: dict[int, str]
) -> list[dict[str, Any]]:
    # Find each "第 X 至 Y 題為題組"
    group_re = re.compile(r"第\s*(\d{1,2})\s*至\s*(\d{1,2})\s*題為題組")
    matches = list(group_re.finditer(sec2_text))
    passages: list[dict[str, Any]] = []

    for idx, gm in enumerate(matches):
        start_q = int(gm.group(1))
        end_q = int(gm.group(2))
        chunk_start = gm.end()
        chunk_end = matches[idx + 1].start() if idx + 1 < len(matches) else len(sec2_text)
        chunk = sec2_text[chunk_start:chunk_end]

        # Split passage body from options starting at "{start_q}."
        first_q_m = re.search(rf"(?<!\d){start_q}\.\s*\(A\)", chunk)
        if not first_q_m:
            raise ValueError(f"{year} Cloze Q{start_q}-{end_q}: options block not found")
        body_raw = clean_text(chunk[: first_q_m.start()])
        opts_raw = clean_text(chunk[first_q_m.start() :])

        passage_en = inject_blank_markers(body_raw, start_q, end_q)

        # Parse each question: "16. (A) ... (B) ... (C) ... (D) ..."
        q_re = re.compile(
            r"(?<!\d)(\d{1,2})\.\s*\(A\)\s*(.*?)\s*\(B\)\s*(.*?)\s*\(C\)\s*(.*?)\s*\(D\)\s*(.*?)(?=(?:\s+\d{1,2}\.\s*\(A\))|$)",
            re.S,
        )
        blanks: list[dict[str, Any]] = []
        for qm in q_re.finditer(re.sub(r"\s+", " ", opts_raw)):
            qno = int(qm.group(1))
            if not (start_q <= qno <= end_q):
                continue
            opts = [
                {"label": "A", "text": qm.group(2).strip()},
                {"label": "B", "text": qm.group(3).strip()},
                {"label": "C", "text": qm.group(4).strip()},
                {"label": "D", "text": qm.group(5).strip()},
            ]
            ans = answers.get(qno, "")
            if ans not in ("A", "B", "C", "D"):
                raise ValueError(f"{year} Cloze Q{qno}: invalid answer '{ans}'")
            blanks.append(
                {
                    "question_no": qno,
                    "options": opts,
                    "answer_label": ans,
                }
            )

        if len(blanks) != (end_q - start_q + 1):
            raise ValueError(
                f"{year} Cloze Q{start_q}-{end_q}: expected {end_q - start_q + 1} blanks, got {len(blanks)}"
            )

        passages.append(
            {
                "id": f"cloze_{year}_{start_q}_{end_q}",
                "exam_year": year,
                "section": "綜合測驗",
                "start_q": start_q,
                "end_q": end_q,
                "passage_en": passage_en,
                "blanks": blanks,
            }
        )
    return passages


def parse_fill_blank_section(
    sec3_text: str, year: int, answers: dict[int, str]
) -> dict[str, Any]:
    gm = re.search(r"第\s*(\d{1,2})\s*至\s*(\d{1,2})\s*題為題組", sec3_text)
    if not gm:
        raise ValueError(f"{year} Fill-Blank: group header not found")
    start_q = int(gm.group(1))
    end_q = int(gm.group(2))
    rest = sec3_text[gm.end() :]

    bank_start_m = re.search(r"\(A\)\s*[A-Za-z]", rest)
    if not bank_start_m:
        raise ValueError(f"{year} Fill-Blank: (A)..(J) word bank not found")

    body_raw = clean_text(rest[: bank_start_m.start()])
    bank_raw = re.sub(r"\s+", " ", clean_text(rest[bank_start_m.start() :])).strip()

    passage_en = inject_blank_markers(body_raw, start_q, end_q)

    # Parse (A) word ... (J) word (allowing optional whitespace inside parentheses like "( I )" or "(J )")
    item_re = re.compile(
        r"\(\s*([A-J])\s*\)\s*([A-Za-z][A-Za-z\-'\s]*?)(?=\s*(?:\(\s*[A-J]\s*\)|[\u4e00-\u9fff]|$))"
    )
    word_bank: list[dict[str, str]] = []
    for im in item_re.finditer(bank_raw):
        word_bank.append({"label": im.group(1), "text": im.group(2).strip()})

    if len(word_bank) != 10:
        raise ValueError(
            f"{year} Fill-Blank: expected 10 word-bank options, got {len(word_bank)} from: {bank_raw}"
        )

    blanks: list[dict[str, Any]] = []
    for qno in range(start_q, end_q + 1):
        ans = answers.get(qno, "")
        if ans not in "ABCDEFGHIJ":
            raise ValueError(f"{year} Fill-Blank Q{qno}: invalid answer '{ans}'")
        blanks.append(
            {
                "question_no": qno,
                "answer_label": ans,
            }
        )

    return {
        "id": f"fill_{year}_{start_q}_{end_q}",
        "exam_year": year,
        "section": "文意選填",
        "start_q": start_q,
        "end_q": end_q,
        "passage_en": passage_en,
        "word_bank": word_bank,
        "blanks": blanks,
    }


def parse_year(year: int) -> list[dict[str, Any]]:
    exam_pdf = EXAMS_DIR / f"{year}_en_exam.pdf"
    ans_pdf = EXAMS_DIR / f"{year}_en_ans.pdf"
    answers = parse_answer_pdf(ans_pdf)

    reader = PdfReader(str(exam_pdf))
    full_text = "\n".join(
        strip_noise_lines(reader.pages[i].extract_text() or "")
        for i in range(min(8, len(reader.pages)))
    )

    m2 = re.search(r"二\s*、\s*綜\s*合\s*測\s*驗", full_text)
    m3 = re.search(r"三\s*、\s*文\s*意\s*選\s*填", full_text)
    m4 = re.search(r"四\s*、\s*(?:篇\s*章\s*結\s*構|閱\s*讀\s*測\s*驗)", full_text)
    if not (m2 and m3 and m4):
        raise ValueError(f"{year}: missing section headers (m2={bool(m2)}, m3={bool(m3)}, m4={bool(m4)})")

    sec2 = full_text[m2.end() : m3.start()]
    sec3 = full_text[m3.end() : m4.start()]

    cloze_list = parse_cloze_section(sec2, year, answers)
    fill_item = parse_fill_blank_section(sec3, year, answers)
    return [*cloze_list, fill_item]


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    all_items: list[dict[str, Any]] = []
    for yr in range(106, 116):
        yr_items = parse_year(yr)
        cloze_cnt = sum(1 for x in yr_items if x["section"] == "綜合測驗")
        fill_cnt = sum(1 for x in yr_items if x["section"] == "文意選填")
        blanks_cnt = sum(len(x["blanks"]) for x in yr_items)
        print(f"{yr}: {cloze_cnt} cloze + {fill_cnt} fill-blank ({blanks_cnt} blanks)")
        all_items.extend(yr_items)

    pairs = [
        ("raw_106_107.json", (106, 107)),
        ("raw_108_109.json", (108, 109)),
        ("raw_110_111.json", (110, 111)),
        ("raw_112_113.json", (112, 113)),
        ("raw_114_115.json", (114, 115)),
    ]
    for fname, yrs in pairs:
        shard = [x for x in all_items if x["exam_year"] in yrs]
        (OUT_DIR / fname).write_text(
            json.dumps(shard, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        print(f"Wrote {fname}: {len(shard)} passages")

    total_blanks = sum(len(x["blanks"]) for x in all_items)
    print(f"TOTAL: {len(all_items)} passages, {total_blanks} blanks")


if __name__ == "__main__":
    main()
