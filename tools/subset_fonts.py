#!/usr/bin/env python3
"""Subset NotoSansTC-Medium.otf and NotoSansTC-Bold.otf to only glyphs used in
GXTRO Vocallow (all Dart UI files + 6,166-word gsat_vocab_web.json + ASCII/IPA/CJK punctuation).

Backs up original full fonts to `tools/font_backup/` before overwriting in place.
"""

from __future__ import annotations

import shutil
from pathlib import Path
from fontTools.subset import Options, Subsetter, load_font, save_font


def collect_unicodes(root: Path) -> set[int]:
    chars: set[str] = set()

    # 1. Scan all Dart source files
    for dart_file in (root / "app" / "lib").rglob("*.dart"):
        chars.update(dart_file.read_text(encoding="utf-8", errors="ignore"))

    # 2. Scan the full 6,166-word Web JSON bundle (meanings, examples, 10-year exams, morphemes)
    web_json = root / "app" / "assets" / "db" / "gsat_vocab_web.json"
    if web_json.exists():
        chars.update(web_json.read_text(encoding="utf-8", errors="ignore"))

    # 3. Scan landing page HTML just in case
    for html_file in (root / "site").glob("*.html"):
        chars.update(html_file.read_text(encoding="utf-8", errors="ignore"))

    # 4. Extra UI / Calendar / Phonetic safety characters
    extra_ui = (
        "已學會重點收藏連續天數查看清單日曆月年週一二三四五六日累計總計本月複習打卡紀錄"
        "詞幹字首字根字尾音節結構同源字族歷屆學測真題隨機考題測驗錯題轉成字卡"
        "０１２３４５６７８９，。、；：？！（）「」『』【】《》—…·•›‹→←✓✕"
    )
    chars.update(extra_ui)

    unicodes = {ord(ch) for ch in chars if ord(ch) >= 0x20}

    # Add standard ASCII + Latin-1 + IPA + General Punctuation + CJK Punctuation ranges
    for start, end in [
        (0x0020, 0x007E),  # Basic Latin
        (0x00A0, 0x00FF),  # Latin-1 Supplement
        (0x0250, 0x02FF),  # IPA Extensions & Spacing Modifiers
        (0x2000, 0x206F),  # General Punctuation
        (0x3000, 0x303F),  # CJK Symbols & Punctuation
        (0xFF00, 0xFF60),  # Fullwidth ASCII/Punctuation
    ]:
        unicodes.update(range(start, end + 1))

    return unicodes


def subset_font_file(src_path: Path, backup_dir: Path, unicodes: set[int]) -> tuple[int, int]:
    backup_dir.mkdir(parents=True, exist_ok=True)
    backup_path = backup_dir / src_path.name
    if not backup_path.exists():
        shutil.copy2(src_path, backup_path)

    before_size = backup_path.stat().st_size
    font = load_font(str(backup_path), Options())

    options = Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.drop_tables += ["DSIG"]
    options.notdef_outline = True

    subsetter = Subsetter(options=options)
    subsetter.populate(unicodes=unicodes)
    subsetter.subset(font)

    save_font(font, str(src_path), options)
    after_size = src_path.stat().st_size
    return before_size, after_size


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    unicodes = collect_unicodes(root)
    print(f"Collected {len(unicodes)} unique Unicode codepoints.")

    fonts_dir = root / "app" / "assets" / "fonts"
    backup_dir = root / "tools" / "font_backup"

    total_before = 0
    total_after = 0
    for name in ("NotoSansTC-Medium.otf", "NotoSansTC-Bold.otf"):
        p = fonts_dir / name
        if not p.exists():
            continue
        before, after = subset_font_file(p, backup_dir, unicodes)
        total_before += before
        total_after += after
        print(
            f"  {name}: {before / 1048576:.2f} MB -> {after / 1048576:.2f} MB "
            f"(saved {(before - after) / 1048576:.2f} MB)"
        )

    print(
        f"Total fonts: {total_before / 1048576:.2f} MB -> {total_after / 1048576:.2f} MB "
        f"(-{(1 - total_after / max(total_before, 1)) * 100:.1f}%)"
    )


if __name__ == "__main__":
    main()
