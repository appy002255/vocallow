"""Parse CEEC GSAT English vocabulary questions (一、詞彙題) and link to seed SQLite.

Supports official CEEC exam PDFs + answer PDFs (e.g., 115_en_exam.pdf + 115_en_ans.pdf).
Extracts Q1-Q10 (or Q1-Q15 for older years), cleans hyphen wraps and curly quotes,
lemmatizes option words to match `words.word_key` in `gsat_vocab_seed.sqlite`,
and populates the `word_exam_questions` table.
"""

from __future__ import annotations

import argparse
import json
import re
import sqlite3
from pathlib import Path
from typing import Any

from pypdf import PdfReader


def clean_exam_text(text: str) -> str:
    text = text.replace("\u2019", "'").replace("\u2018", "'").replace("\u201c", '"').replace("\u201d", '"')
    # Fix PDF spacing around hyphens like "well -qualified", "newly- crowned", "passers -by"
    text = re.sub(r"\s*-\s*", "-", text)
    # Normalize blank marker to consistent ______
    text = re.sub(r"_{3,}", "______", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def parse_answer_pdf(ans_pdf: Path) -> dict[int, str]:
    reader = PdfReader(str(ans_pdf))
    full_text = "\n".join(page.extract_text() or "" for page in reader.pages)
    answers: dict[int, str] = {}
    for m in re.finditer(r"(?<!\d)(\d{1,2})\s+([A-J])(?![A-Za-z])", full_text):
        qno = int(m.group(1))
        ans = m.group(2).upper()
        if 1 <= qno <= 20 and qno not in answers:
            answers[qno] = ans
    return answers


def parse_vocab_section(exam_pdf: Path, ans_pdf: Path, year: int) -> list[dict[str, Any]]:
    answers = parse_answer_pdf(ans_pdf)
    reader = PdfReader(str(exam_pdf))
    pages_text = "\n".join((reader.pages[i].extract_text() or "") for i in range(min(4, len(reader.pages))))

    # Isolate Section 1: 一、詞彙題 ... 二、綜合測驗
    start_m = re.search(r"一\s*、\s*詞\s*彙\s*題", pages_text)
    end_m = re.search(r"二\s*、\s*綜\s*合\s*測\s*驗", pages_text)
    if not start_m:
        raise ValueError(f"Could not locate 詞彙題 section in {exam_pdf}")
    section_text = pages_text[start_m.end() : end_m.start() if end_m else len(pages_text)]

    # Remove header/footer noise lines
    cleaned_lines = []
    for line in section_text.splitlines():
        s = line.strip()
        if not s:
            continue
        if re.match(r"^(第\s*\d+\s*頁|共\s*\d+\s*頁|-\s*\d+\s*-|說明|請記得|1\d\d年學測|英文考科)", s):
            continue
        cleaned_lines.append(s)
    blob = " ".join(cleaned_lines)

    # Split by question numbers "1. ", "2. ", ... "15. "
    q_pattern = re.compile(
        r"(?<!\d)(\d{1,2})\.\s+(.*?)\s*"
        r"\(A\)\s*([A-Za-z\-']+)\s+"
        r"\(B\)\s*([A-Za-z\-']+)\s+"
        r"\(C\)\s*([A-Za-z\-']+)\s+"
        r"\(D\)\s*([A-Za-z\-']+)",
        re.S,
    )

    questions: list[dict[str, Any]] = []
    for m in q_pattern.finditer(blob):
        qno = int(m.group(1))
        stem = clean_exam_text(m.group(2))
        opts = [m.group(3).strip(), m.group(4).strip(), m.group(5).strip(), m.group(6).strip()]
        ans_label = answers.get(qno, "")
        if not ans_label or ans_label not in ("A", "B", "C", "D"):
            continue
        questions.append(
            {
                "exam_year": year,
                "section": "詞彙題",
                "question_no": qno,
                "stem_en": stem,
                "options": [
                    {"label": "A", "word": opts[0]},
                    {"label": "B", "word": opts[1]},
                    {"label": "C", "word": opts[2]},
                    {"label": "D", "word": opts[3]},
                ],
                "answer_label": ans_label,
                "answer_word": opts["ABCD".index(ans_label)],
            }
        )
    return questions


def generate_lemma_candidates(surface: str) -> list[str]:
    w = surface.lower().strip()
    cands = [w]
    if w.endswith("ies") and len(w) > 4:
        cands.append(w[:-3] + "y")
    if w.endswith("ied") and len(w) > 4:
        cands.append(w[:-3] + "y")
    if w.endswith("es") and len(w) > 3:
        cands.append(w[:-2])
    if w.endswith("s") and not w.endswith("ss") and len(w) > 3:
        cands.append(w[:-1])
    if w.endswith("ed") and len(w) > 4:
        cands.append(w[:-2])
        cands.append(w[:-1])
        if len(w) > 5 and w[-3] == w[-4]:
            cands.append(w[:-3])
    if w.endswith("ing") and len(w) > 5:
        cands.append(w[:-3])
        cands.append(w[:-3] + "e")
        if len(w) > 6 and w[-4] == w[-5]:
            cands.append(w[:-4])
    if w.endswith("ily") and len(w) > 5:
        cands.append(w[:-3] + "y")
    if w.endswith("ally") and len(w) > 6:
        cands.append(w[:-2])
    if w.endswith("ly") and len(w) > 4:
        cands.append(w[:-2])
        cands.append(w[:-2] + "e")
    return cands


def load_word_lookup(db_path: Path) -> dict[str, str]:
    """Map lowercase headword / variant / derived form -> word_key."""
    conn = sqlite3.connect(str(db_path))
    lookup: dict[str, str] = {}
    try:
        rows = conn.execute(
            "SELECT word_key, word, variants_json, derived_forms_json FROM words WHERE is_active = 1"
        ).fetchall()
        for word_key, word, variants_json, derived_json in rows:
            base = word.lower().replace("(s)", "").strip()
            lookup.setdefault(base, word_key)
            lookup.setdefault(word.lower(), word_key)
            for raw_json in (variants_json, derived_json):
                try:
                    arr = json.loads(raw_json or "[]")
                except json.JSONDecodeError:
                    arr = []
                for item in arr:
                    if isinstance(item, str):
                        lookup.setdefault(item.lower(), word_key)
                    elif isinstance(item, dict) and item.get("word"):
                        lookup.setdefault(str(item["word"]).lower(), word_key)
    finally:
        conn.close()
    return lookup


def link_questions_to_db(db_path: Path, questions: list[dict[str, Any]]) -> dict[str, int]:
    lookup = load_word_lookup(db_path)
    conn = sqlite3.connect(str(db_path))
    inserted = 0
    matched_words = 0
    unmatched_options: list[str] = []
    try:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS word_exam_questions (
                id             INTEGER PRIMARY KEY AUTOINCREMENT,
                word_key       TEXT NOT NULL REFERENCES words(word_key) ON DELETE CASCADE,
                exam_year      INTEGER NOT NULL,
                section        TEXT NOT NULL,
                question_no    INTEGER NOT NULL,
                role           TEXT NOT NULL CHECK (role IN ('answer', 'option', 'stem')),
                target_surface TEXT NOT NULL,
                stem_en        TEXT NOT NULL,
                options_json   TEXT NOT NULL,
                answer_label   TEXT NOT NULL,
                explanation_zh TEXT NOT NULL DEFAULT '',
                UNIQUE(word_key, exam_year, section, question_no)
            );
            """
        )
        conn.execute(
            "CREATE INDEX IF NOT EXISTS idx_word_exam_word_key ON word_exam_questions(word_key, exam_year DESC);"
        )

        for q in questions:
            opts_json = json.dumps(q["options"], ensure_ascii=False)
            for opt in q["options"]:
                surface = opt["word"]
                role = "answer" if opt["label"] == q["answer_label"] else "option"
                matched_key = None
                for cand in generate_lemma_candidates(surface):
                    if cand in lookup:
                        matched_key = lookup[cand]
                        break
                if not matched_key:
                    unmatched_options.append(f"{q['exam_year']}#{q['question_no']}:{surface}")
                    continue
                matched_words += 1
                exp = (
                    f"{q['exam_year']} 學年度學測英文第 {q['question_no']} 題（{q['section']}）："
                    f"正解 ({q['answer_label']}) {q['answer_word']}。"
                )
                conn.execute(
                    """
                    INSERT INTO word_exam_questions (
                        word_key, exam_year, section, question_no, role,
                        target_surface, stem_en, options_json, answer_label, explanation_zh
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(word_key, exam_year, section, question_no) DO UPDATE SET
                        role = excluded.role,
                        target_surface = excluded.target_surface,
                        stem_en = excluded.stem_en,
                        options_json = excluded.options_json,
                        answer_label = excluded.answer_label,
                        explanation_zh = excluded.explanation_zh
                    """,
                    (
                        matched_key,
                        q["exam_year"],
                        q["section"],
                        q["question_no"],
                        role,
                        surface,
                        q["stem_en"],
                        opts_json,
                        q["answer_label"],
                        exp,
                    ),
                )
                inserted += 1
        conn.commit()
    finally:
        conn.close()

    return {
        "questions_parsed": len(questions),
        "word_links_inserted": inserted,
        "unmatched_count": len(unmatched_options),
        "unmatched_samples": unmatched_options[:10],
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Parse CEEC GSAT English exam PDFs into SQLite.")
    parser.add_argument("--exams-dir", default="tools/vocab_etl/data/exams")
    parser.add_argument("--db", default="tools/vocab_etl/data/output/gsat_vocab_seed.sqlite")
    parser.add_argument("--out-json", default="tools/vocab_etl/data/output/ceec_exam_questions.json")
    args = parser.parse_args()

    exams_dir = Path(args.exams_dir)
    all_questions: list[dict[str, Any]] = []
    for exam_pdf in sorted(exams_dir.glob("*_en_exam.pdf"), reverse=True):
        year_m = re.match(r"(\d+)_en_exam\.pdf", exam_pdf.name)
        if not year_m:
            continue
        year = int(year_m.group(1))
        ans_pdf = exams_dir / f"{year}_en_ans.pdf"
        if not ans_pdf.exists():
            continue
        qs = parse_vocab_section(exam_pdf, ans_pdf, year)
        all_questions.extend(qs)

    out_json = Path(args.out_json)
    out_json.parent.mkdir(parents=True, exist_ok=True)
    out_json.write_text(json.dumps(all_questions, ensure_ascii=False, indent=2), encoding="utf-8")

    stats = link_questions_to_db(Path(args.db), all_questions)
    print(json.dumps(stats, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
