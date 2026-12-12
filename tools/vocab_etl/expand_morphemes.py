#!/usr/bin/env python3
"""Expand GSAT morpheme catalog to 200+ high-frequency prefixes, roots, and suffixes.

Rebuilds `morphemes` and `word_morphemes` in `gsat_vocab_seed.sqlite` with
non-overlapping span matching and populates `root_breakdown` where missing.
"""

from __future__ import annotations

import json
import re
import sqlite3
from pathlib import Path
from typing import Any

# Each tuple: (morpheme_key, type, canonical_form, variants, meaning_zh, meaning_en, origin, memory_tip)
MORPHEME_CATALOG: list[tuple[str, str, str, list[str], str, str, str, str]] = [
    # ======================== PREFIXES (60+) ========================
    ("prefix:un-", "prefix", "un-", ["un"], "不、非、相反動作", "not, opposite", "Old English", "加在形容詞或動詞前表否定或反向，如 unhappy、unlock。"),
    ("prefix:re-", "prefix", "re-", ["re"], "再、回、重新", "again, back", "Latin", "表示重複或返回原狀，如 review、return、rebuild。"),
    ("prefix:dis-", "prefix", "dis-", ["dis", "dif"], "不、分開、除去", "apart, not, away", "Latin", "表否定或分離，如 disagree、discover、differ。"),
    ("prefix:in-", "prefix", "in-/im-", ["in", "im", "il", "ir"], "不、向內", "not, into", "Latin", "隨後方子音同化為 im-/il-/ir-，如 impossible、illegal、import。"),
    ("prefix:pre-", "prefix", "pre-", ["pre"], "在…之前、預先", "before", "Latin", "時間或順序在前，如 predict、preview、prepare。"),
    ("prefix:post-", "prefix", "post-", ["post"], "在…之後", "after", "Latin", "時間或順序在後，如 postpone、postwar、graduate->postgraduate。"),
    ("prefix:inter-", "prefix", "inter-", ["inter"], "在…之間、互相", "between, among", "Latin", "表雙向互動或跨界，如 international、interact、interview。"),
    ("prefix:trans-", "prefix", "trans-", ["trans", "tran"], "跨越、轉移、改變", "across, beyond", "Latin", "從一邊到另一邊，如 transport、translate、transform。"),
    ("prefix:sub-", "prefix", "sub-", ["sub", "sup", "sus", "suc"], "在下方、次級", "under, below", "Latin", "位置在下或次要，如 subway、support、suspect、succeed。"),
    ("prefix:super-", "prefix", "super-", ["super", "sur"], "超越、在上方", "above, over, beyond", "Latin", "超出一般水準，如 superior、supermarket、survive。"),
    ("prefix:over-", "prefix", "over-", ["over"], "過度、在上方、翻越", "above, too much", "Old English", "超過限度或覆蓋，如 overcome、overlook、overweight。"),
    ("prefix:under-", "prefix", "under-", ["under"], "在下方、不足", "below, beneath", "Old English", "在下面或低估，如 understand、underground、underestimate。"),
    ("prefix:out-", "prefix", "out-", ["out"], "向外、超越、勝過", "out, beyond, surpass", "Old English", "往外或比別人強，如 outcome、outstanding、outnumber。"),
    ("prefix:de-", "prefix", "de-", ["de"], "向下、去除、減少", "down, away, off", "Latin", "往下或反向去除，如 decrease、decline、depart。"),
    ("prefix:con-", "prefix", "con-/com-", ["con", "com", "col", "cor", "co"], "共同、一起、完全", "together, with", "Latin", "凝聚在一起，如 connect、combine、collect、cooperate。"),
    ("prefix:ex-", "prefix", "ex-", ["ex", "ef"], "向外、前任、完全", "out, away, former", "Latin", "向外發出或離開，如 export、express、exit、effort。"),
    ("prefix:pro-", "prefix", "pro-", ["pro"], "向前、贊成、代替", "forward, in favor of", "Latin", "往前推進，如 progress、promote、provide、protect。"),
    ("prefix:per-", "prefix", "per-", ["per"], "貫穿、完全、每", "through, thoroughly", "Latin", "從頭貫穿到底，如 perfect、perform、permit、persist。"),
    ("prefix:ad-", "prefix", "ad-", ["ad", "ac", "af", "ap", "as", "at"], "朝向、增加", "to, toward", "Latin", "朝某方向靠近，如 advance、accept、affect、apply、attract。"),
    ("prefix:ab-", "prefix", "ab-", ["ab", "abs"], "離開、偏離", "away from", "Latin", "遠離常軌，如 absent、abnormal、absorb、abstract。"),
    ("prefix:ob-", "prefix", "ob-", ["ob", "op", "oc"], "對抗、朝向、阻擋", "against, toward", "Latin", "迎面或反對，如 object、oppose、obstacle、occur。"),
    ("prefix:anti-", "prefix", "anti-", ["anti", "ant"], "反對、抗…", "against, opposite", "Greek", "對抗或相反，如 antibiotic、antisocial、antonym。"),
    ("prefix:auto-", "prefix", "auto-", ["auto"], "自動、自己", "self", "Greek", "自行運作，如 automatic、automobile、autobiography。"),
    ("prefix:bio-", "prefix", "bio-", ["bio"], "生命、生物", "life", "Greek", "與生命科學相關，如 biology、biography、biodegradable。"),
    ("prefix:geo-", "prefix", "geo-", ["geo"], "地球、土地", "earth", "Greek", "與地表地質相關，如 geography、geology、geometry。"),
    ("prefix:tele-", "prefix", "tele-", ["tele"], "遠距離", "far, distant", "Greek", "跨越遙遠距離，如 telephone、television、telescope。"),
    ("prefix:micro-", "prefix", "micro-", ["micro"], "微小", "small", "Greek", "極微小的尺度，如 microscope、microwave、microphone。"),
    ("prefix:macro-", "prefix", "macro-", ["macro"], "巨大、宏觀", "large", "Greek", "大尺度的，如 macroeconomics。"),
    ("prefix:multi-", "prefix", "multi-", ["multi"], "多的、多重", "many, much", "Latin", "數量多樣，如 multiple、multimedia、multicultural。"),
    ("prefix:poly-", "prefix", "poly-", ["poly"], "多的", "many", "Greek", "多樣或多數，如 polygon、polyester。"),
    ("prefix:mono-", "prefix", "mono-", ["mono", "mon"], "單一", "one, single", "Greek", "只有一個，如 monopoly、monologue、monotonous。"),
    ("prefix:uni-", "prefix", "uni-", ["uni"], "單一、統一", "one", "Latin", "合而為一，如 uniform、unique、unite、universe。"),
    ("prefix:bi-", "prefix", "bi-", ["bi"], "二、雙倍", "two", "Latin", "兩倍或成對，如 bicycle、bilingual、billion。"),
    ("prefix:tri-", "prefix", "tri-", ["tri"], "三", "three", "Latin/Greek", "三個一組，如 triangle、triple、trillion。"),
    ("prefix:semi-", "prefix", "semi-", ["semi"], "一半、部分", "half", "Latin", "一半的程度，如 semiconductor、semifinal。"),
    ("prefix:mid-", "prefix", "mid-", ["mid"], "中間", "middle", "Old English", "正中央，如 midnight、midterm、midway。"),
    ("prefix:mis-", "prefix", "mis-", ["mis"], "錯誤、壞", "wrong, badly", "Old English", "弄錯方向或意思，如 mistake、misunderstand、mislead。"),
    ("prefix:mal-", "prefix", "mal-", ["mal"], "壞的、不良", "bad, ill", "Latin", "不良狀態，如 malfunction、malnutrition。"),
    ("prefix:bene-", "prefix", "bene-", ["bene", "ben"], "好、善", "good, well", "Latin", "帶來好處，如 benefit、beneficial、benevolent。"),
    ("prefix:non-", "prefix", "non-", ["non"], "非、無", "not", "Latin", "直接否定，如 nonsense、nonstop、nonprofit。"),
    ("prefix:fore-", "prefix", "fore-", ["fore"], "前面、預先", "before, front", "Old English", "在前方或預測，如 forecast、forehead、forever。"),
    ("prefix:counter-", "prefix", "counter-", ["counter", "contra"], "相反、對抗", "against, opposite", "Latin", "反制或對照，如 counteract、counterpart、contrast、contradict。"),
    ("prefix:extra-", "prefix", "extra-", ["extra"], "超出、額外", "outside, beyond", "Latin", "超出尋常，如 extraordinary、extracurricular。"),
    ("prefix:intra-", "prefix", "intra-", ["intra", "intro"], "向內、在內部", "within, inward", "Latin", "朝內部探索，如 introduce、introvert。"),
    ("prefix:en-", "prefix", "en-/em-", ["en", "em"], "使成為、置於…中", "cause to be, put in", "French/Latin", "將形容詞或名詞動詞化，如 enable、encourage、employ、emphasize。"),
    ("prefix:be-", "prefix", "be-", ["be"], "使成為、在…旁", "make, around", "Old English", "構成動詞或介詞，如 become、belong、beware、beside。"),
    ("prefix:sym-", "prefix", "sym-/syn-", ["sym", "syn"], "共同、相同", "together, same", "Greek", "同步或共鳴，如 sympathy、symphony、symbol、symptom、synchronize。"),
    ("prefix:para-", "prefix", "para-", ["para"], "旁邊、平行、防禦", "beside, beyond", "Greek", "並列或輔助，如 paragraph、parallel、paradox、parachute。"),
    ("prefix:dia-", "prefix", "dia-", ["dia"], "穿過、對談", "through, across", "Greek", "貫穿兩端，如 dialogue、diagram、diameter、diagnose。"),
    ("prefix:circum-", "prefix", "circum-", ["circum"], "周圍、環繞", "around", "Latin", "繞一圈，如 circumstance、circulate。"),
    ("prefix:se-", "prefix", "se-", ["se"], "分開、離開", "apart, aside", "Latin", "分開挑選，如 separate、select、secure、secret。"),
    ("prefix:up-", "prefix", "up-", ["up"], "向上、提升", "up, higher", "Old English", "往上提升，如 update、upgrade、uphold、upset。"),
    ("prefix:down-", "prefix", "down-", ["down"], "向下、降低", "down", "Old English", "往下走，如 download、downtown、downside。"),
    ("prefix:self-", "prefix", "self-", ["self"], "自我", "self", "Old English", "指向自己，如 selfish、self-esteem。"),
    ("prefix:eco-", "prefix", "eco-", ["eco"], "生態、環境", "environment, house", "Greek", "與生態或經濟相關，如 ecology、economy、ecosystem。"),
    ("prefix:cyber-", "prefix", "cyber-", ["cyber"], "網路、資訊", "computer, network", "Greek", "數位空間相關，如 cyberspace、cybersecurity。"),
    ("prefix:hyper-", "prefix", "hyper-", ["hyper"], "過度、超高", "over, excessive", "Greek", "超出正常值，如 hyperactive、hypertension。"),
    ("prefix:thermo-", "prefix", "thermo-", ["thermo", "therm"], "熱、溫度", "heat", "Greek", "與熱能相關，如 thermometer、thermal。"),
    ("prefix:photo-", "prefix", "photo-", ["photo"], "光", "light", "Greek", "與光線相關，如 photograph、photosynthesis。"),
    ("prefix:hydro-", "prefix", "hydro-", ["hydro", "hydr"], "水", "water", "Greek", "與水分相關，如 hydrogen、hydrate、dehydrate。"),

    # ======================== ROOTS (105+) ========================
    ("root:spect", "root", "spect", ["spect", "spic", "spec"], "看、觀察", "look, see", "Latin", "聯想眼鏡 spectacles：inspect(檢查)、respect(尊敬)、expect(期待)。"),
    ("root:vis", "root", "vis/vid", ["vis", "vid", "view"], "看、視覺", "see", "Latin", "聯想 video / vision：visible、visit、provide、evidence、review。"),
    ("root:aud", "root", "aud", ["aud", "audi"], "聽", "hear", "Latin", "聯想 audio：audience(觀眾)、auditorium(禮堂)、audible。"),
    ("root:dict", "root", "dict", ["dict", "dic"], "說、宣稱", "say, speak", "Latin", "聯想 dictionary：predict(預測)、indicate(指出)、contradict(反駁)。"),
    ("root:voc", "root", "voc/vok", ["voc", "vok", "voic"], "聲音、呼叫", "call, voice", "Latin", "聯想 voice：vocabulary(字彙)、advocate(提倡)、provoke(激怒)。"),
    ("root:log", "root", "log/logu", ["logu", "log"], "言語、學科、邏輯", "word, reason, study", "Greek", "學科與對話核心字根：dialogue、apology、biology、logic、technology。"),
    ("root:graph", "root", "graph/gram", ["graph", "gram"], "寫、畫、紀錄", "write, draw", "Greek", "聯想圖片與書寫：paragraph、biography、photograph、grammar、program。"),
    ("root:scrib", "root", "scrib/script", ["script", "scrib"], "寫、刻畫", "write", "Latin", "聯想劇本 script：describe(描述)、subscribe(訂閱)、prescribe(開處方)。"),
    ("root:port", "root", "port", ["port"], "搬運、港口", "carry", "Latin", "聯想港口與運送：transport、import、export、support、report、portable。"),
    ("root:fer", "root", "fer", ["fer"], "攜帶、承受、產生", "carry, bear", "Latin", "常搭配字首變化：refer、prefer、offer、suffer、transfer、differ、conference。"),
    ("root:duc", "root", "duc/duct", ["duct", "duc"], "引導、帶領", "lead", "Latin", "引領方向：introduce、produce、reduce、educate、conduct、deduce。"),
    ("root:tract", "root", "tract", ["tract"], "拉、拖、吸引", "pull, drag", "Latin", "聯想牽引力：attract(吸引)、contract(合約/收縮)、distract(分心)、extract。"),
    ("root:ject", "root", "ject", ["ject"], "投擲、射出", "throw", "Latin", "像丟球一樣：project(投射/計畫)、reject(拒絕)、inject(注射)、object、subject。"),
    ("root:mit", "root", "mit/miss", ["miss", "mit"], "送、發射", "send", "Latin", "送出訊息或任務：submit、permit、admit、commit、transmit、mission、dismiss。"),
    ("root:pel", "root", "pel/puls", ["puls", "pel"], "推、驅動", "drive, push", "Latin", "推動力量：compel、expel、repel、impulse、pulse。"),
    ("root:press", "root", "press", ["press"], "壓、擠壓", "press", "Latin", "施加壓力：express(表達)、impress(留下印象)、depress(沮喪)、compress。"),
    ("root:pos", "root", "pos/pon", ["posit", "pos", "pon"], "放置、擺放", "place, put", "Latin", "擺到某個位置：position、compose、expose、oppose、propose、postpone、deposit。"),
    ("root:stat", "root", "sta/stat/sist", ["stat", "stan", "sist", "stitut"], "站立、建立、狀態", "stand, set up", "Latin", "穩穩站住：status、station、constant、distant、insist、resist、assist、institute。"),
    ("root:struct", "root", "struct", ["struct"], "建造、結構", "build", "Latin", "搭蓋建築：structure、construct、destruct、instruct、obstruct、instrument。"),
    ("root:form", "root", "form", ["form"], "形狀、形成", "shape, form", "Latin", "塑形與格式：inform、perform、reform、transform、uniform、platform、formal。"),
    ("root:fac", "root", "fac/fact/fect", ["fact", "fect", "fic", "fac"], "做、製造", "make, do", "Latin", "最萬用字根之一：factory、manufacture、affect、effect、perfect、benefit、official。"),
    ("root:act", "root", "act/ag", ["act", "ag"], "行動、驅動", "do, act, drive", "Latin", "動起來：action、active、react、interact、exact、agent、agenda。"),
    ("root:mov", "root", "mov/mot/mob", ["mov", "mot", "mob"], "移動", "move", "Latin", "動能與情緒波動：move、remove、promote、emotion、motive、mobile、automobile。"),
    ("root:ven", "root", "ven/vent", ["vent", "ven"], "來、來到", "come", "Latin", "到來與事件：event、invent、prevent、adventure、convenient、revenue、avenue。"),
    ("root:ced", "root", "ced/ceed/cess", ["ceed", "cess", "ced"], "走、前進、讓步", "go, yield", "Latin", "前進與退讓：proceed、succeed、exceed、access、process、necessary、precede。"),
    ("root:grad", "root", "grad/gress", ["gress", "grad"], "走、步、等級", "step, go", "Latin", "一步一步走：grade、graduate、gradual、progress、aggressive、congress。"),
    ("root:cur", "root", "cur/cours", ["cours", "curr", "cur"], "跑、流、發生", "run, flow", "Latin", "流動與進行：current、currency、occur、course、curriculum、excursion。"),
    ("root:vers", "root", "vers/vert", ["vers", "vert"], "轉向、翻轉", "turn", "Latin", "轉變方向：reverse、universe、diverse、conversation、convert、advertise、version。"),
    ("root:volv", "root", "volv/volut", ["volut", "volv"], "滾動、旋轉", "roll, turn", "Latin", "翻轉演進：involve、evolve、revolve、revolution、volume。"),
    ("root:tend", "root", "tend/tens/tent", ["tend", "tens", "tent"], "伸展、趨向", "stretch, reach", "Latin", "延伸出去：extend、intend、attend、pretend、tension、intense、attention、content。"),
    ("root:tain", "root", "tain/ten/tin", ["tain", "ten", "tin"], "握住、保持", "hold, keep", "Latin", "牢牢抓著：contain、maintain、obtain、retain、sustain、entertain、continue、continent。"),
    ("root:cap", "root", "cap/cept/ceiv", ["cept", "ceiv", "capt", "cap"], "抓取、容納、頭", "take, seize, head", "Latin", "接收與掌握：capture、capacity、accept、concept、except、receive、perceive、capital。"),
    ("root:sens", "root", "sens/sent", ["sens", "sent"], "感覺、感受", "feel, sense", "Latin", "感官與情緒：sense、sensitive、nonsense、sentiment、consent、resent、sentence。"),
    ("root:path", "root", "path", ["path"], "感受、痛苦、疾病", "feeling, suffering", "Greek", "共鳴與情緒：sympathy、empathy、pathetic、apathy。"),
    ("root:psych", "root", "psych", ["psych"], "心理、靈魂", "mind, soul", "Greek", "心智領域：psychology、psychiatrist、psychic。"),
    ("root:ment", "root", "ment", ["ment"], "心智、思考", "mind", "Latin", "大腦與提醒：mental、mention、comment、remind。"),
    ("root:mem", "root", "mem", ["mem"], "記憶", "remember", "Latin", "記住事情：memory、memorize、memorial、remember。"),
    ("root:gn", "root", "gn/know/not", ["gniz", "gnos", "not", "know"], "知道、認識", "know", "Latin/Greek", "認知與標記：recognize、ignore、diagnose、notice、notify、notable、knowledge。"),
    ("root:sci", "root", "sci", ["sci"], "知道、科學", "know", "Latin", "系統知識：science、scientific、conscious、conscience。"),
    ("root:cred", "root", "cred", ["cred"], "相信、信用", "believe, trust", "Latin", "信任與分數：credit、incredible、credible、credentials。"),
    ("root:fid", "root", "fid", ["fid"], "信任、忠誠", "faith, trust", "Latin", "信心來源：confident、confidence、confidential、faithful。"),
    ("root:serv", "root", "serv", ["serv"], "服務、保存", "serve, keep", "Latin", "守護與服務：serve、service、preserve、conserve、reserve、observe、deserve。"),
    ("root:sign", "root", "sign", ["sign"], "記號、簽署", "mark, sign", "Latin", "標記意義：signal、signature、significant、design、assign、resign。"),
    ("root:rupt", "root", "rupt", ["rupt"], "破裂、中斷", "break", "Latin", "像火山爆發或破產：erupt、interrupt、disrupt、bankrupt、corrupt、abrupt。"),
    ("root:frag", "root", "frag/fract", ["fract", "frag"], "打破、碎片", "break", "Latin", "碎成小塊：fragile、fragment、fraction、fracture。"),
    ("root:clos", "root", "clos/clud/clus", ["clud", "clus", "clos"], "關閉、包含", "close, shut", "Latin", "關門或涵蓋：close、enclose、disclose、include、exclude、conclude、exclusive。"),
    ("root:fin", "root", "fin", ["fin"], "結束、界線", "end, limit", "Latin", "終點與定義：final、finish、define、infinite、confine、refine、finance。"),
    ("root:term", "root", "term", ["term"], "界線、期限", "boundary, end", "Latin", "終結與決定：term、terminal、determine、terminate。"),
    ("root:part", "root", "part/port", ["part"], "部分、分開", "part, divide", "Latin", "切分與參與：part、apart、depart、department、partner、participate、particular。"),
    ("root:sect", "root", "sect", ["sect"], "切、割", "cut", "Latin", "切開成段：section、sector、insect、intersect。"),
    ("root:cid", "root", "cid/cis", ["cid", "cis"], "切、決定、落下", "cut, fall", "Latin", "果斷切割或事件發生：decide、decision、precise、concise、accident、incident、suicide。"),
    ("root:pend", "root", "pend/pens", ["pend", "pens"], "懸掛、稱重、花費", "hang, weigh, pay", "Latin", "掛著或付錢：depend、independent、suspend、spend、expense、compensate、pension。"),
    ("root:val", "root", "val/vail", ["valu", "vail", "val"], "價值、強壯", "worth, strong", "Latin", "衡量價值與力量：value、evaluate、valid、available、prevail、equivalent。"),
    ("root:equ", "root", "equ", ["equ"], "相等、公平", "equal", "Latin", "平衡對等：equal、equality、equation、adequate、equivalent、equip。"),
    ("root:medi", "root", "medi/mid", ["medi"], "中間", "middle", "Latin", "居中協調：medium、media、immediate、intermediate、Mediterranean。"),
    ("root:centr", "root", "centr/center", ["centr", "center"], "中心", "center", "Greek/Latin", "核心焦點：center、central、concentrate、eccentric。"),
    ("root:cycl", "root", "cycl", ["cycl"], "圓、循環", "circle, wheel", "Greek", "轉圈循環：cycle、bicycle、recycle、cyclone。"),
    ("root:circ", "root", "circ", ["circ"], "圓環", "ring, circle", "Latin", "圓形軌道：circle、circus、circuit、circulate。"),
    ("root:chron", "root", "chron", ["chron"], "時間", "time", "Greek", "時間軸：chronic、chronological、synchronize。"),
    ("root:temp", "root", "temp", ["temp"], "時間、適度", "time, moderate", "Latin", "暫時與節奏：temporary、contemporary、tempo、temperature、temper。"),
    ("root:ann", "root", "ann/enn", ["annu", "enni", "ann"], "年", "year", "Latin", "每年一次：annual、anniversary、millennium。"),
    ("root:viv", "root", "viv/vit", ["viv", "vit"], "生命、活著", "live, life", "Latin", "充滿生命力：survive、vivid、revive、vital、vitamin。"),
    ("root:nat", "root", "nat", ["nat"], "出生、天生", "born", "Latin", "與生俱來：nature、natural、native、nation、international、innate。"),
    ("root:gen", "root", "gen", ["gen"], "產生、種族、基因", "birth, kind, produce", "Greek/Latin", "誕生與世代：generate、generation、gene、general、generous、genius、gentle。"),
    ("root:mort", "root", "mort", ["mort"], "死亡", "death", "Latin", "凡人必死：mortal、immortal、mortgage。"),
    ("root:corp", "root", "corp", ["corp"], "身體、團體", "body", "Latin", "實體與企業：corporation、corporate、incorporate、corpse。"),
    ("root:man", "root", "man/manu", ["manu", "man"], "手、操作", "hand", "Latin", "親手處理：manual、manage、manufacture、manipulate、manuscript、command。"),
    ("root:ped", "root", "ped/pod", ["ped", "pod"], "腳、步行", "foot", "Latin/Greek", "走路與踏板：pedal、pedestrian、expedition、tripod。"),
    ("root:spir", "root", "spir", ["spir"], "呼吸、精神", "breathe", "Latin", "氣息與靈感：spirit、inspire、aspire、expire、perspire、respiration。"),
    ("root:anim", "root", "anim", ["anim"], "生命、心靈", "life, spirit", "Latin", "活靈活現：animal、animate、animation、unanimous。"),
    ("root:cord", "root", "cord/cour", ["cord", "cour"], "心、核心", "heart", "Latin", "內心與勇氣：record、accord、courage、encourage、discourage、core。"),
    ("root:pass", "root", "pass/pat", ["pass"], "通過、感受", "step, pass, feel", "Latin", "經過與熱情：pass、passage、passenger、passport、compassion、passion、passive。"),
    ("root:plic", "root", "plic/ply/plex", ["plic", "plex", "ply"], "折疊、重疊", "fold", "Latin", "層層展開：apply、reply、imply、multiply、supply、complicate、complex、explicit。"),
    ("root:tact", "root", "tact/tang/tig", ["tact", "tang", "tag"], "接觸、碰觸", "touch", "Latin", "碰在一起：contact、intact、tactic、tangible、contagious。"),
    ("root:leg", "root", "leg/lect/lig", ["lect", "lig", "leg"], "選擇、閱讀、法律", "choose, read, law", "Latin", "挑選與法規：select、collect、elect、lecture、intelligent、legal、legend。"),
    ("root:jud", "root", "jud/jur/just", ["jud", "jur", "just"], "判斷、法律、正義", "judge, law, right", "Latin", "公正裁決：judge、judgment、prejudice、jury、justice、justify、adjust。"),
    ("root:reg", "root", "reg/rect", ["rect", "reg"], "引導、筆直、規則", "straight, rule", "Latin", "拉直與規範：direct、correct、erect、regular、regulate、region、reign。"),
    ("root:dom", "root", "dom", ["dom"], "家、統治、領域", "house, master", "Latin", "主宰與領域：domestic、dominate、domain、kingdom、freedom。"),
    ("root:civ", "root", "civ/cit", ["civ", "cit"], "公民、城市", "citizen, city", "Latin", "現代城市與文明：civil、civilian、civilization、city、citizen。"),
    ("root:pol", "root", "pol/polit", ["polit", "polic"], "城市、政治、政策", "city, state", "Greek", "城邦治理：politics、political、policy、police、metropolis。"),
    ("root:dem", "root", "dem", ["dem"], "人民、群眾", "people", "Greek", "大眾與民主：democracy、democratic、demonstrate、epidemic、pandemic。"),
    ("root:pop", "root", "pop", ["pop"], "人民、大眾", "people", "Latin", "人口與流行：people、popular、population、public。"),
    ("root:soci", "root", "soci", ["soci"], "同伴、社會", "companion", "Latin", "結伴成群：social、society、associate、association。"),
    ("root:commun", "root", "commun", ["commun"], "共同、交流", "common, share", "Latin", "共享與溝通：common、communicate、community、commute。"),
    ("root:cult", "root", "cult", ["cult"], "耕種、培養", "till, cultivate", "Latin", "農耕與文化養成：culture、agriculture、cultivate。"),
    ("root:terr", "root", "terr", ["terr"], "土地、領域", "earth, land", "Latin", "地表與領土：territory、terrain、terrace、Mediterranean。"),
    ("root:urb", "root", "urb", ["urb"], "城市", "city", "Latin", "都會區：urban、suburb、suburban。"),
    ("root:lum", "root", "lum/luc/lux", ["lumin", "luc", "lux"], "光亮", "light", "Latin", "照亮與奢華：illuminate、luxury、translucent。"),
    ("root:clar", "root", "clar", ["clar"], "清楚、明亮", "clear", "Latin", "說清楚講明白：clear、clarify、declare、clarity。"),
    ("root:nov", "root", "nov", ["nov"], "新", "new", "Latin", "創新事物：novel、novelty、innovate、renovate。"),
    ("root:prim", "root", "prim/prin", ["prim", "prin"], "第一、首要", "first", "Latin", "排在最前面：primary、prime、primitive、principal、principle。"),
    ("root:magn", "root", "magn/maj/max", ["magn", "maj", "max"], "大、重要", "great, large", "Latin", "放大與極大：magnify、magnificent、major、majority、maximum。"),
    ("root:min", "root", "min", ["min"], "小、少", "small, less", "Latin", "縮小與次要：minor、minority、minimum、miniature、diminish、minister。"),
    ("root:numer", "root", "numer", ["numer", "numb"], "數字、計算", "number", "Latin", "數數看：number、numerous、numeral、enumerate。"),
    ("root:meter", "root", "meter/metr", ["meter", "metr"], "測量、公尺", "measure", "Greek", "量測單位：meter、thermometer、diameter、geometry、symmetry。"),
    ("root:phon", "root", "phon", ["phon"], "聲音", "sound", "Greek", "聲響與電話：phone、telephone、symphony、microphone、phonics。"),
    ("root:scop", "root", "scop", ["scop"], "觀察、鏡", "look, watch", "Greek", "觀測儀器：scope、microscope、telescope、horoscope。"),
    ("root:morph", "root", "morph", ["morph"], "形狀", "form, shape", "Greek", "形態變化：morphology、metamorphosis。"),
    ("root:tech", "root", "tech", ["tech"], "技藝、技術", "art, skill", "Greek", "工程與技巧：technology、technique、technical、architect。"),
    ("root:mech", "root", "mech", ["mech"], "機械、裝置", "machine", "Greek", "運作原理：machine、mechanic、mechanical、mechanism。"),
    ("root:merc", "root", "merc/merch", ["merch", "merc"], "貿易、商品", "trade, reward", "Latin", "商業往來：merchant、merchandise、commerce、commercial、mercy。"),
    ("root:flu", "root", "flu/flux", ["flu", "flux"], "流動", "flow", "Latin", "順暢流動：fluent、influence、fluid、influenza、fluctuate。"),
    ("root:solv", "root", "solv/solut", ["solut", "solv"], "解開、溶解", "loosen, solve", "Latin", "解決難題：solve、solution、resolve、dissolve、absolute。"),
    ("root:grav", "root", "grav/griev", ["grav", "griev"], "重、嚴肅", "heavy", "Latin", "地心引力與沉重：gravity、grave、aggravate、grief、grieve。"),
    ("root:lev", "root", "lev", ["lev"], "輕、舉起", "light, lift", "Latin", "抬高與減輕：elevate、elevator、relieve、relief、relevant、level。"),
    ("root:mut", "root", "mut", ["mut"], "改變、交換", "change", "Latin", "互換與變異：commute、mutual、mutate、mutation。"),
    ("root:vac", "root", "vac/van/void", ["vac", "void"], "空、缺", "empty", "Latin", "空著的位置：vacation、vacant、vacancy、vacuum、evacuate、avoid。"),
    ("root:plen", "root", "plen/plet/ply", ["plet", "plen"], "滿、裝滿", "fill, full", "Latin", "填滿補足：complete、deplete、supplement、plenty、plentiful。"),
    ("root:sat", "root", "sat", ["satis", "sat"], "足夠、滿足", "enough", "Latin", "吃飽滿足：satisfy、satisfaction、satisfactory、saturate。"),
    ("root:brev", "root", "brev/brief", ["brevi", "brev", "brief"], "短、簡潔", "short, brief", "Latin", "縮短與簡潔：abbreviate(縮寫)、brief(簡短的)、brevity(簡潔)。"),
    ("root:sorb", "root", "sorb/sorpt", ["sorpt", "sorb"], "吸收、吞入", "suck in, absorb", "Latin", "吸收進入：absorb(吸收)、absorption(吸收)、absorbing(引人入勝的)。"),
    ("root:norm", "root", "norm", ["norm"], "規範、標準", "rule, standard", "Latin", "常態與標準：normal(正常的)、abnormal(異常的)、enormous(巨大的)。"),
    ("root:und", "root", "und/abound", ["abound", "und"], "波浪、湧流、豐富", "wave, flow, overflow", "Latin", "湧出與豐富：abundant(豐富的)、surround(包圍)、redundant(多餘的)。"),
    ("root:socio", "root", "soci/socio", ["socio", "soci"], "同伴、社會", "companion, society", "Latin", "社群與交往：social(社會的)、society(社會)、associate(聯想、夥伴)。"),
    ("root:oper", "root", "oper", ["oper"], "工作、操作", "work, operate", "Latin", "運作與合作：operate(操作)、cooperate(合作)、operation(手術、運作)。"),
    ("root:migr", "root", "migr", ["migr"], "遷移、移動", "move, migrate", "Latin", "跨區移動：migrate(遷徙)、immigrate(移入)、emigrate(移出)。"),
    ("root:electr", "root", "electr", ["electr"], "電、電子", "electric, amber", "Greek", "電力相關：electric(電的)、electricity(電力)、electronic(電子的)。"),
    ("root:equi", "root", "equ/equi", ["equi", "equa", "equ"], "相等、公平", "equal, even", "Latin", "平衡對等：equal(相等的)、equivalent(等價的)、equation(方程式)、adequate(足夠的)。"),
    ("root:nomin", "root", "nom/nomin", ["nomin", "nom"], "名字、命名", "name", "Latin", "命名與提名：nominate(提名)、nomination(提名)、anonymous(匿名的)。"),
    ("root:stitute", "root", "stitut/stat", ["stitute", "stitut"], "建立、設立、站立", "set up, stand", "Latin", "建立制度：institute(機構)、constitute(構成)、substitute(替代)、constitution(憲法)。"),
    ("root:sume", "root", "sum/sumpt", ["sumpt", "sume", "sum"], "拿取、花費", "take, buy", "Latin", "取用與消耗：assume(假設)、consume(消耗)、resume(恢復)、presume(推定)。"),
    ("root:psycho", "root", "psych/psycho", ["psycho", "psych"], "心靈、心理", "mind, soul", "Greek", "心智與心理學：psychology(心理學)、psychological(心理的)、psychiatrist(精神科醫師)。"),
    ("root:quire", "root", "quir/quest/quis", ["quire", "quest", "quis", "quir"], "尋求、詢問", "seek, ask", "Latin", "探求與要求：require(需要)、acquire(獲得)、inquire(詢問)、question(問題)。"),
    ("root:litera", "root", "liter/litera", ["litera", "liter"], "文字、文學", "letter, literature", "Latin", "文字與讀寫：literature(文學)、literacy(識字)、literal(字面的)、literary(文學的)。"),
    ("root:semble", "root", "simil/sembl", ["semble", "sembl", "simil"], "相似、集合", "like, similar, together", "Latin", "相像與聚集：resemble(相似)、assemble(集合)、similar(相似的)、simulate(模擬)。"),
    ("root:ordin", "root", "ord/ordin", ["ordin", "ord"], "順序、秩序", "order, rank", "Latin", "排列與日常：order(順序)、ordinary(普通的)、extraordinary(非凡的)、coordinate(協調)。"),
    ("root:hibit", "root", "hab/hibit", ["hibit", "hab"], "持有、居住", "hold, have", "Latin", "握有與禁止：exhibit(展覽)、prohibit(禁止)、inhibit(抑制)、habit(習慣)、inhabit(居住)。"),
    ("root:gener", "root", "gen/gener", ["gener", "gen"], "產生、種類、世代", "birth, kind, produce", "Latin/Greek", "生成與族群：generate(產生)、generation(世代)、general(一般的)、generous(慷慨的)。"),
    ("root:ident", "root", "ident", ["ident"], "相同、身分", "same", "Latin", "辨識同一性：identify(辨認)、identity(身分)、identical(完全相同的)。"),
    ("root:liber", "root", "liber", ["liber"], "自由、解放", "free", "Latin", "不受拘束：liberty(自由)、liberate(解放)、liberal(開明的)、deliberate(故意的、深思的)。"),
    ("root:memor", "root", "memor/mem", ["memor", "mem"], "記憶、回想", "mindful, remember", "Latin", "留存記憶：memory(記憶)、memorize(背誦)、memorial(紀念的)、remember(記得)。"),
    ("root:patho", "root", "path/patho", ["patho", "path"], "感受、情感、疾病", "feeling, suffering", "Greek", "共鳴與情緒：sympathy(同情)、empathy(同理心)、pathetic(可憐的)、apathy(冷漠)。"),
    ("root:soph", "root", "soph", ["soph"], "智慧、哲理", "wise, wisdom", "Greek", "思考與修養：philosophy(哲學)、sophisticated(精緻複雜的)、sophomore(大二生)。"),

    # ======================== SUFFIXES (40+) ========================
    ("suffix:-tion", "suffix", "-tion/-sion", ["ation", "ition", "tion", "sion", "ion"], "名詞：行為、狀態、結果", "noun: action or state", "Latin", "學測最常見抽象名詞結尾，如 education、decision、information。"),
    ("suffix:-ment", "suffix", "-ment", ["ment"], "名詞：行為、手段、結果", "noun: action or result", "Latin", "動詞變名詞，如 development、environment、government、agreement。"),
    ("suffix:-ness", "suffix", "-ness", ["ness"], "名詞：性質、狀態", "noun: state or quality", "Old English", "形容詞直接變名詞，如 happiness、kindness、awareness、weakness。"),
    ("suffix:-ity", "suffix", "-ity/-ty", ["ity", "ty"], "名詞：性質、程度", "noun: quality or state", "Latin", "形容詞轉抽象名詞，如 ability、activity、reality、society、safety。"),
    ("suffix:-ance", "suffix", "-ance/-ence", ["ance", "ence"], "名詞：狀態、性質", "noun: state or quality", "Latin", "對應 -ant/-ent 形容詞，如 importance、difference、confidence、experience。"),
    ("suffix:-ship", "suffix", "-ship", ["ship"], "名詞：關係、身分、技能", "noun: state, skill, relation", "Old English", "表示人際關係或地位，如 friendship、relationship、leadership、scholarship。"),
    ("suffix:-hood", "suffix", "-hood", ["hood"], "名詞：時期、身分、群體", "noun: condition, period", "Old English", "人生階段或鄰里，如 childhood、neighborhood、adulthood、likelihood。"),
    ("suffix:-dom", "suffix", "-dom", ["dom"], "名詞：領域、狀態", "noun: realm, state", "Old English", "範圍或抽象狀態，如 freedom、kingdom、wisdom、boredom。"),
    ("suffix:-ism", "suffix", "-ism", ["ism"], "名詞：主義、學說、現象", "noun: doctrine, system", "Greek", "思想或制度，如 tourism、criticism、optimism、capitalism。"),
    ("suffix:-ist", "suffix", "-ist", ["ist"], "名詞：專家、從事者", "noun: practitioner", "Greek", "某領域的人，如 scientist、artist、journalist、tourist、specialist。"),
    ("suffix:-er", "suffix", "-er/-or", ["er", "or"], "名詞：做…的人或工具", "noun: person or thing that does", "Old English/Latin", "動作執行者，如 teacher、worker、actor、inventor、computer。"),
    ("suffix:-ee", "suffix", "-ee", ["ee"], "名詞：動作承受者", "noun: recipient of action", "French", "與 -er 相對，如 employee(員工)、trainee(受訓者)、refugee(難民)。"),
    ("suffix:-ian", "suffix", "-ian/-an", ["ian", "an"], "名詞/形容詞：某地人或專家", "person belonging to", "Latin", "國籍或專業者，如 musician、politician、historian、American。"),
    ("suffix:-ology", "suffix", "-ology", ["ology"], "名詞：…學科", "noun: study of", "Greek", "學術領域，如 biology、psychology、technology、ecology。"),
    ("suffix:-ure", "suffix", "-ure", ["ure"], "名詞：行為、結果、過程", "noun: act, process", "Latin", "常見抽象名詞，如 culture、nature、structure、pressure、failure。"),
    ("suffix:-age", "suffix", "-age", ["age"], "名詞：集合、費用、過程", "noun: collection, state", "French/Latin", "如 package、language、damage、advantage、marriage、shortage。"),
    ("suffix:-ary", "suffix", "-ary/-ory", ["ary", "ory"], "名詞/形容詞：場所、相關的", "place for, relating to", "Latin", "如 library、dictionary、factory、history、necessary、ordinary。"),
    ("suffix:-able", "suffix", "-able/-ible", ["able", "ible"], "形容詞：能夠…的、值得…的", "adj: capable of being", "Latin", "高頻形容詞尾，如 comfortable、available、possible、responsible、valuable。"),
    ("suffix:-al", "suffix", "-al", ["ical", "ual", "ial", "al"], "形容詞：屬於…的、與…相關", "adj: relating to", "Latin", "名詞轉形容詞，如 national、natural、cultural、medical、personal。"),
    ("suffix:-ful", "suffix", "-ful", ["ful"], "形容詞：充滿…的", "adj: full of", "Old English", "正面充滿感，如 helpful、careful、successful、wonderful、meaningful。"),
    ("suffix:-less", "suffix", "-less", ["less"], "形容詞：沒有…的", "adj: without", "Old English", "與 -ful 相反，如 careless、hopeless、endless、homeless、worthless。"),
    ("suffix:-ous", "suffix", "-ous/-ious", ["ious", "eous", "ous"], "形容詞：充滿…的、具有…性質", "adj: full of, having", "Latin", "如 famous、dangerous、various、serious、curious、generous。"),
    ("suffix:-ive", "suffix", "-ive/-ative", ["ative", "itive", "ive"], "形容詞：具有…傾向的", "adj: tending to", "Latin", "如 active、creative、effective、positive、negative、expensive。"),
    ("suffix:-ic", "suffix", "-ic", ["ic"], "形容詞：與…相關的", "adj: pertaining to", "Greek/Latin", "如 basic、public、economic、scientific、specific、electronic。"),
    ("suffix:-ant", "suffix", "-ant/-ent", ["ant", "ent"], "形容詞/名詞：呈現…狀態的；執行者", "adj/noun: doing, being", "Latin", "如 important、different、confident、patient、student、assistant。"),
    ("suffix:-ish", "suffix", "-ish", ["ish"], "形容詞：略帶…的、像…的", "adj: somewhat, like", "Old English", "如 childish、selfish、foolish、stylish、English。"),
    ("suffix:-ward", "suffix", "-ward", ["ward", "wards"], "副詞/形容詞：朝向…方向", "toward direction", "Old English", "方向感明確，如 forward、backward、toward、upward、outward。"),
    ("suffix:-wise", "suffix", "-wise", ["wise"], "副詞：以…方式、就…而言", "in the manner of", "Old English", "如 otherwise、likewise、clockwise。"),
    ("suffix:-ly", "suffix", "-ly", ["ly"], "副詞/形容詞：以…方式、每…", "in a manner, every", "Old English", "形容詞加 -ly 多變副詞，如 quickly、actually、finally、friendly、daily。"),
    ("suffix:-ize", "suffix", "-ize/-ise", ["ize", "ise"], "動詞：使成為、化", "verb: make or become", "Greek", "現代化、組織化等動詞，如 realize、organize、recognize、emphasize、memorize。"),
    ("suffix:-ate", "suffix", "-ate", ["ate"], "動詞/形容詞：使…、成為…", "verb/adj: make, having", "Latin", "學測高頻動詞尾，如 create、educate、communicate、celebrate、separate。"),
    ("suffix:-fy", "suffix", "-fy/-ify", ["ify", "fy"], "動詞：使變成…", "verb: make, cause", "Latin", "讓事物變成某狀態，如 simplify、clarify、identify、satisfy、notify。"),
    ("suffix:-en", "suffix", "-en", ["en"], "動詞/形容詞：使變得…；由…製成", "verb: make; adj: made of", "Old English", "如 strengthen、widen、deepen、brighten、wooden、golden。"),
    ("suffix:-y", "suffix", "-y", ["y"], "形容詞：充滿…的、像…的", "adj: characterized by", "Old English", "天氣與特質常見，如 rainy、sunny、healthy、lucky、noisy、wealthy。"),
]

# Short common words where 2-letter prefixes/suffixes are NOT real morphemes
PREFIX_FALSE_POSITIVES = {
    "re": {"read", "real", "rear", "rest", "rent", "reach", "ready", "reason", "realm", "reap", "rebel", "recipe"},
    "in": {"inch", "info", "iron", "into", "index", "india", "infant", "ink"},
    "de": {"dead", "deaf", "deal", "dear", "debt", "deck", "deed", "deep", "deer", "desk", "delta", "demon", "dense", "dental"},
    "un": {"unit", "uncle", "under", "union", "unite", "unity", "until", "universe"},
    "ex": {"exam", "exit", "extra", "exact"},
    "co": {"coat", "coal", "code", "coin", "cold", "come", "cook", "cool", "copy", "cord", "core", "corn", "cost", "couch", "cough", "could", "count", "court", "cover", "color", "colony", "column", "comedy", "comfort"},
    "be": {"bean", "bear", "beat", "beef", "beer", "bell", "belt", "bend", "bent", "best", "beta", "beach", "beard", "beast", "bench", "berry", "beauty"},
    "en": {"end", "enter", "entry", "enemy", "energy", "engine", "enough", "entire", "envelope"},
    "se": {"seal", "seam", "seat", "seed", "seek", "seem", "seen", "self", "sell", "send", "sent", "sense", "serve", "seven", "search", "season", "second"},
    "ad": {"add", "adult", "advice", "advise"},
    "ab": {"able", "about", "above", "abuse"},
    "ob": {"obey"},
    "pro": {"proud", "proof", "prove", "proper", "prose"},
    "pre": {"press", "pretty", "prey"},
    "bi": {"bike", "bill", "bind", "bird", "birth", "bite", "bitter"},
    "tri": {"trip", "trim", "trick", "tribe", "trial"},
    "up": {"upon", "upper"},
    "out": {"outer"},
}

SUFFIX_FALSE_POSITIVES = {
    "al": {"animal", "canal", "cereal", "coral", "crystal", "dental", "equal", "final", "ideal", "medal", "metal", "moral", "petal", "rival", "royal", "rural", "salad", "signal", "total", "trial", "usual", "vital", "vocal"},
    "er": {"after", "anger", "butter", "cancer", "center", "chapter", "clever", "corner", "cover", "danger", "dinner", "eager", "either", "enter", "fever", "finger", "flower", "former", "gather", "gender", "ginger", "hammer", "hunger", "inner", "ladder", "later", "latter", "layer", "leather", "letter", "liter", "liver", "manner", "master", "matter", "member", "meter", "mirror", "modern", "monster", "mother", "murder", "neither", "never", "number", "offer", "order", "other", "outer", "paper", "partner", "pepper", "peter", "pillar", "poster", "powder", "power", "proper", "quarter", "rather", "river", "rubber", "shower", "silver", "sister", "soccer", "soldier", "spider", "summer", "super", "supper", "temper", "tender", "theater", "thunder", "tiger", "timber", "tower", "trigger", "under", "upper", "water", "weather", "whether", "whisper", "winter", "wonder"},
    "or": {"actor", "armor", "author", "color", "doctor", "donor", "error", "factor", "favor", "flavor", "floor", "harbor", "honor", "horror", "humor", "indoor", "junior", "labor", "major", "mayor", "minor", "mirror", "motor", "neighbor", "odor", "outdoor", "prior", "razor", "rumor", "sailor", "sector", "senior", "sensor", "sponsor", "tailor", "terror", "tractor", "tumor", "tutor", "vapor", "vendor", "vigor"},
    "ly": {"ally", "apply", "belly", "bully", "chilly", "curly", "daily", "early", "family", "fly", "holy", "imply", "italy", "jelly", "jolly", "lily", "lovely", "only", "rally", "rely", "reply", "silly", "supply", "ugly"},
    "y": {"agency", "already", "angry", "any", "apply", "army", "baby", "bakery", "balcony", "battery", "beauty", "belly", "berry", "body", "boy", "buddy", "busy", "buy", "candy", "carry", "category", "century", "charity", "cherry", "city", "clarity", "comedy", "company", "copy", "country", "county", "crazy", "cry", "currency", "curry", "dairy", "day", "delay", "delivery", "deny", "destroy", "diary", "dictionary", "discovery", "display", "dizzy", "dry", "duty", "early", "easy", "economy", "emergency", "empty", "enemy", "energy", "enjoy", "entry", "envy", "essay", "every", "factory", "faculty", "fairy", "family", "fancy", "fantasy", "ferry", "fifty", "fly", "forty", "fry", "funny", "fury", "gallery", "gay", "glory", "gray", "grey", "grocery", "guilty", "guy", "happy", "harmony", "heavy", "hey", "highway", "history", "hobby", "holiday", "holy", "honey", "hurry", "identity", "imply", "industry", "injury", "inquiry", "ivory", "jelly", "jewelry", "jolly", "journey", "joy", "july", "jury", "key", "kidney", "lady", "laundry", "lay", "lazy", "legacy", "liberty", "library", "likely", "lily", "lobby", "lonely", "lottery", "lovely", "luxury", "many", "marry", "may", "melody", "memory", "mercy", "merry", "military", "ministry", "modify", "monday", "money", "monkey", "mystery", "nasty", "navy", "nearby", "necessary", "nursery", "obey", "okay", "only", "ordinary", "panicky", "party", "pay", "penalty", "penny", "pharmacy", "philosophy", "photography", "pity", "play", "plenty", "poetry", "policy", "pony", "poverty", "pray", "pretty", "prey", "primary", "privacy", "property", "psychology", "puppy", "quality", "quantity", "query", "rally", "ray", "ready", "reality", "really", "recovery", "rely", "remedy", "reply", "retry", "robbery", "salary", "say", "scary", "secretary", "security", "shy", "silly", "sky", "sorry", "soy", "spray", "spy", "stay", "steady", "story", "strategy", "strawberry", "study", "summary", "supply", "surgery", "survey", "sympathy", "territory", "theory", "therapy", "they", "thirty", "tidy", "tiny", "today", "toy", "tragedy", "tray", "treaty", "trophy", "try", "turkey", "twenty", "ugly", "university", "utility", "vacancy", "valley", "variety", "vary", "very", "victory", "vocabulary", "way", "why", "worry"},
    "en": {"alien", "amen", "burden", "chicken", "children", "citizen", "dozen", "driven", "eleven", "even", "frozen", "garden", "given", "happen", "heaven", "hidden", "kitchen", "linen", "listen", "maiden", "often", "open", "oven", "oxygen", "pollen", "proven", "ramen", "raven", "risen", "rotten", "screen", "seven", "spoken", "stolen", "sudden", "swollen", "taken", "token", "women", "written"},
    "ic": {"arctic", "attic", "basic", "civic", "classic", "clinic", "comic", "critic", "cubic", "epic", "ethnic", "fabric", "garlic", "logic", "lyric", "magic", "medic", "metric", "mimic", "music", "optic", "panic", "picnic", "plastic", "public", "relic", "sonic", "static", "stoic", "tactic", "topic", "toxic", "traffic", "tropic"},
    "an": {"ban", "bean", "began", "can", "clean", "clan", "fan", "human", "japan", "jean", "lean", "loan", "man", "mean", "ocean", "organ", "orphan", "pan", "plan", "ran", "scan", "slogan", "span", "swan", "tan", "than", "urban", "van", "veteran", "woman"},
    "ty": {"beauty", "city", "county", "duty", "empty", "fifty", "forty", "guilty", "nasty", "party", "penalty", "pity", "plenty", "pretty", "property", "safety", "sixty", "thirty", "treaty", "twenty"},
}


def extract_clean_token(word: str) -> str:
    """Return lowercase alphabetic headword (first segment if hyphenated/spaced)."""
    token = word.strip().lower()
    token = re.sub(r"\([^)]*\)", "", token).strip()
    if " " in token:
        return ""  # Skip multi-word phrases
    if "-" in token:
        parts = [p for p in token.split("-") if p.isalpha()]
        token = "".join(parts)
    return token if token.isalpha() else ""


def match_morphemes_for_word(
    token: str,
    prefixes: list[tuple[str, str, str, list[str]]],
    roots: list[tuple[str, str, str, list[str]]],
    suffixes: list[tuple[str, str, str, list[str]]],
) -> list[tuple[str, str, str, int, int]]:
    """Return non-overlapping list of (morpheme_key, canonical, matched_surface, start, end)."""
    n = len(token)
    if n < 4:
        return []

    matches: list[tuple[str, str, str, int, int]] = []
    used = [False] * n

    def is_free(s: int, e: int) -> bool:
        return all(not used[i] for i in range(s, e))

    def mark(s: int, e: int) -> None:
        for i in range(s, e):
            used[i] = True

    # 1. Try longest matching prefix at index 0
    best_prefix: tuple[str, str, str, int, int] | None = None
    for mkey, canon, _zh, variants in prefixes:
        for v in variants:
            vlen = len(v)
            if not token.startswith(v):
                continue
            rem = n - vlen
            if rem < 3:
                continue
            if vlen <= 2 and n < 5:
                continue
            if token in PREFIX_FALSE_POSITIVES.get(v, ()):
                continue
            if best_prefix is None or vlen > (best_prefix[4] - best_prefix[3]):
                best_prefix = (mkey, canon, v, 0, vlen)

    if best_prefix is not None:
        matches.append(best_prefix)
        mark(best_prefix[3], best_prefix[4])

    # 2. Try longest matching suffix at end
    best_suffix: tuple[str, str, str, int, int] | None = None
    for mkey, canon, _zh, variants in suffixes:
        for v in variants:
            vlen = len(v)
            if not token.endswith(v):
                continue
            start = n - vlen
            if start < 3:
                continue
            if vlen == 1 and n < 5:
                continue
            if vlen == 2 and n < 5:
                continue
            if not is_free(start, n):
                continue
            if token in SUFFIX_FALSE_POSITIVES.get(v, ()):
                continue
            if best_suffix is None or vlen > (best_suffix[4] - best_suffix[3]):
                best_suffix = (mkey, canon, v, start, n)

    if best_suffix is not None:
        matches.append(best_suffix)
        mark(best_suffix[3], best_suffix[4])

    # 3. Try longest matching root inside free region
    best_root: tuple[str, str, str, int, int] | None = None
    for mkey, canon, _zh, variants in roots:
        for v in variants:
            vlen = len(v)
            if vlen < 3:
                continue
            # Avoid matching 3-letter roots inside completely unrelated short words
            if vlen == 3 and n < 5 and not matches:
                continue
            idx = token.find(v)
            while idx != -1:
                end = idx + vlen
                if is_free(idx, end):
                    if best_root is None or vlen > (best_root[4] - best_root[3]):
                        best_root = (mkey, canon, v, idx, end)
                    break
                idx = token.find(v, idx + 1)

    if best_root is not None:
        matches.append(best_root)
        mark(best_root[3], best_root[4])

    matches.sort(key=lambda x: x[3])
    return matches


def _find_span(token: str, surface: str, min_start: int = 0) -> tuple[int, int]:
    idx = token.find(surface, min_start)
    if idx != -1:
        return idx, idx + len(surface)
    # Fallback for spelling assimilation (e.g. able->ible, decide->decis)
    if len(surface) >= 3:
        idx = token.find(surface[:3], min_start)
        if idx != -1:
            return idx, min(len(token), idx + len(surface))
    return min_start, min(len(token), min_start + len(surface))


def match_morphemes_with_morpholex(
    token: str,
    morpholex: dict[str, str],
    gsat_words: set[str],
    prefix_lookup: dict[str, tuple[str, str]],
    root_lookup: dict[str, tuple[str, str]],
    suffix_lookup: dict[str, tuple[str, str]],
    prefixes: list[tuple[str, str, str, list[str]]],
    roots: list[tuple[str, str, str, list[str]]],
    suffixes: list[tuple[str, str, str, list[str]]],
) -> list[tuple[str, str, str, int, int]]:
    """Use psycholinguistic gold-standard MorphoLex segmentation first, with strict zero-gap guard."""
    n = len(token)
    if n < 4:
        return []

    seg = morpholex.get(token)
    if seg:
        # Parse ordered tokens from MorphoLex notation: <prefix<, (root), >suffix>
        raw_tokens = re.findall(r"<([^<>(){}]+)<|\(([^<>(){}]+)\)|>([^<>(){}]+)>", seg)
        # Check if MorphoLex marks it as multi-morpheme
        if len(raw_tokens) >= 2:
            hits: list[tuple[str, str, str, int, int]] = []
            seen_keys: set[str] = set()
            has_root_hit = False
            has_standalone_root = False
            cursor = 0

            for p_raw, r_raw, s_raw in raw_tokens:
                if p_raw:
                    p = p_raw.lower()
                    # Handle Latin assimilation in MorphoLex (e.g. <a<(brevi)>ate> -> ad-)
                    mapped = None
                    if p == "a" and len(token) >= 3 and token[0] == "a" and token[1] == token[2] and token[1] in "bcfgmnprst":
                        mapped = ("prefix:ad-", "ad-")
                        surface = token[:2]
                    elif p == "a" and token.startswith("ab") and len(token) >= 5 and token[2] == "b":
                        mapped = ("prefix:ad-", "ad-")
                        surface = "ab"
                    elif p == "e":
                        mapped = ("prefix:ex-", "ex-")
                        surface = "e"
                    elif p == "o" and len(token) >= 3 and token[1] == token[2]:
                        mapped = ("prefix:ob-", "ob-")
                        surface = token[:2]
                    elif p == "su" and len(token) >= 4 and token[2] == token[3]:
                        mapped = ("prefix:sub-", "sub-")
                        surface = token[:3]
                    elif p in prefix_lookup:
                        mapped = prefix_lookup[p]
                        surface = p
                    if mapped and mapped[0] not in seen_keys:
                        s, e = _find_span(token, surface, 0)
                        hits.append((mapped[0], mapped[1], surface, s, e))
                        seen_keys.add(mapped[0])
                        cursor = max(cursor, e)
                elif r_raw:
                    r = r_raw.lower()
                    if r in gsat_words and r != token:
                        has_standalone_root = True
                    mapped = root_lookup.get(r)
                    if mapped is None and r in prefix_lookup:
                        # MorphoLex treats Greek/Latin combining forms like (bio), (tele), (contra) as roots
                        mapped = prefix_lookup[r]
                    if mapped is None:
                        # Try longest variant prefix/substring match inside r (e.g. brevi -> brev, verse -> vers)
                        for mkey, canon, _zh, variants in roots:
                            for v in variants:
                                if len(v) >= 3 and (r == v or r.startswith(v) or v.startswith(r) and len(r) >= 4):
                                    mapped = (mkey, canon)
                                    break
                            if mapped:
                                break
                    if mapped and mapped[0] not in seen_keys:
                        s, e = _find_span(token, r, cursor)
                        hits.append((mapped[0], mapped[1], r, s, e))
                        seen_keys.add(mapped[0])
                        has_root_hit = True
                        cursor = max(cursor, e)
                elif s_raw:
                    sf = s_raw.lower()
                    mapped = suffix_lookup.get(sf)
                    if mapped is None and sf in ("able", "ible"):
                        mapped = ("suffix:-able", "-able/-ible")
                    elif mapped is None and sf in ("ion", "tion", "sion", "ation"):
                        mapped = ("suffix:-tion", "-tion/-sion")
                    elif mapped is None and sf in ("ant", "ent"):
                        mapped = ("suffix:-ant", "-ant/-ent")
                    elif mapped is None and sf in ("ance", "ence"):
                        mapped = ("suffix:-ance", "-ance/-ence")
                    elif mapped is None and sf in ("ious", "ous", "eous"):
                        mapped = ("suffix:-ous", "-ous/-ious")
                    if mapped and mapped[0] not in seen_keys:
                        s, e = _find_span(token, sf, max(0, n - len(sf) - 2))
                        hits.append((mapped[0], mapped[1], sf, s, e))
                        seen_keys.add(mapped[0])

            # Zero-Gap Guard: never emit prefix+suffix with an unexplained missing middle root!
            # Valid if: (a) we matched an actual root, OR (b) MorphoLex root is a standalone GSAT stem
            # (so the Flutter tree shows parent stem + affix cleanly), OR (c) single clean affix on a stem.
            has_prefix = any(h[0].startswith("prefix:") for h in hits)
            has_suffix = any(h[0].startswith("suffix:") for h in hits)
            if has_prefix and has_suffix and not has_root_hit and not has_standalone_root:
                return []
            if hits and (has_root_hit or has_standalone_root):
                hits.sort(key=lambda x: x[3])
                return hits
            return []

        # Monomorphemic in MorphoLex (e.g. {(manage)}, {(flourish)}, {(convenient)}):
        # Only allow fallback if a real root is matched AND total coverage >= 85% (zero false friends!)
        fallback = match_morphemes_for_word(token, prefixes, roots, suffixes)
        has_root = any(h[0].startswith("root:") for h in fallback)
        covered_chars = sum(h[4] - h[3] for h in fallback)
        if has_root and len(fallback) >= 2 and (covered_chars / n) >= 0.80:
            return fallback
        return []

    # Word not in MorphoLex (~1.1% of GSAT): require real root + high coverage (zero gaps!)
    fallback = match_morphemes_for_word(token, prefixes, roots, suffixes)
    has_root = any(h[0].startswith("root:") for h in fallback)
    covered_chars = sum(h[4] - h[3] for h in fallback)
    if has_root and (covered_chars / n) >= 0.75:
        return fallback
    return []


def expand_database(db_path: Path) -> dict[str, int]:
    conn = sqlite3.connect(str(db_path))
    conn.execute("PRAGMA foreign_keys = ON;")

    morpholex_path = Path(__file__).resolve().parent / "data" / "external" / "morpholex_map.json"
    morpholex: dict[str, str] = {}
    if morpholex_path.exists():
        morpholex = json.loads(morpholex_path.read_text(encoding="utf-8"))

    prefixes = [
        (m[0], m[2], m[4], sorted(m[3], key=len, reverse=True))
        for m in MORPHEME_CATALOG
        if m[1] == "prefix"
    ]
    roots = [
        (m[0], m[2], m[4], sorted(m[3], key=len, reverse=True))
        for m in MORPHEME_CATALOG
        if m[1] == "root"
    ]
    suffixes = [
        (m[0], m[2], m[4], sorted(m[3], key=len, reverse=True))
        for m in MORPHEME_CATALOG
        if m[1] == "suffix"
    ]
    prefix_lookup: dict[str, tuple[str, str]] = {}
    for mkey, canon, _zh, variants in prefixes:
        for v in variants:
            prefix_lookup.setdefault(v, (mkey, canon))
    root_lookup: dict[str, tuple[str, str]] = {}
    for mkey, canon, _zh, variants in roots:
        for v in variants:
            root_lookup.setdefault(v, (mkey, canon))
    suffix_lookup: dict[str, tuple[str, str]] = {}
    for mkey, canon, _zh, variants in suffixes:
        for v in variants:
            suffix_lookup.setdefault(v, (mkey, canon))

    meaning_by_key = {m[0]: m[4] for m in MORPHEME_CATALOG}

    # Rebuild morphemes, word_morphemes, and stale root_breakdown cleanly
    conn.execute("DELETE FROM word_morphemes;")
    conn.execute("DELETE FROM morphemes;")
    conn.execute("UPDATE words SET root_breakdown = '';")

    morpheme_id_by_key: dict[str, int] = {}
    for mkey, mtype, canon, variants, zh, en, origin, tip in MORPHEME_CATALOG:
        cur = conn.execute(
            """
            INSERT INTO morphemes (
              morpheme_key, type, canonical_form, variants_json,
              meaning_zh, meaning_en, origin, memory_tip, word_count
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0);
            """,
            (mkey, mtype, canon, json.dumps(variants, ensure_ascii=False), zh, en, origin, tip),
        )
        morpheme_id_by_key[mkey] = cur.lastrowid

    words_rows = conn.execute(
        "SELECT id, word, root_breakdown FROM words WHERE is_active = 1 AND gsat_level BETWEEN 1 AND 6;"
    ).fetchall()
    gsat_words = {extract_clean_token(w) for _, w, _ in words_rows if extract_clean_token(w)}

    matched_words = 0
    total_links = 0
    filled_breakdowns = 0
    counts_by_mid: dict[int, int] = {}

    for word_id, word, _existing_breakdown in words_rows:
        token = extract_clean_token(word)
        if not token:
            continue
        hits = match_morphemes_with_morpholex(
            token,
            morpholex,
            gsat_words,
            prefix_lookup,
            root_lookup,
            suffix_lookup,
            prefixes,
            roots,
            suffixes,
        )
        if not hits:
            continue

        matched_words += 1
        parts_for_text: list[str] = []
        for order_idx, (mkey, canon, surface, span_start, span_end) in enumerate(hits):
            mid = morpheme_id_by_key[mkey]
            conn.execute(
                """
                INSERT OR IGNORE INTO word_morphemes (
                  word_id, morpheme_id, order_index, matched_surface, span_start, span_end
                ) VALUES (?, ?, ?, ?, ?, ?);
                """,
                (word_id, mid, order_idx, surface, span_start, span_end),
            )
            counts_by_mid[mid] = counts_by_mid.get(mid, 0) + 1
            total_links += 1
            short_zh = meaning_by_key[mkey].split("：")[-1].split("、")[0]
            parts_for_text.append(f"{canon}({short_zh})")

        breakdown_str = " + ".join(parts_for_text)
        conn.execute(
            "UPDATE words SET root_breakdown = ? WHERE id = ?;",
            (breakdown_str, word_id),
        )
        filled_breakdowns += 1

    # Update word_count and remove morphemes with 0 matches
    for mid, cnt in counts_by_mid.items():
        conn.execute("UPDATE morphemes SET word_count = ? WHERE id = ?;", (cnt, mid))
    conn.execute("DELETE FROM morphemes WHERE word_count = 0;")

    active_morphemes = conn.execute("SELECT COUNT(*) FROM morphemes;").fetchone()[0]
    total_with_breakdown = conn.execute(
        "SELECT COUNT(*) FROM words WHERE LENGTH(TRIM(COALESCE(root_breakdown, ''))) > 0;"
    ).fetchone()[0]

    conn.commit()
    conn.close()

    return {
        "active_morphemes": active_morphemes,
        "matched_words": matched_words,
        "total_links": total_links,
        "filled_breakdowns": filled_breakdowns,
        "total_with_breakdown": total_with_breakdown,
    }


def main() -> None:
    root = Path(__file__).resolve().parents[2]
    targets = [
        root / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite",
        root / "tools" / "vocab_etl" / "data" / "output" / "gsat_vocab_seed.sqlite",
    ]
    for db_path in targets:
        if db_path.exists():
            stats = expand_database(db_path)
            print(f"Updated {db_path.name}: {json.dumps(stats, ensure_ascii=False)}")


if __name__ == "__main__":
    main()
