"""Idempotently fix 61 parenthetical derived-form entries in gsat_vocab_seed.sqlite.

Fixes:
- 55 entries with pos='v.' missing derived noun POS/meaning -> pos='v./n.' + [n.] meaning
- 5 entries with existing [n.] missing (ment) derived noun meaning -> append derived meaning
- 1 entry capital(ism) -> append 資本主義 to [n.]

Syncs both tools/vocab_etl/data/output/gsat_vocab_seed.sqlite and
app/assets/db/gsat_vocab_seed.sqlite.
"""

from __future__ import annotations

import shutil
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ETL_DB = ROOT / "tools" / "vocab_etl" / "data" / "output" / "gsat_vocab_seed.sqlite"
APP_DB = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"

# word_key -> (new_pos, new_zh_meaning)
UPDATES: dict[str, tuple[str, str]] = {
    # Lv.1 (2 v. + 3 existing n.)
    "agree::v_n": ("v./n.", "[v.] 同意；贊成；[n.] 協議，一致，同意"),
    "enjoy::v_n": ("v./n.", "[v.] 享受，喜愛；[n.] 享受，樂趣"),
    "move::v_n": ("v./n.", "[v.] 移動，搬家，感動；[n.] 移動，步驟，運動，活動"),
    "pay::v_n": ("v./n.", "[v.] 支付，付清，付出代價；[n.] 薪資，付款，款項，支付"),
    "treat::v_n": ("v./n.", "[v.] 對待；治療；款待；[n.] 招待；樂事；治療，對待，處理"),
    # Lv.2 (12 v. + 2 existing n.)
    "argue::v_n": ("v./n.", "[v.] 爭論，辯論；主張，論證；[n.] 爭論，論點，論據"),
    "arrange::v_n": ("v./n.", "[v.] 安排，籌備；排列，整理；[n.] 安排，籌備，佈置"),
    "develop::v_n": ("v./n.", "[v.] 發展，發育；沖洗相片；[n.] 發展，開發，事態發展"),
    "disagree::v_n": ("v./n.", "[v.] 不同意，意見不一致；[n.] 分歧，意見不合，爭執"),
    "employ::v_n": ("v./n.", "[v.] 僱用，使用；[n.] 就業，僱用，職業"),
    "encourage::v_n": ("v./n.", "[v.] 鼓勵，激勵；[n.] 鼓勵，鼓舞"),
    "excite::v_n": ("v./n.", "[v.] 使興奮，刺激，激發；[n.] 興奮，激動，刺激"),
    "improve::v_n": ("v./n.", "[v.] 改善，增進；[n.] 改善，進步，改進"),
    "manage::v_n": ("v./n.", "[v.] 管理，經營，設法應付；[n.] 管理，經營，管理階層"),
    "measure::v_n": ("v./n.", "[v.] 測量，估量；[n.] 措施，尺寸，測量，量測結果"),
    "punish::v_n": ("v./n.", "[v.] 懲罰，處罰；[n.] 懲罰，處罰"),
    "require::v_n": ("v./n.", "[v.] 需要，要求；[n.] 要求，規定，必要條件"),
    "settle::v_n": ("v./n.", "[v.] 解決，定居，安頓；[n.] 解決，協議，定居點"),
    "state::v_n": ("n./v.", "[n.] 狀態；州；國家；陳述，聲明；[v.] 陳述"),
    # Lv.3 (8 v.)
    "achieve::v_n": ("v./n.", "[v.] 完成，達到；[n.] 成就，成績，達成"),
    "advertise::v_n": ("v./n.", "[v.] 登廣告；宣傳；[n.] 廣告，宣傳"),
    "amaze::v_n": ("v./n.", "[v.] 使吃驚；[n.] 驚奇，驚訝"),
    "announce::v_n": ("v./n.", "[v.] 宣佈，宣告；[n.] 公告，聲明，宣佈"),
    "engage::v_n": ("v./n.", "[v.] 從事，參加，吸引；[n.] 訂婚，約會，參與"),
    "pave::v_n": ("v./n.", "[v.] 鋪設，為……鋪路；[n.] 人行道，鋪面"),
    "postpone::v_n": ("v./n.", "[v.] 延期，延緩；[n.] 延期，延後"),
    "replace::v_n": ("v./n.", "[v.] 取代，替換；[n.] 替換，替代品，接任者"),
    # Lv.4 (18 v. + 1 ism)
    "accomplish::v_n": ("v./n.", "[v.] 完成，實現，達到；[n.] 成就，造詣，完成"),
    "adjust::v_n": ("v./n.", "[v.] 調整，使適應；[n.] 調整，適應"),
    "amuse::v_n": ("v./n.", "[v.] 消遣，娛樂，使發笑；[n.] 娛樂，消遣，有趣"),
    "appoint::v_n": ("v./n.", "[v.] 任命，指派；安排，確定；[n.] 預約，約會，任命"),
    "assign::v_n": ("v./n.", "[v.] 分配；指派；指定；[n.] 作業，任務，指派"),
    "attach::v_n": ("v./n.", "[v.] 附上，貼上；使附屬；[n.] 附件，依戀，附屬物"),
    "capital::n": ("n.", "[n.] 資本，資金；資本主義"),
    "disappoint::v_n": ("v./n.", "[v.] 使失望；[n.] 失望，令人失望的人事物"),
    "discourage::v_n": ("v./n.", "[v.] 使氣餒，阻撓；[n.] 氣餒，灰心，挫折"),
    "embarrass::v_n": ("v./n.", "[v.] 使尷尬；使侷促不安；[n.] 尷尬，難堪"),
    "enforce::v_n": ("v./n.", "[v.] 強制執行，實施；[n.] 執行，實施，強制"),
    "enlarge::v_n": ("v./n.", "[v.] 擴大，放大；[n.] 擴大，放大，增補"),
    "entertain::v_n": ("v./n.", "[v.] 娛樂；招待；[n.] 娛樂，消遣，娛樂節目"),
    "equip::v_n": ("v./n.", "[v.] 裝備，配備；[n.] 設備，裝備，器材"),
    "establish::v_n": ("v./n.", "[v.] 建立，創辦，設立；[n.] 建立，機構，體制"),
    "fulfill::v_n": ("v./n.", "[v.] 實踐，履行，實現；[n.] 實現，履行，成就感"),
    "invest::v_n": ("v./n.", "[v.] 投資，花費時間金錢；[n.] 投資，投資額，投入"),
    "involve::v_n": ("v./n.", "[v.] 包含，使捲入，牽涉；[n.] 參與，捲入，投入"),
    "retire::v_n": ("v./n.", "[v.] 退休，引退；[n.] 退休，引退"),
    # Lv.5 (4 v.)
    "acknowledge::v_n": ("v./n.", "[v.] 承認，告知收悉，答謝；[n.] 承認，感謝，致謝"),
    "assess::v_n": ("v./n.", "[v.] 評定；估價；評估；[n.] 評估，評量，估價"),
    "astonish::v_n": ("v./n.", "[v.] 使驚訝；[n.] 驚訝，震驚"),
    "endorse::v_n": ("v./n.", "[v.] 支持，贊同，背書；[n.] 背書，認可，代言"),
    # Lv.6 (11 v.)
    "attain::v_n": ("v./n.", "[v.] 達到，獲得；[n.] 成就，造詣，達成"),
    "enhance::v_n": ("v./n.", "[v.] 提高，加強，增加；[n.] 提高，增強，提升"),
    "enlighten::v_n": ("v./n.", "[v.] 啟發，開導；[n.] 啟迪，開悟，啟蒙"),
    "enrich::v_n": ("v./n.", "[v.] 使豐富，使富裕；[n.] 豐富，充實，濃縮"),
    "enroll::v_n": ("v./n.", "[v.] 註冊；登記；[n.] 註冊，報名，入學人數"),
    "harass::v_n": ("v./n.", "[v.] 騷擾，使困擾；[n.] 騷擾，困擾"),
    "imprison::v_n": ("v./n.", "[v.] 監禁，關押；[n.] 監禁，徒刑"),
    "nourish::v_n": ("v./n.", "[v.] 滋養，使健壯，懷有；[n.] 營養，滋養物，食物"),
    "refine::v_n": ("v./n.", "[v.] 精煉，淨化，使優雅；[n.] 精煉，優雅，改進"),
    "refresh::v_n": ("v./n.", "[v.] 使恢復精力，使清新，重新整理；[n.] 茶點，點心，提神"),
    "resent::v_n": ("v./n.", "[v.] 憤恨，怨恨；[n.] 怨恨，憤慨，不滿"),
}


def main() -> None:
    if len(UPDATES) != 61:
        raise ValueError(f"Expected 61 updates, got {len(UPDATES)}")

    conn = sqlite3.connect(ETL_DB)
    cur = conn.cursor()
    updated = 0
    missing: list[str] = []

    for word_key, (new_pos, new_zh) in UPDATES.items():
        if "..." in new_zh:
            raise ValueError(f"Half-width ellipsis found in {word_key}: {new_zh}")
        row = cur.execute(
            "SELECT pos, zh_meaning FROM words WHERE word_key = ? AND is_active = 1",
            (word_key,),
        ).fetchone()
        if row is None:
            missing.append(word_key)
            continue
        cur.execute(
            "UPDATE words SET pos = ?, zh_meaning = ? WHERE word_key = ? AND is_active = 1",
            (new_pos, new_zh, word_key),
        )
        updated += cur.rowcount

    conn.commit()
    conn.close()

    if missing:
        raise RuntimeError(f"Missing word_keys: {missing}")

    shutil.copy2(ETL_DB, APP_DB)
    print(f"Updated {updated} entries and synced {APP_DB}")

    # Spot-check requested 5 entries
    check_keys = [
        "settle::v_n",
        "acknowledge::v_n",
        "pave::v_n",
        "state::v_n",
        "capital::n",
    ]
    conn = sqlite3.connect(APP_DB)
    cur = conn.cursor()
    for k in check_keys:
        r = cur.execute(
            "SELECT raw_headword, pos, zh_meaning FROM words WHERE word_key = ?",
            (k,),
        ).fetchone()
        print(f"  CHECK {r[0]} | {r[1]} | {r[2]}")
    total = cur.execute("SELECT COUNT(*) FROM words WHERE is_active = 1").fetchone()[0]
    print(f"Total active words: {total}")
    conn.close()


if __name__ == "__main__":
    main()
