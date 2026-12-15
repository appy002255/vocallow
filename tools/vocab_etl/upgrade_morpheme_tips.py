"""Upgrade dry word-list & machine-tagged morpheme memory_tips into concise origin + imagery explanations."""

from __future__ import annotations

import re
import sqlite3
from pathlib import Path

DB_PATH = Path(__file__).resolve().parents[2] / "app" / "assets" / "db" / "gsat_vocab_seed.sqlite"

CURATED_TIPS: dict[str, str] = {
    # --- Prefixes ---
    "prefix:con-": "源自拉丁文 cum（共同），象徵多股力量或事物凝聚在一起。",
    "prefix:re-": "源自拉丁文，象徵向後退回原位或再次重複同一動作。",
    "prefix:ad-": "源自拉丁文 ad（朝向），象徵朝目標靠近、依附或持續增加（常隨後方子音同化為 ac-/ap-/at- 等）。",
    "prefix:in_into-": "源自拉丁文 in（進入），象徵由外往內進入空間，或使事物進入某種狀態。",
    "prefix:in-": "源自拉丁文否定前綴（常隨後方子音同化為 im-/il-/ir-），象徵不、無或缺少。",
    "prefix:ex-": "源自拉丁文 ex（向外），象徵從內部向外發出、離開或徹底完成。",
    "prefix:de-": "源自拉丁文 de（向下），象徵水位下降、往下剝除或反轉去除。",
    "prefix:dis-": "源自拉丁文，象徵一分為二地散開、分離或否定原本狀態。",
    "prefix:pro-": "源自拉丁文 pro（向前），象徵站在前方推動、贊成或代替發言。",
    "prefix:sub-": "源自拉丁文 sub（在下方），象徵位在底層支撐，或位置較低、次一級的狀態。",
    "prefix:pre-": "源自拉丁文 prae（在前），象徵在時間發生之前或順序排在最前面。",
    "prefix:en-": "源自拉丁文與法文，象徵把人或事物放進某個狀態或範圍中，將名詞與形容詞轉為動詞。",
    "prefix:ob-": "源自拉丁文 ob（迎面），象徵迎面擋在前方、朝向或彼此對抗。",
    "prefix:inter-": "源自拉丁文 inter（在…之間），象徵兩者或多者之間雙向互通與連結。",
    "prefix:ab-": "源自拉丁文 ab（離開），象徵遠離中心、偏離常軌或吸納抽離。",
    "prefix:per-": "源自拉丁文 per（穿過），象徵從頭到尾徹底貫穿，引申為完全或每一個。",
    "prefix:super-": "源自拉丁文 super（在上方），象徵位在最上層、超越一般標準或格外強大。",
    "prefix:be-": "源自古英語，象徵使某物成為特定狀態，或位在旁邊圍繞。",
    "prefix:trans-": "源自拉丁文 trans（跨越），象徵越過邊界從這一端轉移到另一端。",
    "prefix:sym-": "源自希臘文 syn（共同，在 b/p/m 前作 sym-），象徵節奏相同、彼此呼應與共鳴。",
    "prefix:dia-": "源自希臘文 dia（穿過），象徵光線或對話貫穿兩端、對談交流。",
    "prefix:mis-": "源自古英語，象徵走錯方向、看錯或帶有壞結果的行為。",
    "prefix:over-": "源自古英語，象徵位置覆蓋在上方，或超過正常限度。",
    "prefix:para-": "源自希臘文 para（在旁），象徵並排站在旁邊、平行對照或輔助防禦。",
    "prefix:tele-": "源自希臘文 tele（遙遠），象徵聲音與影像跨越遙遠距離傳遞。",
    "prefix:under-": "源自古英語，象徵墊在底部之下，或數量、評價不足。",
    "prefix:uni-": "源自拉丁文 unus（一），象徵全體合而為一、單一且一致。",
    "prefix:un-": "源自古英語，表示「不、非」或將原動作倒轉解開。",
    "prefix:out-": "源自古英語，象徵跑到外面去，或在表現上超越、勝過他人。",
    "prefix:non-": "源自拉丁文 non（非），中性地表示「不是、沒有」，不帶強烈的對立感。",
    "prefix:bi-": "源自拉丁文 bis（兩倍），象徵成雙、兩個或每兩次一次。",
    "prefix:anti-": "源自希臘文 anti（反對），象徵站在對面抵擋、抗衡或相反作用。",
    "prefix:auto-": "源自希臘文 autos（自己），象徵不假外力、自行運轉。",
    "prefix:bio-": "源自希臘文 bios（生命），象徵有機生命體與自然生物現象。",
    "prefix:eco-": "源自希臘文 oikos（家園），象徵生物賴以生存的地球家園與生態環境。",
    "prefix:geo-": "源自希臘文 ge（大地），象徵腳下的土地與地球構造。",
    "prefix:micro-": "源自希臘文 mikros（極小），象徵肉眼難以看清的微小尺度。",
    "prefix:mono-": "源自希臘文 monos（單一），象徵獨一無二或單獨一人。",
    "prefix:multi-": "源自拉丁文 multus（多），象徵數量龐大、多種面向並存。",
    "prefix:post-": "源自拉丁文 post（在後），象徵時間或順序排在事件結束之後。",
    "prefix:se-": "源自拉丁文 se（分開），象徵主動避開人群、單獨分開到一旁。",
    "prefix:fore-": "源自古英語，象徵時間或空間排在最前面、預先出現。",
    "prefix:up-": "源自古英語，象徵位置往上抬升或狀態向上進步。",
    "prefix:counter-": "源自拉丁文 contra 經法文演變，象徵朝反方向迎擊或相互抵銷。",
    "prefix:ante-": "源自拉丁文 ante（在前），象徵比某件事更早發生在前面。",
    "prefix:bene-": "源自拉丁文 bene（好），象徵帶來益處、良善與祝福。",
    "prefix:circum-": "源自拉丁文 circum（圓周），象徵繞著圓圈環繞在四周。",
    "prefix:extra-": "源自拉丁文 extra（在界外），象徵跳出常規邊界之外、格外突出。",
    "prefix:hydro-": "源自希臘文 hydor（水），象徵流動的水與液體能量。",
    "prefix:intra-": "源自拉丁文 intra（在內部），象徵限定在組織或結構內部運作。",
    "prefix:photo-": "源自希臘文 phos（光），象徵太陽光線與光影成像。",
    "prefix:thermo-": "源自希臘文 therme（熱），象徵熱能流動與溫度變化。",
    "prefix:tri-": "源自拉丁與希臘文，象徵數字「三」或三者結合。",

    # --- Suffixes ---
    "suffix:-tion": "源自拉丁名詞後綴 -tio，將動詞凝結為抽象的行為、狀態或結果。",
    "suffix:-al": "源自拉丁文 -alis，加在名詞後轉成「屬於…的」形容詞，也可構成動作名詞。",
    "suffix:-ate": "源自拉丁過去分詞詞幹，多用來將字根轉為「使…成為」的動詞或形容詞。",
    "suffix:-er": "源自古英語與拉丁文 -or，象徵「執行該動作的人或工具設備」。",
    "suffix:-ant": "源自拉丁現在分詞詞尾，表示「呈現該狀態的形容詞」或「執行者名詞」。",
    "suffix:-ity": "源自拉丁文 -itas 經法文演變，將具體形容詞抽象化為「性質或程度」名詞。",
    "suffix:-ive": "源自拉丁文 -ivus，表示主體「具有做某件事的傾向或能力」。",
    "suffix:-ic": "源自希臘與拉丁文，表示「與該領域或性質相關的」形容詞。",
    "suffix:-able": "源自拉丁文 -abilis，象徵「能夠被…的」或「值得如此對待的」潛在可能。",
    "suffix:-ance": "源自拉丁文 -antia/-entia，將 -ant/-ent 形容詞轉為抽象「狀態或性質」名詞。",
    "suffix:-ous": "源自拉丁文 -osus，象徵「充滿、富含某種特質的」形容詞。",
    "suffix:-ful": "源自古英語 full（滿），象徵心中或物品「裝滿了該特質」。",
    "suffix:-ary": "源自拉丁文 -arius/-orius，多指「與之相關的形容詞」或「專門的場所、人員」。",
    "suffix:-ure": "源自拉丁文 -ura，將動作轉為具體可見的「結果、制度或過程」。",
    "suffix:-y": "源自古英語與拉丁文，加在名詞後表示「充滿…、像…的」，或構成抽象性質名詞。",
    "suffix:-ize": "源自希臘文 -izein，象徵「使事物變成、化作某種狀態」的動詞化詞尾。",
    "suffix:-en": "源自古英語，加在形容詞後表「使變得…」，加在物質名詞後表「由…製成的」。",
    "suffix:-age": "源自拉丁文經古法文演變，象徵「集合總稱、費用、過程或狀態」。",
    "suffix:-ment": "源自拉丁文 -mentum 經法文演變，象徵「促成動作的手段、過程或具體結果」。",
    "suffix:-ly": "源自古英語 lic（身體／外貌），加在形容詞後表示「以…方式」，加在名詞後表「像…的、每…」。",
    "suffix:-fy": "源自拉丁文 facere（做），加在字尾表示「使變成、讓它成為…」。",
    "suffix:-ist": "源自希臘文 -istes，象徵「專精於某領域的人、學者或主義奉行者」。",
    "suffix:-ian": "源自拉丁文 -anus，表示「來自某地的人、相關領域專家或屬於某時代的」。",
    "suffix:-ish": "源自古英語，象徵「略帶某種氣息的、像…的」，也常見於來自法文的動詞結尾。",
    "suffix:-ism": "源自希臘文 -ismos，將概念提升為「整套思想主義、學說或社會現象」。",
    "suffix:-ward": "源自古英語 weard（轉向），表示「朝向某個方向移動或面對」。",
    "suffix:-ship": "源自古英語 -scipe，象徵「人與人之間的關係、身分地位或專業技能」。",
    "suffix:-less": "源自古英語 leas（缺少），與 -ful 相反，象徵「完全沒有、失去某物」。",
    "suffix:-ness": "源自古英語，最純粹地將形容詞轉為「抽象性質或狀態」名詞。",
    "suffix:-hood": "源自古英語 had（身分／狀態），象徵「人生階段的時期、身分或群體」。",
    "suffix:-dom": "源自古英語 dom（判斷／領域），象徵「管轄的領域或整體狀態」。",
    "suffix:-ee": "源自法文過去分詞 -é，與 -er（施動者）相對，專門指「接受動作的對象」。",
    "suffix:-cy": "源自希臘與拉丁文抽象名詞尾，象徵「某種性質、狀態或職位頭銜」。",
    "suffix:-wise": "源自古英語 wise（方式），表示「朝…方向或就…方面而言」。",

    # --- High-frequency roots (wc >= 5) ---
    "root:cap": "源自拉丁文 capere，象徵伸出雙手「抓取、捉住並容納在手中」。",
    "root:vis": "源自拉丁文 videre，象徵睜開雙眼「看見、視線所及」的視覺體驗。",
    "root:ced": "源自拉丁文 cedere，象徵「邁步向前走、讓開道路或退讓」。",
    "root:spect": "源自拉丁文 specere，象徵戴上眼鏡（spectacles）專注地「觀看、審視」。",
    "root:plic": "源自拉丁文 plicare，象徵把紙張或布料「一層層折疊、重疊」。",
    "root:tain": "源自拉丁文 tenere，象徵五指「緊緊握住、拉住不放」並持續保持。",
    "root:duc": "源自拉丁文 ducere，象徵在前方持燈「引導、帶領路線與方向」。",
    "root:graph": "源自希臘文 graphein，象徵用筆在紙上「刻畫、書寫與留下影像紀錄」。",
    "root:vers": "源自拉丁文 vertere，象徵「旋轉調頭、改變原本朝向」。",
    "root:ven": "源自拉丁文 venire，象徵腳步「走過來、抵達現場」或事件降臨。",
    "root:tend": "源自拉丁文 tendere，象徵拉緊弓弦般「向外伸展、朝目標延伸或趨向」。",
    "root:pend": "源自拉丁文 pendere，古時把物品懸掛在秤鉤上稱重，引申為「懸掛、衡量與花費金錢」。",
    "root:dict": "源自拉丁文 dicere，象徵開口「說出話語、指明或正式宣告」。",
    "root:gn": "源自印歐語根，象徵大腦「認出記號、知曉並掌握資訊」。",
    "root:log": "源自希臘文 logos，象徵有條理的「言語對話、理性邏輯與專門學科」。",
    "root:sens": "源自拉丁文 sentire，象徵身體感官接收刺激後產生的「感覺、情緒與想法」。",
    "root:struct": "源自拉丁文 struere，象徵將磚瓦木材「堆疊搭建成穩固結構」。",
    "root:act": "源自拉丁文 agere，象徵「推動、驅使並實際採取行動」。",
    "root:clos": "源自拉丁文 claudere，象徵「把門關上鎖住」或把事物圈在裡面。",
    "root:grad": "源自拉丁文 gradi，象徵「沿著階梯一步一步往前走」，引申為步調與等級。",
    "root:form": "源自拉丁文 forma，象徵模具塑造出來的「外在形狀與輪廓」。",
    "root:ject": "源自拉丁文 jacere，象徵用力「把東西向前投擲或射出去」。",
    "root:press": "源自拉丁文 premere，象徵雙手往下「用力壓擠、印出痕跡」。",
    "root:scrib": "源自拉丁文 scribere，象徵拿尖筆在泥板或紙上「刻畫寫字」（同 script 劇本）。",
    "root:sequ": "源自拉丁文 sequi，象徵「緊跟在後面追隨」的順序與結果。",
    "root:plen": "源自拉丁文 plenus，象徵把容器「倒滿、補充到滿溢出來」。",
    "root:quire": "源自拉丁文 quaerere，象徵四處探問「尋求答案、取得或要求」。",
    "root:man": "源自拉丁文 manus（手），象徵「用雙手親自操作、製造與管理」。",
    "root:prec": "源自拉丁文 pretium，象徵為物品評估「價值高低、定價與讚賞」。",
    "root:port": "源自拉丁文 portare，象徵肩挑手提把貨物「搬運、攜帶」到他處。",
    "root:strict": "源自拉丁文 stringere，象徵用繩索「用力拉緊、束縛並限制範圍」。",
    "root:sume": "源自拉丁文 sumere，象徵伸手「拿取並消耗使用」資源。",
    "root:prehend": "源自拉丁文 prehendere，象徵張手「一口氣抓住並徹底掌握（理解）」。",
    "root:rupt": "源自拉丁文 rumpere，象徵地面或血管「突然破裂、斷裂中斷」。",
    "root:cur": "源自拉丁文 currere，象徵「快速奔跑或水流不斷向前流動」。",
    "root:serv": "源自拉丁文 servare，象徵張眼看守「保存、保護並持續觀察」。",
    "root:serv_serve": "源自拉丁文 servus（僕人），象徵「服侍、提供服務與履行職責」（dessert 源自法文撤下主餐後的最後服務）。",
    "root:val": "源自拉丁文 valere，象徵身體「強壯有力」，引申為具有同等價值。",
    "root:cord": "源自拉丁文 cor（心），象徵胸膛裡的「心臟與內心情感勇氣」。",
    "root:migr": "源自拉丁文 migrare，象徵候鳥或人群「離開原居地遷移往他處」。",
    "root:mov": "源自拉丁文 movere，象徵物體或心情「被推動而產生移動與波動」。",
    "root:vac": "源自拉丁文 vacuus，象徵空間裡「空無一物、空出位置或離開」。",
    "root:volv": "源自拉丁文 volvere，象徵車輪或書卷「滾動、旋轉與反覆演進」。",
    "root:count": "源自拉丁文 computare 經法文演變，象徵一筆一筆「盤點、計算數字」。",
    "root:jud": "源自拉丁文 jus（法律）與 judex（法官），象徵依據準則「公開審判、裁定正義」。",
    "root:socio": "源自拉丁文 socius（同伴），象徵人與人並肩同行結成的「社群與社會」。",
    "root:stinct": "源自拉丁文 stinguere，象徵「用尖針刺下標記」，使特徵清晰可辨。",
    "root:pat": "源自拉丁文 pati，象徵身心「承受外在壓力與感受情緒痛楚」。",
    "root:oper": "源自拉丁文 opus（工作），象徵雙手「投入勞動操作與運作」。",
    "root:prim": "源自拉丁文 primus（第一），象徵在序列與重要性上「排在最前面」。",
    "root:spir": "源自拉丁文 spirare，象徵「一呼一吸之間的氣息與生命靈感」。",
    "root:viv": "源自拉丁文 vivere，象徵脈搏跳動「充滿生機與活著的狀態」。",
    "root:creat": "源自拉丁文 creare，象徵從無到有「孕育並創造出新事物」。",
    "root:grat": "源自拉丁文 gratus（令人愉悅的），象徵心中充滿「感激、善意與討喜優雅」。",
    "root:real": "源自拉丁文 res（事物），象徵客觀存在、真實不虛假的本質。",
    "root:sign": "源自拉丁文 signum，象徵刻劃出讓人一眼辨識的「記號、旗幟與簽名」。",
    "root:semble": "源自拉丁文 similis（相似），象徵外貌「彼此相似」或「把相似者聚集在一起」。",
    "root:vinc": "源自拉丁文 vincere，象徵在戰場上「徹底壓倒、征服並取得勝利」。",
    "root:ess": "源自拉丁文 esse（是、存在），象徵事物最核心的「真實存在與精華本質」。",
    "root:tribut": "源自拉丁文 tribuere，古指部落分配貢賦，象徵「分派、給予與貢獻」。",
    "root:nat": "源自拉丁文 nasci（出生），象徵「從娘胎誕生、與生俱來」的天性與國族。",
    "root:terr_fear": "源自拉丁文 terrere，象徵令人「心生畏懼、嚇得發抖」的驚嚇感。",
    "root:cid_fall": "源自拉丁文 cadere，象徵物體「從高處掉落」或事件突然降臨發生。",
    "root:commun": "源自拉丁文 communis，象徵城鎮居民「共同分擔、彼此共有交流」。",
    "root:electr": "源自希臘文 elektron（琥珀），古人摩擦琥珀發現靜電，成為「電與電子」的源頭。",
    "root:mand": "源自拉丁文 mandare（交託到手中），象徵「下達命令、託付與要求」。",
    "root:flect": "源自拉丁文 flectere，象徵把直線或光線「彎折、偏轉並反射回來」。",
    "root:hibit": "源自拉丁文 habere，象徵「拿在手中展示或阻擋禁止」。",
    "root:histor": "源自希臘文 historia，原指「實地查訪詢問」，後指把調查過往的故事記載為歷史。",
    "root:joy": "源自拉丁文 gaudium 經法文演變，象徵心中湧現「歡欣喜悅」的情緒。",
    "root:ordin": "源自拉丁文 ordo，原指織布機上的經線排列，象徵「井然有序的順序與常規」。",
    "root:organ": "源自希臘文 organon（工具／器官），象徵各部位像工具般協調運作形成組織。",
    "root:pel": "源自拉丁文 pellere，象徵背後有一股力量「推擠、驅趕向前」。",
    "root:pot": "源自拉丁文 potis（有權力的），象徵本身「蘊含強大能力與潛力」。",
    "root:psych": "源自希臘文 psykhe（蝴蝶／靈魂氣息），象徵人類看不見的「心靈與精神世界」。",
    "root:solv": "源自拉丁文 solvere，象徵把打結的繩索「鬆開、溶解或徹底解決」。",
    "root:soph": "源自希臘文 sophos（聰明），象徵深思熟慮後的「人生智慧與哲理」。",
    "root:spond": "源自拉丁文 spondere，古羅馬訂婚或立約時鄭重發誓，象徵「承諾與回應」。",
    "root:sure": "源自拉丁文 securus（無憂的）經法文演變，象徵沒有風險、確定穩妥。",
    "root:var": "源自拉丁文 varius，原指斑駁多色，象徵「呈現多種變化與不單調」。",
    "root:cult": "源自拉丁文 colere，原指在土地上「耕種照料」，引申為培養知識與文化。",
    "root:public": "源自拉丁文 populus，象徵「屬於全體大眾、公開在眾人眼前」。",
    "root:voc": "源自拉丁文 vox（聲音），象徵張口「發出聲音、呼喚與主張」。",
    "root:crat": "源自希臘文 kratos（力量／統治），象徵掌握「政權與統治力量」。",
    "root:und": "源自拉丁文 unda（波浪），象徵水波「一波波湧流、多到溢出來」。",
    "root:temp": "源自拉丁文 tempus（時間），象徵流逝的「時間與節拍速度」。",
    "root:temp_temper": "源自拉丁文 temperare（依比例調和），象徵「冷熱適度、節制與情緒脾氣」。",
    "root:port_harbor": "源自拉丁文 portus（港口／門戶），象徵船隻順風靠岸的「港口與良機門戶」。",
}

ROBOTIC_PREFIXES = (
    "動作、製造與操作：",
    "狀態、性質、數量與社會：",
    "語言、溝通與紀錄：",
    "移動、方向與位置：",
    "感官、心智與生命：",
    "自然、時間與物質：",
)


def clean_origin_zh(origin: str | None) -> str:
    s = (origin or "").lower()
    if "french" in s and "latin" in s:
        return "拉丁文經法文演變"
    if "french" in s:
        return "法文"
    if "greek" in s and "latin" in s:
        return "拉丁與希臘文"
    if "greek" in s:
        return "希臘文"
    if "old english" in s or "middle english" in s:
        return "古英語"
    if "italian" in s:
        return "義大利／拉丁文"
    return "拉丁文"


def is_dry_tip(tip: str) -> bool:
    t = (tip or "").strip()
    if not t:
        return True
    if any(t.startswith(p) for p in ROBOTIC_PREFIXES):
        return True
    if len(re.findall(r"[a-zA-Z]{3,}", t)) >= 3 and not any(
        w in t for w in ("意象", "象徵", "源自", "希臘", "拉丁", "法文", "古英語")
    ):
        return True
    if t.startswith(("如 ", "表", "常見", "形容詞", "名詞", "動詞", "學測")):
        return True
    return False


def main() -> None:
    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    curated_count = 0
    cleaned_count = 0
    for mid, mkey, mtype, cf, mz, orig, tip in cur.execute(
        "SELECT id, morpheme_key, type, canonical_form, meaning_zh, origin, memory_tip FROM morphemes"
    ).fetchall():
        if mkey in CURATED_TIPS:
            cur.execute(
                "UPDATE morphemes SET memory_tip = ? WHERE id = ?",
                (CURATED_TIPS[mkey], mid),
            )
            curated_count += 1
        elif is_dry_tip(tip):
            orig_zh = clean_origin_zh(orig)
            core = mz.split("（")[0].split("(")[0].strip().rstrip("。")
            new_tip = f"源自{orig_zh}，以「{cf}」承載「{core}」的核心意象與構詞概念。"
            cur.execute(
                "UPDATE morphemes SET memory_tip = ? WHERE id = ?",
                (new_tip, mid),
            )
            cleaned_count += 1

    conn.commit()

    # Verify zero robotic category headers or bare "如 word1..." left
    left_dry = 0
    for (tip,) in cur.execute("SELECT memory_tip FROM morphemes").fetchall():
        if any(tip.startswith(p) for p in ROBOTIC_PREFIXES) or tip.startswith("如 "):
            left_dry += 1

    print(f"Upgraded curated={curated_count}, cleaned_remaining={cleaned_count}, left_dry={left_dry}")
    assert left_dry == 0


if __name__ == "__main__":
    main()
