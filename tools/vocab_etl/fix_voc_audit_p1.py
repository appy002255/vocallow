#!/usr/bin/env python3
"""Idempotent patch script applying verified P1 audit items (VOC-0001..0063)
plus VOC-0064 (staple), VOC-0405 (arm), VOC-0406 (read), VOC-0407 (recorder).

Preserves the exact 6,160 active word count (Lv.1-6: 6,007, Lv.0: 153).
Syncs both app/assets/db/gsat_vocab_seed.sqlite and
tools/vocab_etl/data/output/gsat_vocab_seed.sqlite.
"""
from __future__ import annotations

import json
import shutil
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
APP_DB = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
ETL_DB = ROOT / "tools" / "vocab_etl" / "data" / "output" / "gsat_vocab_seed.sqlite"

ZH_UPDATES: dict[str, str] = {
    "close::adj_adv_v_n": "[adj.] 親密的，接近的；[adv.] 靠近地；[v.] 關閉，結束；[n.] 結束，終結",
    "fine::adj_adv_v_n": "[adj.] 好的，晴朗的；[adv.] 很好地；[v.] 處以罰款；[n.] 罰款",
    "third::adj_n_adv": "[adj.] 第三的；[n.] 三分之一，第三名；[adv.] 第三（依次序）",
    "firm::n_adj_v_adv": "[n.] 公司，商號；[adj.] 堅定的，牢固的；[adv.] 堅定地；[v.] 使堅固",
    "ethnic::adj_n": "[adj.] 民族的，族群的；[n.] 少數民族成員",
    "staple::n_v": "[n.] 主食，主要產品；訂書針；[adj.] 主要的；[v.] 用訂書針釘牢",
    "recorder::n": "[n.] 錄音機；記錄器；直笛",
}

# Split pronunciations (IPA & KK) for heteronyms & fixed wrong pronunciations
PHONETIC_UPDATES: dict[str, tuple[str, str]] = {
    # VOC-0006
    "a::art": ("/ə/（弱）；/eɪ/（強）；an /ən/（弱）；/æn/（強）", "[ə]（弱）；[e]（強）；an [ən]（弱）；[æn]（強）"),
    # VOC-0007..0053 heteronyms
    "close::adj_adv_v_n": ("adj./adv. /kloʊs/；v./n. /kloʊz/", "adj./adv. [klos]；v./n. [kloz]"),
    "house::n_v": ("n. /haʊs/；v. /haʊz/", "n. [haʊs]；v. [haʊz]"),
    "lead::v_n": ("v./n.(領先) /liːd/；n.(鉛) /led/", "v./n.(領先) [lid]；n.(鉛) [lɛd]"),
    "live::v_adj": ("v. /lɪv/；adj. /laɪv/", "v. [lɪv]；adj. [laɪv]"),
    "minute::n": ("n. /ˈmɪnɪt/；adj. /maɪˈnuːt/", "n. [ˈmɪnɪt]；adj. [maɪˈnut]"),
    "mouth::n_v": ("n. /maʊθ/；v. /maʊð/", "n. [maʊθ]；v. [maʊð]"),
    "present::adj_n_v": ("n./adj. /ˈprezənt/；v. /prɪˈzent/", "n./adj. [ˈprɛzənt]；v. [prɪˈzɛnt]"),
    "row::n_v": ("排／划船 /roʊ/；爭吵 /raʊ/", "排／划船 [ro]；爭吵 [raʊ]"),
    "subject::n": ("n./adj. /ˈsʌbdʒekt/；v. /səbˈdʒekt/", "n./adj. [ˈsʌbdʒɛkt]；v. [səbˈdʒɛkt]"),
    "use::v_n": ("n. /juːs/；v. /juːz/", "n. [jus]；v. [juz]"),
    "wind::n_v": ("n.(風) /wɪnd/；v.(纏繞) /waɪnd/", "n.(風) [wɪnd]；v.(纏繞) [waɪnd]"),
    "conflict::n_v": ("n. /ˈkɑːnflɪkt/；v. /kənˈflɪkt/", "n. [ˈkɑnflɪkt]；v. [kənˈflɪkt]"),
    "contract::n_v": ("n. /ˈkɑːntrækt/；v. /kənˈtrækt/", "n. [ˈkɑntrækt]；v. [kənˈtrækt]"),
    "desert::n_v": ("n. /ˈdezɚt/；v. /dɪˈzɝːt/", "n. [ˈdɛzɚt]；v. [dɪˈzɝt]"),
    "dove::n": ("n.(鴿子) /dʌv/；dive過去式 /doʊv/", "n.(鴿子) [dʌv]；dive過去式 [dov]"),
    "excuse::v_n": ("n. /ɪkˈskjuːs/；v. /ɪkˈskjuːz/", "n. [ɪkˈskjus]；v. [ɪkˈskjuz]"),
    "increase::v_n": ("n. /ˈɪnkriːs/；v. /ɪnˈkriːs/", "n. [ˈɪnkris]；v. [ɪnˈkris]"),
    "object::n_v": ("n. /ˈɑːbdʒekt/；v. /əbˈdʒekt/", "n. [ˈɑbdʒɛkt]；v. [əbˈdʒɛkt]"),
    "perfect::adj_v_n": ("adj./n. /ˈpɝːfekt/；v. /pɝːˈfekt/", "adj./n. [ˈpɝfɛkt]；v. [pɚˈfɛkt]"),
    "produce::v_n": ("n. /ˈproʊduːs/；v. /prəˈduːs/", "n. [ˈprodus]；v. [prəˈdus]"),
    "progress::n_v": ("n. /ˈprɑːɡres/；v. /prəˈɡres/", "n. [ˈprɑɡrɛs]；v. [prəˈɡrɛs]"),
    "project::n": ("n. /ˈprɑːdʒekt/；v. /prəˈdʒekt/", "n. [ˈprɑdʒɛkt]；v. [prəˈdʒɛkt]"),
    "record::n_v": ("n. /ˈrekɚd/；v. /rɪˈkɔːrd/", "n. [ˈrɛkɚd]；v. [rɪˈkɔrd]"),
    "separate::adj_v": ("adj. /ˈsepɚət/；v. /ˈsepəreɪt/", "adj. [ˈsɛpɚət]；v. [ˈsɛpəˌret]"),
    "tear::n_v": ("眼淚／流淚 /tɪr/；撕裂 /ter/", "眼淚／流淚 [tɪr]；撕裂 [tɛr]"),
    "graduate::n_v": ("n. /ˈɡrædʒuət/；v. /ˈɡrædʒueɪt/", "n. [ˈɡrædʒuət]；v. [ˈɡrædʒuˌet]"),
    "import::n_v": ("n. /ˈɪmpɔːrt/；v. /ɪmˈpɔːrt/", "n. [ˈɪmpɔrt]；v. [ɪmˈpɔrt]"),
    "permit::v_n": ("n. /ˈpɝːmɪt/；v. /pɚˈmɪt/", "n. [ˈpɝmɪt]；v. [pɚˈmɪt]"),
    "suspect::v_n_adj": ("n./adj. /ˈsʌspekt/；v. /səˈspekt/", "n./adj. [ˈsʌspɛkt]；v. [səˈspɛkt]"),
    "associate::adj_n_v": ("adj./n. /əˈsoʊʃiət/；v. /əˈsoʊʃieɪt/", "adj./n. [əˈsoʃɪət]；v. [əˈsoʃɪˌet]"),
    "content::n_adj": ("n. /ˈkɑːntent/；adj./v. /kənˈtent/", "n. [ˈkɑntɛnt]；adj./v. [kənˈtɛnt]"),
    "contest::n_v": ("n. /ˈkɑːntest/；v. /kənˈtest/", "n. [ˈkɑntɛst]；v. [kənˈtɛst]"),
    "digest::n_v": ("n. /ˈdaɪdʒest/；v. /daɪˈdʒest/", "n. [ˈdaɪdʒɛst]；v. [daɪˈdʒɛst]"),
    "estimate::n_v": ("n. /ˈestəmət/；v. /ˈestəmeɪt/", "n. [ˈɛstəmət]；v. [ˈɛstəˌmet]"),
    "rebel::n_v": ("n. /ˈrebəl/；v. /rɪˈbel/", "n. [ˈrɛbəl]；v. [rɪˈbɛl]"),
    "advocate::n_v": ("n. /ˈædvəkət/；v. /ˈædvəkeɪt/", "n. [ˈædvəkət]；v. [ˈædvəˌket]"),
    "alternate::adj_v_n": ("adj./n. /ˈɑːltɝːnət/；v. /ˈɑːltɚneɪt/", "adj./n. [ˈɔltɚnət]；v. [ˈɔltɚˌnet]"),
    "attribute::v": ("n. /ˈætrɪbjuːt/；v. /əˈtrɪbjuːt/", "n. [ˈætrɪbjut]；v. [əˈtrɪbjut]"),
    "compound::n_v_adj": ("n./adj. /ˈkɑːmpaʊnd/；v. /kəmˈpaʊnd/", "n./adj. [ˈkɑmpaʊnd]；v. [kəmˈpaʊnd]"),
    "conduct::v_n": ("n. /ˈkɑːndʌkt/；v. /kənˈdʌkt/", "n. [ˈkɑndʌkt]；v. [kənˈdʌkt]"),
    "convict::v_n": ("n. /ˈkɑːnvɪkt/；v. /kənˈvɪkt/", "n. [ˈkɑnvɪkt]；v. [kənˈvɪkt]"),
    "deliberate::adj_v": ("adj. /dɪˈlɪbɚət/；v. /dɪˈlɪbəreɪt/", "adj. [dɪˈlɪbɚət]；v. [dɪˈlɪbəˌret]"),
    "elaborate::adj_v": ("adj. /iˈlæbɚət/；v. /iˈlæbəreɪt/", "adj. [ɪˈlæbɚət]；v. [ɪˈlæbəˌret]"),
    "resume::v_n": ("v. /rɪˈzuːm/；n.(履歷) /ˈrezəmeɪ/", "v. [rɪˈzum]；n.(履歷) [ˈrɛzəˌme]"),
    "console::n_v": ("n. /ˈkɑːnsoʊl/；v. /kənˈsoʊl/", "n. [ˈkɑnsol]；v. [kənˈsol]"),
    "defect::n_v": ("n. /ˈdiːfekt/；v. /dɪˈfekt/", "n. [ˈdifɛkt]；v. [dɪˈfɛkt]"),
    "extract::n_v": ("n. /ˈekstrækt/；v. /ɪkˈstrækt/", "n. [ˈɛkstrækt]；v. [ɪkˈstrækt]"),
    # VOC-0054..0057
    "abuse::n_v": ("n. /əˈbjuːs/；v. /əˈbjuːz/", "n. [əˈbjus]；v. [əˈbjuz]"),
    "affiliate::n": ("/əˈfɪliət/", "[əˈfɪlɪət]"),
    "essay::n": ("/ˈeseɪ/", "[ˈɛse]"),
    "accent::n": ("/ˈæksənt/", "[ˈæksənt]"),
    # VOC-0406
    "read::v": ("原形 /riːd/；過去式／分詞 /red/", "原形 [rid]；過去式／分詞 [rɛd]"),
}

VARIANT_UPDATES: dict[str, list[str]] = {
    "backward::adj": ["backwards"],
    "forward::adj_n_v": ["forwards"],
    "outward::adj": ["outwards"],
    "upward::adj": ["upwards"],
}

DERIVED_UPDATES: dict[str, list[dict[str, str]]] = {
    "content::n_adj": [{"word": "contentment", "pos": "n.", "zh": "滿足，知足"}],
}

EXAMPLE_EN_UPDATES: dict[str, str] = {
    "arm::n_v": "He carried a stack of heavy books under his arm.",
}


def main() -> None:
    conn = sqlite3.connect(str(APP_DB))
    zh_c = ph_c = var_c = der_c = ex_c = note_c = 0

    for wk, val in ZH_UPDATES.items():
        cur = conn.execute("UPDATE words SET zh_meaning=? WHERE word_key=?", (val, wk))
        zh_c += cur.rowcount

    for wk, (ipa, kk) in PHONETIC_UPDATES.items():
        cur = conn.execute("UPDATE words SET ipa=?, kk_phonetic=? WHERE word_key=?", (ipa, kk, wk))
        ph_c += cur.rowcount

    for wk, variants in VARIANT_UPDATES.items():
        cur = conn.execute(
            "UPDATE words SET variants_json=? WHERE word_key=?",
            (json.dumps(variants, ensure_ascii=False), wk),
        )
        var_c += cur.rowcount

    for wk, derived in DERIVED_UPDATES.items():
        cur = conn.execute(
            "UPDATE words SET derived_forms_json=? WHERE word_key=?",
            (json.dumps(derived, ensure_ascii=False), wk),
        )
        der_c += cur.rowcount

    for wk, ex_en in EXAMPLE_EN_UPDATES.items():
        cur = conn.execute("UPDATE words SET example_en=? WHERE word_key=?", (ex_en, wk))
        ex_c += cur.rowcount

    # VOC-0058: Australia appears in both Countries and Areas and Continents in CEEC 111
    cur = conn.execute(
        "UPDATE words SET notes=? WHERE word_key='appendix:countries_regions::australia'",
        ("大考中心 111 附錄同時列於 Countries and Areas 與 Continents。",),
    )
    note_c += cur.rowcount

    # VOC-0406: read irregular inflections
    conn.execute(
        "UPDATE words SET inflections_json=? WHERE word_key='read::v'",
        (json.dumps(["read (/red/)", "read (/red/)"], ensure_ascii=False),),
    )

    conn.commit()
    conn.close()

    # Keep ETL output SQLite in sync with app asset seed SQLite
    ETL_DB.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(APP_DB, ETL_DB)

    print(
        f"Applied P1 audit fixes: zh={zh_c}, phonetic={ph_c}, "
        f"variants={var_c}, derived={der_c}, example={ex_c}, notes={note_c}"
    )


if __name__ == "__main__":
    main()
