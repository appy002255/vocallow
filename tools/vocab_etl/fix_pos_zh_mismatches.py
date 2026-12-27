#!/usr/bin/env python3
"""Idempotent patch script fixing all 93 POS <-> zh_meaning mismatches
in gsat_vocab_seed.sqlite (4 ZH_MISSING_IN_POS + 88 POS_MISSING_IN_ZH + 1 pos adjustment).

Preserves the exact 6,160 active word denominator (Lv.1-6: 6,007, Lv.0: 153)
and syncs both app/assets/db/gsat_vocab_seed.sqlite and
tools/vocab_etl/data/output/gsat_vocab_seed.sqlite.
"""
from __future__ import annotations

import re
import shutil
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
APP_DB = ROOT / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"
ETL_DB = ROOT / "tools" / "vocab_etl" / "data" / "output" / "gsat_vocab_seed.sqlite"

POS_UPDATES: dict[str, str] = {
    "move::v_n": "v./n.",
    "pay::v_n": "v./n.",
    "treat::v_n": "v./n.",
    "measure::v_n": "v./n.",
    # CEEC 111 lists v./n., but suppress has no modern noun usage (noun is suppression).
    "suppress::v_n": "v.",
}

ZH_UPDATES: dict[str, str] = {
    "all::adj_adv_pron_n": "[adj.] 所有的，全部的；[pron.] 全部；[adv.] 完全；[n.] 全部，一切",
    "any::pron_adj_adv": "[adj.] 任何的；[pron.] 任何；[adv.] 稍微，絲毫（用於疑問／否定句）",
    "bank::n_v": "[n.] 銀行，堤，岸；[v.] 把錢存入銀行；依賴（bank on）",
    "beach::n_v": "[n.] 海灘，沙灘；[v.] 使（船、鯨魚等）擱淺，把船拖上岸",
    "best::adj_adv_v_n": "[adj.] 最好的；[adv.] 最好地；[n.] 最好的人事物；[v.] 打敗，勝過",
    "between::prep_adv": "[prep.] 在…之間；[adv.] 在中間，介於其間",
    "bottom::n_adj_v": "[n.] 底部；[adj.] 底部的；[v.] 觸底，到達最低點",
    "breakfast::n_v": "[n.] 早餐；[v.] 吃早餐",
    "clean::adj_v_adv_n": "[adj.] 乾淨的；[v.] 打掃，清除；[adv.] 完全地，徹底地；[n.] 打掃，清理",
    "clear::adj_v_adv": "[adj.] 清楚的，晴朗的；[v.] 澄清，清除；[adv.] 清晰地，完全地",
    "dear::adj_n_adv": "[adj.] 親愛的，昂貴的；[n.] 親愛的人；[adv.] 高價地，昂貴地",
    "good::adj_adv_n": "[adj.] 好的，優秀的；[n.] 好處；[adv.] 很好地（口語）",
    "great::adj_n": "[adj.] 大的，偉大的，極好的；[n.] 偉人，大師",
    "hello::n": "[interj.] 喂，哈囉，你好；[n.] 問候，招呼聲",
    "out::adv_prep_adj_n_v": "[adv.] 在外，向外；[adj.] 外面的，熄滅的；[prep.] 從…出去，在…之外；[n.] 出局，出路；[v.] 揭露，公開",
    "own::adj_pron_v": "[adj.] 自己的；[pron.] 自己的東西；[v.] 擁有，承認",
    "past::adj_n_prep_adv": "[prep.] 越過，超過；[adj.] 過去的；[n.] 過去；[adv.] 經過，過去",
    "people::n_v": "[n.] 人，人們，人民；[v.] 居住於，使住滿人",
    "ready::adj_v": "[adj.] 準備好的，現成的；[v.] 使準備好，做好準備",
    "small::adj_n_adv": "[adj.] 小的，少數的；[adv.] 小小地；[n.] 狹小部分（如腰部）",
    "up::adv_prep_adj_v_n": "[adv.] 向上，起來；[prep.] 在…上面，沿著…往上；[adj.] 向上的，起身的；[v.] 提高，增加；[n.] 上升，順境",
    "video::n_v_adj": "[n.] 影片，影像；[adj.] 視訊的；[v.] 錄影，拍攝影片",
    "weekend::n_v": "[n.] 週末；[v.] 度週末",
    "when::adv_conj_pron": "[conj.] 當…的時候；[adv.] 何時；[pron.] 什麼時候",
    "where::conj_adv_pron_n": "[adv.] 在哪裡；[conj.] 在…的地方；[pron.] 哪裡；[n.] 地點，場所",
    "yellow::adj_n_v": "[adj.] 黃色的；[n.] 黃色；[v.] 變黃，使變黃",
    "better::adj_adv_n_v": "[adj.] 較好的；[adv.] 比較好；[n.] 較好的人事物；[v.] 改善，勝過",
    "due::adj_adv_n": "[adj.] 到期的，預定的；[n.] 應得之物；[adv.] 正向地（如正北 due north）",
    "express::v_adj_adv_n": "[v.] 表達；[adj.] 明確的，快速的；[n.] 快車，快遞；[adv.] 以快遞方式",
    "fit::v_adj_n_adv": "[adj.] 合適的，健康的；[v.] 適合，安裝；[n.] 合身，發作；[adv.] 恰當地",
    "forward::adj_n_v": "[adj.] 向前的，前部的；[adv.] 向前地，往前方；[v.] 轉寄，促進；[n.] （球類）前鋒",
    "gun::n_v": "[n.] 槍，砲；[v.] 射擊，猛踩油門",
    "ill::adj_adv_n": "[adj.] 生病的，不舒服的；[n.] 疾病，壞事；[adv.] 惡劣地，不利地",
    "perfect::adj_v_n": "[adj.] 完美的，理想的；[v.] 使完美；[n.] （文法）完成式",
    "positive::adj_n": "[adj.] 積極的，肯定的；[n.] 優點，正數，陽性結果",
    "post::n_v_adv": "[n.] 柱子，職位；[v.] 張貼，郵寄；[adv.] 迅速地，快馬加鞭地",
    "sour::adj_n_v": "[adj.] 酸的；[v.] 使變酸，使失望；[n.] 酸味，酸味飲料",
    "such::adj_pron": "[adj.] 這樣的，如此的；[pron.] 這樣的人事物",
    "sudden::adj_n": "[adj.] 突然的，意外的；[n.] 突然（常用於 all of a sudden）",
    "upset::adj_v_n": "[adj.] 心煩的，不安的；[v.] 使心煩，打亂；[n.] 不適，爆冷門，混亂",
    "upstairs::adv_adj_n": "[adv.] 在樓上；[adj.] 樓上的；[n.] 樓上",
    "whatever::adj_pron": "[pron.] 無論什麼，不管什麼；[adj.] 無論什麼樣的，任何的",
    "whenever::conj_adv": "[conj.] 每當，無論何時；[adv.] 究竟何時",
    "wherever::adv_conj": "[adv.] 無論哪裡，各處；[conj.] 無論在何處",
    "wild::adj_adv_n": "[adj.] 野生的，荒野的，狂野的；[n.] 荒野；[adv.] 狂野地，失控地",
    "dare::aux_v": "[v.] 膽敢，敢於；[aux.] 敢（用於疑問或否定句）",
    "gang::n_v": "[n.] 幫派，一夥人；[v.] 結夥，聯合對付（gang up）",
    "opposite::adj_n_prep_adv": "[adj.] 相反的，對面的；[n.] 對立面；[prep.] 在…對面；[adv.] 在對面地，相反地",
    "steady::adj_v_adv_n": "[adj.] 穩定的，平穩的；[v.] 使穩定；[adv.] 穩定地，平穩地；[n.] 固定伴侶，支架",
    "unique::adj_n": "[adj.] 獨一無二的，獨特的；[n.] 獨一無二的人事物",
    "associate::adj_n_v": "[v.] 聯想，交往；[n.] 夥伴；[adj.] 副的，有關聯的",
    "counter::n_v_adj_adv": "[n.] 櫃檯；[adj.] 相反的；[v.] 反擊；[adv.] 相反地，逆向地",
    "disadvantage::n_v": "[n.] 缺點，不利條件；[v.] 使處於不利地位",
    "intermediate::adj_n_v": "[adj.] 中級的，中間的；[n.] 中級程度者；[v.] 調停，居中協調",
    "perfume::n_v": "[n.] 香水，香氣；[v.] 灑香水於，使充滿香氣",
    "signature::n_adj": "[n.] 簽字，簽名；[adj.] 招牌的，具代表性的",
    "universal::adj_n": "[adj.] 普遍的，全世界的，宇宙的；[n.] 普遍概念，通則",
    "bound::v_n": "[adj.] 受約束的，註定的；[v.] 跳躍，成為…的界限；[n.] 界限，跳躍",
    "canvas::n_v": "[n.] 帆布，畫布，油畫；[v.] 用帆布覆蓋",
    "collective::adj_n": "[adj.] 集體的，共同的；[n.] 集體，共同體",
    "colonial::adj_n": "[adj.] 殖民地的，殖民的；[n.] 殖民地居民",
    "foul::adj_n_v_adv": "[adj.] 惡劣的，汙穢的；[v.] 犯規，弄髒；[n.] 犯規；[adv.] 違規地，出界地",
    "overhead::adv_adj_n": "[adj.] 在頭頂上的；[adv.] 在頭頂上，在高處；[n.] 經常性開支，營運費用",
    "pension::n_v": "[n.] 退休金，養老金；[v.] 發給退休金，使退休",
    "prior::adj_adv_n": "[adj.] 先前的，較早的；[adv.] 在前，居先；[n.] 先例，前科",
    "progressive::adj_n": "[adj.] 進步的，逐步的；[n.] 進步人士，改革派",
    "rival::adj_n_v": "[n.] 對手，競爭者；[adj.] 競爭的；[v.] 與…競爭，比得上",
    "saint::n_v": "[n.] 聖徒，聖人；[v.] 封為聖人，尊崇",
    "sheer::adj_adv": "[adj.] 絕對的，完全的，陡峭的；[adv.] 完全地，垂直地",
    "sole::adj_n_v": "[adj.] 唯一的，僅有的；[n.] 鞋底，腳底；[v.] 給（鞋）換底",
    "steer::v_n": "[v.] 駕駛，引導；[n.] 方向，提示；閹牛",
    "verbal::adj_n": "[adj.] 言語的，口頭的；[n.] 動詞派生詞，口語表達",
    "vertical::adj_n": "[adj.] 垂直的，直立的；[n.] 垂直線，垂直面",
    "vocal::adj_n": "[adj.] 聲音的，嗓音的，直言不諱的；[n.] 聲樂，人聲演唱",
    "whatsoever::adj_pron": "[pron.] 任何…都沒有（用於否定句後加強語氣）；[adj.] 絲毫的，任何的（置於名詞後加強否定）",
    "blunt::adj_v": "[adj.] 鈍的，坦率的，麻痺的；[v.] 使變鈍，減弱",
    "celsius::n": "[adj.] 攝氏的；[n.] 攝氏溫標",
    "crater::n_v": "[n.] 火山口，彈坑；[v.] 形成坑洞，暴跌",
    "feminine::adj_n": "[adj.] 女性的，柔美的；[n.] （文法）陰性詞，女性特質",
    "jolly::adj_adv_v_n": "[adj.] 愉快的，高興的；[adv.] 非常；[v.] 哄騙，取悅；[n.] 歡樂，派對",
    "nickel::n_v": "[n.] 鎳，五分錢硬幣；[v.] 鍍鎳",
    "peril::n_v": "[n.] 危險，險境；[v.] 危及，使處於險境",
    "radiant::adj_n": "[adj.] 發光的，容光煥發的；[n.] 光源，輻射點",
    "shutter::n_v": "[n.] 百葉窗，快門；[v.] 關上百葉窗，歇業",
    "subjective::adj_n": "[adj.] 主觀的，個人的；[n.] （文法）主格",
    "terrace::n_v": "[n.] 梯田，陽臺，露臺；[v.] 把…築成梯田或平台",
    "underneath::prep_adv_n_adj": "[prep.] 在…下面；[adv.] 在下面；[n.] 底部，下面；[adj.] 下面的，底部的",
    "upright::adv_adj_n": "[adj.] 正直的，垂直的；[adv.] 直立地；[n.] 直立柱，直立式鋼琴",
}


def main() -> None:
    conn = sqlite3.connect(str(APP_DB))
    conn.row_factory = sqlite3.Row

    pos_c = 0
    for wk, new_pos in POS_UPDATES.items():
        cur = conn.execute("UPDATE words SET pos=? WHERE word_key=?", (new_pos, wk))
        if cur.rowcount == 0:
            raise RuntimeError(f"Missing word_key in POS_UPDATES: {wk}")
        pos_c += cur.rowcount

    zh_c = 0
    for wk, new_zh in ZH_UPDATES.items():
        cur = conn.execute("UPDATE words SET zh_meaning=? WHERE word_key=?", (new_zh, wk))
        if cur.rowcount == 0:
            raise RuntimeError(f"Missing word_key in ZH_UPDATES: {wk}")
        zh_c += cur.rowcount

    conn.commit()

    # Verify active counts and remaining mismatches
    total_active = conn.execute("SELECT COUNT(*) FROM words WHERE is_active=1").fetchone()[0]
    pos_tag_re = re.compile(r"\[([a-z./]+)\]")
    rem = []
    for r in conn.execute("SELECT word_key, pos, zh_meaning FROM words WHERE is_active=1 AND gsat_level > 0"):
        pos_set = {p.strip().rstrip(".").lower() for p in r["pos"].split("/") if p.strip()}
        zh_set = set()
        for m in pos_tag_re.findall(r["zh_meaning"] or ""):
            for p in m.split("/"):
                p = p.strip().rstrip(".").lower()
                if p:
                    zh_set.add(p)
        if pos_set != zh_set:
            rem.append((r["word_key"], sorted(pos_set - zh_set), sorted(zh_set - pos_set)))

    conn.close()

    ETL_DB.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(APP_DB, ETL_DB)

    print(f"Updated pos={pos_c}, zh_meaning={zh_c} | active_words={total_active} | remaining_mismatches={len(rem)}")
    if rem:
        for item in rem:
            print("  REMAINING:", item)
        raise SystemExit(1)


if __name__ == "__main__":
    main()
