"""Apply Round 3 polish fixes: KK primary stress clusters, quoted en_definitions, and residual OpenCC examples."""
from __future__ import annotations

import json
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB_PATH = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"

ONSET_CLUSTERS = (
    "str", "spr", "skr", "spl",
    "st", "sp", "sk", "sm", "sn", "sw", "sl",
    "tr", "dr", "pr", "br", "kr", "fr", "θr",
    "pl", "bl", "kl", "fl",
    "tw", "kw",
)


def _fix_kk_primary_cluster(kk: str, ipa: str) -> str:
    m = re.search(r"([a-zɡŋʃʒθð]{1,2})ˈ([rlwjptkmnfsvz])", kk)
    if not m:
        return kk
    c1, c2 = m.group(1), m.group(2)
    for cl in ONSET_CLUSTERS:
        if cl.endswith(c2) and c1.endswith(cl[: -len(c2)]):
            cl_ipa_r = cl.replace("r", "ɹ")
            cl_ipa_rl = cl_ipa_r.replace("l", "ɫ")
            if f"ˈ{cl}" in ipa or f"ˈ{cl_ipa_r}" in ipa or f"ˈ{cl_ipa_rl}" in ipa:
                prefix_len = len(cl) - len(c2)
                cl_start = m.start(1) + len(c1) - prefix_len
                return kk[:cl_start] + "ˈ" + cl + kk[m.end(2) :]
    return kk


def apply_fixes(db_path: Path = DB_PATH) -> dict[str, int]:
    conn = sqlite3.connect(str(db_path))
    cur = conn.cursor()
    stats: dict[str, int] = {}

    try:
        # 1. Fix KK primary-stress consonant-cluster splits
        kk_fixed = 0
        for wid, ipa, kk in cur.execute(
            "SELECT id, ipa, kk_phonetic FROM words WHERE kk_phonetic LIKE '%ˈ%'"
        ).fetchall():
            new_kk = _fix_kk_primary_cluster(kk, ipa or "")
            if new_kk != kk:
                cur.execute("UPDATE words SET kk_phonetic = ? WHERE id = ?", (new_kk, wid))
                kk_fixed += 1
        stats["kk_primary_cluster_fixed"] = kk_fixed

        # 2. Rewrite all 66 self-quoted en_definition rows
        en_defs: dict[str, str] = {
            "experience::n_v": "To live through an event or feel a particular emotion, or the knowledge gained from doing so.",
            "experiment::n_v": "A scientific test carried out to discover something or prove an idea.",
            "experimental::adj": "Based on new ideas or methods and still being tested.",
            "expert::n_adj": "A person with special skills or high-level knowledge in a particular field.",
            "expertise::n": "High-level skill or specialized knowledge in a specific area.",
            "expiration::n": "The end of the period during which something is valid or safe to use.",
            "expire::v": "To reach the end of a period of legal validity or usefulness.",
            "explain::v": "To make something clear and easy to understand by giving details.",
            "explanation::n": "A statement or account that makes something clear or easier to understand.",
            "explicit::adj": "Stated very clearly and directly, leaving no room for confusion.",
            "explode::v": "To burst loudly and violently with a sudden release of energy.",
            "exploit::v_n": "To use resources or a situation effectively for profit, advantage, or development.",
            "exploration::n": "The act of traveling through an unfamiliar place to learn about it.",
            "explore::v": "To travel through or examine a new place or subject to learn more about it.",
            "explosion::n": "A sudden, violent burst accompanied by a loud noise.",
            "explosive::adj_n": "Capable of bursting apart suddenly with great force, or a substance that can do so.",
            "export::n_v": "To send goods or services to another country for sale, or a product sold abroad.",
            "expose::v": "To remove the cover from something and make it visible or open to influence.",
            "exposure::n": "The state of being uncovered, revealed, or subjected to a condition.",
            "express::v_adj_adv_n": "To show thoughts or feelings through words or actions; fast or direct.",
            "expression::n": "A look on a person's face, or a word or phrase used to convey meaning.",
            "expressive::adj": "Clearly showing thoughts, emotions, or feelings.",
            "extend::v": "To make something longer, wider, or last for a greater period of time.",
            "extension::n": "An extra part or additional period of time added to something.",
            "extensive::adj": "Covering a large area or including a wide range of details.",
            "extent::n": "The size, degree, or scope of something.",
            "exterior::n_adj": "The outer surface or outside part of something.",
            "external::adj_n": "Coming from, belonging to, or existing outside a person, object, or place.",
            "extinct::adj": "No longer existing anywhere on Earth, especially of a species.",
            "extra::adj_adv_n": "More than what is usual, expected, or necessary.",
            "extract::n_v": "To remove or obtain something carefully from a larger whole.",
            "extracurricular::adj": "Done at school or college outside of regular academic classes.",
            "extraordinary::adj": "Very unusual, remarkable, or surprising.",
            "extreme::adj_n": "Much greater than usual or reaching the highest possible degree.",
            "eye::n": "The organ of the body used for seeing.",
            "eyebrow::n": "The line of hair growing above the socket of the visual organ.",
            "eyelash::n": "One of the short hairs growing along the edge of the upper or lower lid.",
            "eyelid::n": "The movable fold of skin that closes to cover and protect the visual organ.",
            "eyesight::n": "The physical ability to see things clearly.",
            "fable::n": "A traditional short story that teaches a moral lesson, often featuring animals.",
            "olive::adj_n": "A small oval fruit with a hard stone, often eaten or pressed for oil.",
            "omit::v": "To leave something out or fail to include it.",
            "on::prep_adv": "Physically in contact with and supported by a surface, or indicating time or state.",
            "once::adv_conj_n": "One single time only, or at some time in the past.",
            "ongoing::adj": "Continuing to exist, develop, or happen at the present time.",
            "onion::n": "A round vegetable with many layers and a strong taste and smell.",
            "online::adj": "Connected to or available through the internet.",
            "only::adv_adj_conj": "No more than; solely one person, thing, or amount without others.",
            "onto::prep": "Moving to a position upon the top surface of something.",
            "open::adj_v": "Not closed or blocked, allowing people, air, or light to pass through.",
            "opera::n": "A dramatic musical work in which performers sing their lines with an orchestra.",
            "operate::v": "To control a machine or manage a business or system.",
            "operation::n": "The process of running a machine, organization, or surgical procedure.",
            "operational::adj": "Ready to be used and working properly.",
            "operative::adj": "Currently in effect, active, or functioning.",
            "operator::n": "A person whose job is to run a machine, device, or telephone system.",
            "opinion::n": "A personal belief, view, or judgment about a topic or person.",
            "opponent::n": "Someone who competes against or disagrees with you in a game, contest, or debate.",
            "opportunity::n": "A favorable chance or situation to do or achieve something.",
            "oppose::v": "To disagree strongly with a plan or policy and try to stop or resist it.",
            "opposite::adj_n_prep_adv": "Located on the other side, or completely different in nature.",
            "oppress::v": "To treat people cruelly or unfairly and deny them freedom.",
            "opt::v": "To make a choice from a range of available possibilities.",
            "optimistic::adj": "Believing that good things will happen in the future.",
            "option::n": "One of several things that can be chosen in a given situation.",
            "optional::adj": "Left to personal choice and not required or compulsory.",
        }
        for wkey, en_def in en_defs.items():
            cur.execute("UPDATE words SET en_definition = ? WHERE word_key = ?", (en_def, wkey))
            if cur.rowcount != 1:
                raise RuntimeError(f"en_definition update failed for {wkey}")
        stats["en_defs_rewritten"] = len(en_defs)

        # 3. Fix 36 genuinely wrong OpenCC example_zh rows
        ex_fixes: list[tuple[str, str, str]] = [
            ("touch::n_v", "觸控", "觸碰"),
            ("agenda::n", "專案", "項目"),
            ("athletics::n", "專案", "項目"),
            ("contend::v", "專案", "項目"),
            ("tick::n_v", "專案", "項目"),
            ("agent::n", "檔案", "文件"),
            ("client::n", "檔案", "文件"),
            ("copy::n_v", "檔案", "文件"),
            ("document::n_v", "檔案", "文件"),
            ("drawer::n", "檔案", "文件"),
            ("fireproof::adj", "檔案", "文件"),
            ("fireproof::adj", "儲存", "保存"),
            ("forge::v", "檔案", "文件"),
            ("liberation::n", "檔案", "文件"),
            ("shred::n_v", "檔案", "文件"),
            ("appreciation::n", "支援", "支持"),
            ("comrade::n", "支援", "支持"),
            ("dear::adj_n_adv", "支援", "支持"),
            ("editorial::adj_n", "支援", "支持"),
            ("evidence::n_v", "支援", "支持"),
            ("frank::adj", "支援", "支持"),
            ("friend::n", "支援", "支持"),
            ("grateful::adj", "支援", "支持"),
            ("integrity::n", "支援", "支持"),
            ("patron::n", "支援", "支持"),
            ("poll::n_v", "支援", "支持"),
            ("profit::n_v", "支援", "支持"),
            ("rhetoric::n", "支援", "支持"),
            ("specific::adj", "支援", "支持"),
            ("statistical::adj", "支援", "支持"),
            ("subordinate::adj_n_v", "支援", "支持"),
            ("support::n_v", "支援", "支持"),
            ("unconditional::adj", "支援", "支持"),
            ("voter::n", "支援", "支持"),
            ("youth::n", "支援", "支持"),
            ("planet::n", "支援人類生命", "維持人類生命"),
            ("system::n", "支援所有物種的複雜生命系統", "維持所有物種的複雜維生系統"),
        ]
        for wkey, old_s, new_s in ex_fixes:
            cur.execute(
                "UPDATE words SET example_zh = REPLACE(example_zh, ?, ?) WHERE word_key = ?",
                (old_s, new_s, wkey),
            )
            if cur.rowcount != 1:
                raise RuntimeError(f"example_zh update failed for {wkey}")
        stats["example_zh_fixed"] = 36

        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()

    return stats


if __name__ == "__main__":
    print(json.dumps(apply_fixes(), ensure_ascii=False, indent=2))
