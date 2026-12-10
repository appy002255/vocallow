# 學測英文單字雙平台 App：系統架構、資料管線與 SRS 設計規格書

> **文件定位**：本文件為「學測英文單字行動裝置軟體（iOS + Android）」的系統架構、資料工程與間隔重複演算法規格書，並與開源技術調研（[01-oss-research.md](file:///c:/Users/appy002255/Desktop/學一下英文/docs/01-oss-research.md)）及棉花糖設計系統規格（[02-ux-and-design.md](file:///c:/Users/appy002255/Desktop/學一下英文/docs/02-ux-and-design.md)）完全技術對齊：
> - **核心技術堆疊（主推）**：**Flutter 3.x (Impeller)** + `drift` (SQLite) + `fsrs` (`dart-fsrs` v2.0.1) + `flutter_card_swiper` + `flutter_animate` + `flutter_riverpod` + `go_router` + `flutter_tts`（全 MIT/BSD 授權；文末附 React Native / Expo 備案對照表）。
> - **真實單字庫來源**：**財團法人大學入學考試中心《高中英文參考詞彙表 — 111 學年度起適用》（108 年版，民國 109 年 7 月）PDF**（約 6,000 詞條涵蓋 Level 1–6，另含 9 大附錄），同時支援使用者未來匯入自訂 CSV / XLSX / JSON 擴充或更新字庫。

---

## 1. 自訂單字庫匯入規格與 CEEC PDF ETL 資料管線

### 1.1 大考中心《111 學年度詞彙表》PDF 特性與解析規範（CEEC Parser Spec）

使用者提供的原始來源 PDF 具備非常明確的台灣大考中心排版與標記特性，ETL 解析器（`tools/vocab_etl/`）必須優先處理以下三大核心事實：

1. **原始資料僅含三欄骨架**：PDF 僅包含 **「單字詞頭」、「詞性」、「級別（1–6）」**（約 6,000 詞條，每級約 1,000 詞條）與 **附錄**（數字、星期、月份、季節、國家地區、洲名、海洋、宗教、詞類縮寫），**完全不包含**繁中釋義、KK/IPA 音標、例句、字首/字根拆解或音檔。因此 **離線批次補完（Offline Enrichment Pipeline）** 是讓產品上線的必要核心管線。
2. **三欄版面與跨欄斷行修復**：
   - 使用 Python `pdfplumber` / `PyMuPDF (fitz)` **依頁面 X 座標區間切分為左、中、右三欄逐欄讀取**，杜絕直接抽純文字造成的跨欄錯行。
   - **斷行癒合規則**：偵測如 `sportsman/sportswoma\nn` 之類的 PDF 折行——當下一行「無獨立詞性標記且不含級數，或與上一行行尾接合後可匹配標準英文辭典（`CMUdict` / `ECDICT`）」時，自動縫合並記錄於 `etl_audit.log` 供人工覆核。
   - **字元正規化**：執行 Unicode NFC 正規化；彎引號（`o’clock`）在顯示保留優雅排版，檢索鍵自動相容直引號 `o'clock`；法/外來語重音字（`café/cafe`、`fiancé/fiance`）同時建立去重音索引（`remove_diacritics`），確保學生輸入 `cafe` 即可秒搜。
3. **五大大考中心特殊詞頭標記解析規則**：
   為兼顧「忠實還原大考中心 6,000 詞條級數進度」與「單字卡發音/搜尋/字根拆解精準度」，系統採用 **「保留原始詞頭 `raw_headword` + 結構化拆解主詞與變體」** 模型（並提供 CLI 參數 `--expand-derivatives` 讓專案方自由決定是否將括號衍生字額外展開為獨立字卡，預設採**合併於主卡 + 展開搜尋索引**，維持每級 ~1,000 字的學測進度對齊）：

| 標記類型 | 大考中心 PDF 原文範例 | `raw_headword`（原貌顯示） | `word`（主詞/發音/字根分析） | 結構化欄位拆解結果 |
| :--- | :--- | :--- | :--- | :--- |
| **括號衍生字** | `agree(ment) v./(n.)` | `agree(ment)` | `agree` | `derived_forms`: `[{"word":"agreement","pos":"n."}]` |
| **括號拼法變化衍生字** | `argue(argument) v./(n.)` | `argue(argument)` | `argue` | `derived_forms`: `[{"word":"argument","pos":"n."}]` |
| **括號同詞性衍生字** | `capital(ism) n.` | `capital(ism)` | `capital` | `derived_forms`: `[{"word":"capitalism","pos":"n."}]` |
| **斜線並列變體（含括號）** | `advertise(ment)/ad v./(n.)` | `advertise(ment)/ad` | `advertise` | `variants`: `["ad"]`<br/>`derived_forms`: `[{"word":"advertisement","pos":"n."}]` |
| **斜線並列多變體** | `chairperson/chair/chairman/chairwoman n.`<br/>`O.K./OK/okay adj./adv./n./v.` | 原文保留 | `chairperson`<br/>`okay` | `variants`: `["chair","chairman","chairwoman"]`<br/>`variants`: `["O.K.","OK"]` |
| **複數括號** | `chopstick(s) n.`、`saving(s) n.` | `chopstick(s)` | `chopstick` | `variants`: `["chopsticks"]`（`notes` 標註常用複數） |
| **代名詞格位變化** | `he (him, his, himself) pron.` | `he (him, his, himself)` | `he` | `inflections`: `["him","his","himself"]`（偵測括號前有空格且內含逗號，與衍生字明確區分） |
| **附錄專區** | 附錄：數字/星期/月份/季節/國家地區/洲名/海洋/宗教/詞類 | 原文保留 | 原文主詞 | `gsat_level = 0`，`appendix_category = 'countries_regions'` 等，獨立於「附錄專區」呈現，不汙染 1–6 級進度環 |

---

### 1.2 穩定自然鍵設計（Stable Natural Key: `word_key`）

為了讓單字庫修正、版本升級或使用者自行匯入擴充字表時，**已累積的「已學過」、「重點（Starred）」與 FSRS 學習進度 100% 保留**，學習紀錄絕不依賴自增 `words.id`，而是統一綁定穩定自然鍵 `word_key`：

- **生成規則**：`{ascii_lower_primary_word}::{normalized_pos_group}`
  - 範例：`predict::v`、`advertise::v_n`、`chairperson::n`、`he::pron`、`in_addition::phr`、`cafe::n`。
  - 附錄詞條加上前綴命名空間：`appendix:{category}::{normalized_word}`（如 `appendix:months::january`），避免與正表同名單字衝突（例如 `may` 作為助動詞 vs `May` 作為五月）。
- **好處**：無論 PDF 重跑、CSV 排序調整、補入新例句或修改中文解釋，`word_key` 恆定不變，使用者資料零遺失。

---

### 1.3 標準輸入 Schema 規格（Canonical Input Schema）

除了大考中心 PDF，本系統亦定義標準 CSV / JSON 輸入介面，供 Build-Time 審校定版與 App 內 Runtime 自訂匯入使用。

| 欄位名稱 | 型別 | 必填 | 說明與正規化規則 | 範例值 |
| :--- | :--- | :---: | :--- | :--- |
| `word` | `string` | **必填** | 主要英文單字（發音、字根高亮分析對象） | `advertise` |
| `raw_headword` | `string` | 選填（預設同 `word`） | 大考中心完整原始詞頭（供字卡與清單對照） | `advertise(ment)/ad` |
| `pos` | `string` | **必填** | 標準化詞性（`n.`, `v.`, `vt.`, `vi.`, `adj.`, `adv.`, `prep.`, `conj.`, `pron.`, `int.`, `phr.`，多詞性以 `/` 分隔，括號詞性如 `v./(n.)` 保留） | `v./(n.)` |
| `zh_meaning` | `string` | **必填** | 台灣繁體中文釋義（多詞性可標註 `[v.] …；[n.] …`） | `[v.] 登廣告；宣傳；[n.] 廣告` |
| `gsat_level` | `integer` | **必填** | 學測級數 `1`–`6`；`0` 代表附錄或補充字庫（自動正規化 `L4`/`Level 4`/`四級` → `4`） | `3` |
| `appendix_category` | `string` | 選填 | 附錄分類（`numbers`, `weekdays`, `months`, `seasons`, `countries_regions`, `continents`, `oceans`, `religions`, `pos_terms`；正表為空） | `null` |
| `ipa` | `string` | 選填（可自動補齊） | 美式 IPA 音標（含斜線） | `/ˈædvərtaɪz/` |
| `kk_phonetic` | `string` | 選填（可自動補齊） | 台灣高中常用 KK 音標（可由 ETL 經 CMUdict 自動轉換產生，支援設定頁 `[ KK / IPA ]` 切換） | `[ˈædvɚˌtaɪz]` |
| `tts_text` | `string` | 選填 | 可選發音覆寫文字（例如 `chopstick(s)` 預設唸 `chopsticks`；留空則由系統唸 `word`） | `chopsticks` |
| `variants` | `string[]` | 選填 | 斜線變體或複數型（CSV 以 `\|` 分隔） | `ad` |
| `derived_forms` | `object[]` | 選填 | 括號衍生字與詞性（CSV 可簡寫 `word:pos\|...`） | `[{"word":"advertisement","pos":"n."}]` |
| `inflections` | `string[]` | 選填 | 代名詞或不規則變化（CSV 以 `\|` 分隔） | `him\|his\|himself` |
| `example_en` | `string` | 選填（可自動補齊） | 貼近台灣學測閱讀/克漏字難度之英文例句 | `The company plans to advertise its new eco-friendly bottle online.` |
| `example_zh` | `string` | 選填（可自動補齊） | 例句台灣繁體中文翻譯 | `這家公司計畫在網路上宣傳它的新型環保水壺。` |
| `prefixes` | `string[]` | 選填（可自動補齊） | 字首清單（CSV 以 `\|` 分隔） | `ad-` |
| `roots` | `string[]` | 選填（可自動補齊） | 字根清單（CSV 以 `\|` 分隔） | `vert` |
| `suffixes` | `string[]` | 選填（可自動補齊） | 字尾清單（CSV 以 `\|` 分隔） | `-ise` |
| `root_breakdown` | `string` | 選填（可自動補齊） | 字卡背面顯示的白話構詞記憶公式 | `ad-(朝向) + vert(轉) + -ise(動詞) → 把大家目光轉向這邊 = 宣傳/登廣告` |
| `synonyms` | `string[]` | 選填 | 同義詞清單（CSV 以 `\|` 分隔） | `promote\|publicize` |
| `notes` | `string` | 選填 | 學測常考片語、易混淆字或詞性用法提醒 | `衍生字 advertisement (n.) 常見縮寫為 ad` |
| `frequency_rank` | `integer` | 選填 | 學測歷屆高頻權重（數字越小越常考） | `380` |

#### 欄位別名自動映射表（Column Alias Mapper）
Runtime 匯入使用者自備 CSV/JSON 時，自動識別常見中英文欄位名稱，並於匯入精靈提供前 5 筆預覽供手動微調：
- `word` ← `單字`, `英文`, `詞彙`, `term`, `vocab`, `english`, `headword`
- `pos` ← `詞性`, `part_of_speech`, `type`
- `zh_meaning` ← `中文`, `解釋`, `中文解釋`, `釋義`, `意思`, `meaning`, `translation`, `definition`
- `gsat_level` ← `級數`, `級別`, `等級`, `學測級數`, `level`, `grade`
- `ipa` ← `音標`, `IPA`, `phonetic`, `pronunciation`
- `kk_phonetic` ← `KK音標`, `KK`, `kk`
- `example_en` / `example_zh` ← `例句` / `例句翻譯`, `sentence` / `sentence_zh`
- `prefixes` / `roots` / `suffixes` ← `字首` / `字根` / `字尾`

---

### 1.4 CSV 與 JSON 具體輸入範本（含 CEEC 特殊詞頭範例）

#### A. CSV 範本（UTF-8 with BOM 相容 Excel，多值欄位以 `|` 分隔）

```csv
word,raw_headword,pos,zh_meaning,gsat_level,appendix_category,ipa,kk_phonetic,tts_text,variants,derived_forms,inflections,example_en,example_zh,prefixes,roots,suffixes,root_breakdown,synonyms,notes,frequency_rank
predict,predict,v.,預測；預言,3,,/prɪˈdɪkt/,[prɪˈdɪkt],,,,,"Experts predict a sharp rise in energy demand this summer.","專家預測今年夏天能源需求將大幅上升。",pre-,dict,,"pre-(預先) + dict(說) → 預先說出來",forecast|foresee,"延伸：prediction (n.), predictable (adj.)",320
advertise,advertise(ment)/ad,v./(n.),[v.] 登廣告；宣傳；[n.] 廣告,3,,/ˈædvərtaɪz/,[ˈædvɚˌtaɪz],,ad,advertisement:n.,,"The brand will advertise its new product on social media.","該品牌將在社群媒體上宣傳新產品。",ad-,vert,-ise,"ad-(朝向) + vert(轉) + -ise → 把目光轉向商品",promote|publicize,"口語常縮寫為 ad",380
agree,agree(ment),v./(n.),[v.] 同意；[n.] 協議；同意,1,,/əˈɡriː/,[əˈɡri],,,agreement:n.,,"Both sides finally reached an agreement after long talks.","雙方經過長談後終於達成協議。",a-,gree,,"a-(朝向) + gree(愉悅) → 彼此心意相合 = 同意",consent|approve,"片語：agree with (人/意見)、reach an agreement",95
chopstick,chopstick(s),n.,筷子,2,,/ˈtʃɑːpstɪk/,[ˈtʃɑpstɪk],chopsticks,chopsticks,,,"Most people in Taiwan use chopsticks every day.","大多數台灣人每天都使用筷子。",,,,,"常用複數 chopsticks",410
he,he (him, his, himself),pron.,他,1,,/hiː/,[hi],,,,him|his|himself,"He taught himself how to play the guitar.","他自學如何彈吉他。",,,,,"主格 he / 受格 him / 所有格 his / 反身代名詞 himself",18
invisible,invisible,adj.,看不見的；隱形的,4,,/ɪnˈvɪzəbl/,[ɪnˈvɪzəbḷ],,,,,"Bacteria are invisible to the naked eye.","細菌是肉眼看不見的。",in-,vis,-ible,"in-(否定) + vis(看) + -ible(可…的) → 無法看見的",unseen|hidden,"常考片語：invisible to the naked eye",610
```

#### B. JSON 範本（含構詞主字典與大考中心版本中繼資料）

```json
{
  "schema_version": 1,
  "deck_meta": {
    "pack_id": "ceec-gsat-111-core",
    "title": "大考中心 111 學年度高中英文參考詞彙表（含附錄）",
    "source_attribution": "詞彙表來源：財團法人大學入學考試中心基金會《高中英文參考詞彙表（111學年度起適用）》（非營利使用）",
    "version": "1.0.0",
    "updated_at": "2026-12-08T00:00:00Z"
  },
  "morpheme_glossary": [
    {
      "morpheme_key": "prefix:pre",
      "type": "prefix",
      "canonical_form": "pre-",
      "variants": ["pre-"],
      "meaning_zh": "在…之前；預先",
      "meaning_en": "before",
      "origin": "Latin",
      "memory_tip": "聯想 preview（預覽）、prepare（準備），都帶有『提前』的概念。"
    },
    {
      "morpheme_key": "root:dict",
      "type": "root",
      "canonical_form": "dict",
      "variants": ["dic", "dict"],
      "meaning_zh": "說；宣告",
      "meaning_en": "say, speak",
      "origin": "Latin",
      "memory_tip": "dictionary（字典）就是記錄語言怎麼『說』的書。"
    },
    {
      "morpheme_key": "root:vert",
      "type": "root",
      "canonical_form": "vert",
      "variants": ["vert", "vers"],
      "meaning_zh": "轉；改變方向",
      "meaning_en": "turn",
      "origin": "Latin",
      "memory_tip": "convert（轉換）、reverse（反轉）、advertise（把目光轉過來）。"
    }
  ],
  "words": [
    {
      "word": "advertise",
      "raw_headword": "advertise(ment)/ad",
      "pos": "v./(n.)",
      "zh_meaning": "[v.] 登廣告；宣傳；[n.] 廣告",
      "gsat_level": 3,
      "appendix_category": null,
      "ipa": "/ˈædvərtaɪz/",
      "kk_phonetic": "[ˈædvɚˌtaɪz]",
      "tts_text": null,
      "variants": ["ad"],
      "derived_forms": [{ "word": "advertisement", "pos": "n." }],
      "inflections": [],
      "example_en": "The brand will advertise its new product on social media.",
      "example_zh": "該品牌將在社群媒體上宣傳新產品。",
      "prefixes": ["ad-"],
      "roots": ["vert"],
      "suffixes": ["-ise"],
      "root_breakdown": "ad-(朝向) + vert(轉) + -ise → 把目光轉向商品",
      "synonyms": ["promote", "publicize"],
      "notes": "口語常縮寫為 ad",
      "frequency_rank": 380
    }
  ]
}
```

---

### 1.5 Build-Time 與 Runtime 雙軌 ETL 資料管線

```mermaid
flowchart TD
    A["CEEC 111 學年度詞彙表 PDF<br/>(6,000 詞條 + 9 大附錄)"] --> B["Stage 1: 三欄 PDF 解析與斷行癒合<br/>pdfplumber / PyMuPDF 依 X 座標分欄<br/>修復跨欄斷字 · 解析括號/斜線/代名詞標記"]
    A2["或：使用者自備 CSV / XLSX / JSON"] --> C
    B --> C["Stage 2: Validate & Normalize<br/>產生穩定 word_key · 去重與級數驗證<br/>輸出異常報告 etl_audit.csv"]
    C --> D["Stage 3A: 開源詞典對齊 (零幻覺基礎)<br/>ipa-dict (MIT) / CMUdict 補齊美式 IPA 與 KK 音標<br/>ECDICT (MIT) + OpenCC (s2twp, Apache-2.0) 繁中初稿<br/>MorphoLex-en / morphemes.json 對應字源候選<br/>(可選 Tatoeba CC BY 2.0 FR 文本例句)"]
    D --> E["Stage 3B: 離線批次 LLM 結構化補完<br/>(針對 6,000 詞條 Build-Time 跑一次)<br/>生成台灣繁中釋義 · 學測風格例句/翻譯<br/>受控字根字典選取 + root_breakdown"]
    E --> F["Stage 4: 確定性驗證與 Span 對齊<br/>檢查繁體無簡體殘留 · 100% 覆蓋率<br/>計算字首/字根/字尾在 word 的 span_start..end"]
    F --> G["Stage 5: SQLite Compiler<br/>寫入 words / morphemes / word_morphemes<br/>建置 FTS5 索引 · 更新 word_count · SHA-256"]
    G --> H[("assets/db/gsat_vocab_seed.sqlite<br/>隨 App 打包，離線 < 300ms 秒開")]
    H --> I["App 啟動或字庫版本更新<br/>ATTACH seed DB → Upsert 內容表<br/>100% 保留 user_word_progress"]
    J["App 執行期匯入 (Runtime CSV/JSON)"] --> K["設定頁匯入精靈：欄位對應預覽"]
    K --> I
```

#### 字首 / 字根自動標註與防誤判策略（Hybrid Morpheme Tagging）
1. **策展級核心構詞字典（Curated Morpheme Dictionary）**：結合 `docs/01-oss-research.md` 調研之 `MorphoLex-en`、`OpenEtymology`、`morphemes.json`，預先整理台灣學測最實用的 **~80 個字首、~150 個核心字根、~60 個字尾**（含同素異形體 allomorphs 如 `in-/im-/il-/ir-`、`com-/con-/col-/cor-`、`sub-/suc-/suf-/sup-`、`dic/dict`、`spec/spect/spic`、`vert/vers`）。
2. **受控結構化補完（Constrained Batch LLM + Deterministic Validator）**：
   - 針對大考中心 6,000 詞條（於開發機 Build-Time 分批執行，總耗時約 15–30 分鐘、API 成本極低），強制要求 LLM 輸出嚴格 JSON Schema：
     - 台灣高中繁體中文釋義（過濾中國大陸用語如「信息/土豆/軟件」，改為「資訊/馬鈴薯/軟體」；若 `pos` 含 `v./(n.)` 則按詞性分段對應釋義）。
     - 僅能從「核心構詞字典」挑選真實字源（避免把 `pretty` 硬拆成 `pre- + tty`、`understand` 硬拆成字面「站在下面」；無明顯構詞價值的 Level 1 基礎字如 `dog`, `cat`, `he` 明確回傳空陣列）。
   - **確定性程式驗證器**：自動驗證 `matched_surface` 在 `word` 中的精確起迄字元 `[span_start, span_end)`，未通過或低信心項目匯出至 `review_needed.csv` 人工覆核，再定版成 `ceec_111_enriched_v1.json` 編譯入 SQLite。**App 執行期零 LLM 費用、100% 離線、零延遲。**

#### 無損升級與備份策略（Zero-Data-Loss Sync）
- App 本機主庫 `app_main.sqlite` 在單一檔案內以邏輯劃分為 **內容表**（`words`, `morphemes`, `word_morphemes`, `words_fts`）與 **使用者表**（`user_word_progress`, `study_sessions`, `review_logs`）。
- 啟動時比對 `app_meta.vocab_pack_hash` 與內建 `assets/db/gsat_vocab_seed.sqlite` 的雜湊值；若有新版：
  1. 在單一 Transaction 內執行 `ATTACH DATABASE '<seed_path>' AS seed`。
  2. 對 `words` 執行 `INSERT INTO words (...) SELECT ... FROM seed.words ON CONFLICT(word_key) DO UPDATE SET ...`（保留 `source = 'user_custom'` 自建字；對 seed 移除的舊字只設 `is_active = 0` 軟隱藏）；同樣以 `ON CONFLICT(morpheme_key)` Upsert `morphemes`。
  3. **安全映射同步 `word_morphemes`（絕不直接複製 `seed` 自增 ID）**：因主庫加入自建字或歷史升級後，`main.words.id`／`main.morphemes.id` 可能與 `seed` 不同，必須先清除 `bundled` 單字的舊關聯，再透過穩定鍵 `word_key` 與 `morpheme_key` JOIN 映射為主庫 ID：
     ```sql
     DELETE FROM word_morphemes
     WHERE word_id IN (SELECT id FROM words WHERE source = 'bundled');

     INSERT OR REPLACE INTO word_morphemes
       (word_id, morpheme_id, order_index, matched_surface, span_start, span_end)
     SELECT mw.id, mm.id, swm.order_index, swm.matched_surface, swm.span_start, swm.span_end
     FROM seed.word_morphemes swm
     JOIN seed.words sw ON sw.id = swm.word_id
     JOIN main.words mw ON mw.word_key = sw.word_key
     JOIN seed.morphemes sm ON sm.id = swm.morpheme_id
     JOIN main.morphemes mm ON mm.morpheme_key = sm.morpheme_key;
     ```
  4. **重建 FTS5 全文檢索索引**：每次 `ATTACH` 同步或 Runtime 批次匯入結束前，必須執行 `INSERT INTO words_fts(words_fts) VALUES('rebuild');`（單筆新增/編輯亦由 DDL Trigger 維護），確保全文搜尋永不失步。
  5. **完全不觸碰 `user_word_progress` 與 `review_logs`**，因兩者透過穩定 `word_key` 關聯，使用者的「已學過」、「重點」與 FSRS 排程毫髮無傷。
- **跨裝置備份還原**：設定頁可匯出輕量 `gsat_progress_backup_YYYYMMDD.json`（僅含 `user_word_progress`、自建字與偏好設定，約 200–500 KB），透過 iOS Share Sheet / Android SAF 存至雲端並隨時還原。

---

### 1.6 著作權與開源授權合規架構（Legal & Licensing Compliance）

大考中心《高中英文參考詞彙表》第 1 頁明確聲明：**著作權屬財團法人大學入學考試中心基金會所有，「僅供非營利目的使用，轉載請註明出處；若作為營利目的使用，應事前書面同意授權」**。架構層必須預先設計合規防線：

| 資料 / 元件來源 | 授權性質 | 系統架構合規實作方式 |
| :--- | :--- | :--- |
| **大考中心 111 詞彙表 PDF** | 非營利使用（須註明出處）；營利須事前書面授權 | 1. **非營利個人/開源版**：於 `app_meta` 內建出處聲明並顯示於 App「關於與授權」頁。<br/>2. **未來商業化/收費版（雙軌方案）**：(A) 向大考中心申請正式書面授權；或 (B) 採用 **BYOD（Bring Your Own Data）** 架構——App 僅內建純開源示範字包，由使用者自行於 App 內匯入官方公開詞彙表轉換檔。 |
| **App 框架與核心套件**（Flutter, Drift, `dart-fsrs`, Riverpod, `flutter_card_swiper` 等） | MIT / BSD-3-Clause | 商業與非商業皆完全友善，於設定頁掛載標準 `showLicensePage()` 開源授權清單即可。 |
| **音標 / 字源 / 辭典輔助資料** | `ipa-dict` (MIT)、`CMUdict` (寬鬆授權)、`ECDICT` (MIT)、`OpenCC` (Apache-2.0)、`MorphoLex-en`（須依其 `LICENSE.md` 核實授權並引用原論文 *Sánchez-Gutiérrez et al., 2018*）、`Tatoeba` (CC BY 2.0 FR 文本) | 於關於頁標明原作者與授權；`Kaikki.org / Wiktionary`（CC BY-SA）若用於衍生構詞資料表，該衍生資料表須維持 CC BY-SA 標示（不傳染 App 程式碼），或改以 MIT/BSD 詞典搭配獨立原創之台灣繁中釋義與學測例句最為乾淨。 |

---

## 2. 關聯式資料庫結構設計（Offline-First SQLite Schema）

### 2.1 實體關聯圖（Mermaid ER Diagram）

```mermaid
erDiagram
    app_meta {
        TEXT key PK
        TEXT value
        INTEGER updated_at
    }

    words {
        INTEGER id PK
        TEXT word_key UK "穩定自然鍵 e.g. advertise::v_n"
        TEXT raw_headword "大考原貌 e.g. advertise(ment)/ad"
        TEXT word "主詞 e.g. advertise"
        TEXT word_lower "去重音小寫索引"
        TEXT pos "e.g. v./(n.)"
        TEXT zh_meaning
        TEXT ipa
        TEXT kk_phonetic "台灣高中 KK 音標（支援 KK/IPA 切換）"
        TEXT tts_text "可選 TTS 朗讀覆寫 e.g. chopsticks"
        INTEGER gsat_level "1-6; 0=附錄/補充"
        TEXT appendix_category "NULL 或附錄分類"
        TEXT variants_json "斜線變體/複數 JSON"
        TEXT derived_forms_json "括號衍生字 JSON"
        TEXT inflections_json "代名詞/不規則變化 JSON"
        TEXT example_en
        TEXT example_zh
        TEXT root_breakdown
        TEXT synonyms_json
        TEXT notes
        TEXT audio_url
        INTEGER frequency_rank
        TEXT source "bundled | user_import | user_custom"
        INTEGER is_active "1=啟用, 0=軟隱藏"
        INTEGER created_at
        INTEGER updated_at
    }

    morphemes {
        INTEGER id PK
        TEXT morpheme_key UK "e.g. prefix:ad, root:vert"
        TEXT type "prefix | root | suffix"
        TEXT canonical_form "e.g. ad-, vert, -ise"
        TEXT variants_json
        TEXT meaning_zh
        TEXT meaning_en
        TEXT origin "Latin | Greek | Old English"
        TEXT memory_tip
        INTEGER word_count "快取字族總字數"
    }

    word_morphemes {
        INTEGER word_id PK, FK
        INTEGER morpheme_id PK, FK
        INTEGER order_index PK "拆解順序 0,1,2..."
        TEXT matched_surface "單字中實際拼法 e.g. im"
        INTEGER span_start "高亮起始索引"
        INTEGER span_end "高亮結束索引(不含)"
    }

    user_word_progress {
        TEXT word_key PK "對應 words.word_key (解耦 id)"
        TEXT status "new | learning | learned"
        INTEGER is_starred "0 | 1 (重點)"
        INTEGER known_count
        INTEGER unknown_count
        INTEGER consecutive_known
        INTEGER fsrs_state "0=App未首刷哨兵, 1=Learning, 2=Review, 3=Relearning"
        INTEGER fsrs_step "dart-fsrs v2 learning step (nullable)"
        REAL stability "FSRS S (天, nullable; 未首刷為 NULL)"
        REAL difficulty "FSRS D (1.0-10.0, nullable; 未首刷為 NULL)"
        INTEGER elapsed_days
        INTEGER scheduled_days
        INTEGER reps
        INTEGER lapses
        INTEGER due_at "Unix ms"
        INTEGER last_reviewed_at "Unix ms"
        INTEGER learned_at "Unix ms"
        INTEGER starred_at "Unix ms"
        INTEGER updated_at "Unix ms"
    }

    study_sessions {
        TEXT id PK "UUID v4"
        TEXT deck_type "daily_mix | gsat_level | morpheme | starred | learned_review | appendix"
        TEXT deck_filter_json
        INTEGER started_at
        INTEGER ended_at
        INTEGER total_cards
        INTEGER known_swipes
        INTEGER unknown_swipes
        INTEGER requeued_mastered
        INTEGER duration_ms
    }

    review_logs {
        INTEGER id PK
        TEXT session_id FK
        TEXT word_key "對應 words.word_key"
        TEXT action "swipe_right_known | swipe_left_unknown | mark_learned_manual"
        INTEGER fsrs_rating "1=Again, 2=Hard, 3=Good, 4=Easy"
        INTEGER is_requeue_attempt "0 | 1"
        INTEGER response_time_ms
        TEXT prev_progress_snapshot_json "供精準 Undo 還原"
        INTEGER reviewed_at
    }

    words ||--o{ word_morphemes : "contains"
    morphemes ||--o{ word_morphemes : "appears_in"
    words ||--o| user_word_progress : "tracked_by (word_key)"
    study_sessions ||--o{ review_logs : "records"
    user_word_progress ||--o{ review_logs : "history (word_key)"
```

---

### 2.2 完整 SQLite DDL 與效能索引

以下 DDL 可直接透過 `drift`（SQLite 3.45+ via `sqlite3_flutter_libs`）建表與遷移，所有欄位與 `dart-fsrs` v2.0.1（以及 Plan B `ts-fsrs`）無損對應：

```sql
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;

-- 1. 系統中繼資料、字庫雜湊版本與授權歸屬
CREATE TABLE IF NOT EXISTS app_meta (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

-- 2. 單字主檔（Content Table，完整支援 CEEC 複合詞頭與附錄分區）
CREATE TABLE IF NOT EXISTS words (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  word_key TEXT NOT NULL UNIQUE,
  raw_headword TEXT NOT NULL,
  word TEXT NOT NULL,
  word_lower TEXT NOT NULL,
  pos TEXT NOT NULL,
  zh_meaning TEXT NOT NULL,
  ipa TEXT,
  kk_phonetic TEXT,
  tts_text TEXT,
  gsat_level INTEGER NOT NULL DEFAULT 0 CHECK (gsat_level BETWEEN 0 AND 6),
  appendix_category TEXT CHECK (
    appendix_category IS NULL OR appendix_category IN (
      'numbers', 'weekdays', 'months', 'seasons',
      'countries_regions', 'continents', 'oceans', 'religions', 'pos_terms'
    )
  ),
  variants_json TEXT NOT NULL DEFAULT '[]',
  derived_forms_json TEXT NOT NULL DEFAULT '[]',
  inflections_json TEXT NOT NULL DEFAULT '[]',
  example_en TEXT,
  example_zh TEXT,
  root_breakdown TEXT,
  synonyms_json TEXT NOT NULL DEFAULT '[]',
  notes TEXT,
  audio_url TEXT,
  frequency_rank INTEGER NOT NULL DEFAULT 99999,
  source TEXT NOT NULL DEFAULT 'bundled' CHECK (source IN ('bundled', 'user_import', 'user_custom')),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

-- 3. 構詞主檔：字首 / 字根 / 字尾（Content Table）
CREATE TABLE IF NOT EXISTS morphemes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  morpheme_key TEXT NOT NULL UNIQUE,
  type TEXT NOT NULL CHECK (type IN ('prefix', 'root', 'suffix')),
  canonical_form TEXT NOT NULL,
  variants_json TEXT NOT NULL DEFAULT '[]',
  meaning_zh TEXT NOT NULL,
  meaning_en TEXT,
  origin TEXT,
  memory_tip TEXT,
  word_count INTEGER NOT NULL DEFAULT 0
);

-- 4. 單字與構詞多對多關聯 + 字卡積木高亮區間（Content Table）
CREATE TABLE IF NOT EXISTS word_morphemes (
  word_id INTEGER NOT NULL,
  morpheme_id INTEGER NOT NULL,
  order_index INTEGER NOT NULL,
  matched_surface TEXT NOT NULL,
  span_start INTEGER,
  span_end INTEGER,
  PRIMARY KEY (word_id, morpheme_id, order_index),
  FOREIGN KEY (word_id) REFERENCES words(id) ON DELETE CASCADE,
  FOREIGN KEY (morpheme_id) REFERENCES morphemes(id) ON DELETE CASCADE
);

-- 5. 使用者學習進度：已學過 / 學習中 / 重點 / FSRS 狀態（User Table）
-- 以穩定 word_key 為主鍵且不綁 words(id) 外鍵，確保更新字庫永不觸發級聯刪除
CREATE TABLE IF NOT EXISTS user_word_progress (
  word_key TEXT PRIMARY KEY,
  status TEXT NOT NULL DEFAULT 'new' CHECK (status IN ('new', 'learning', 'learned')),
  is_starred INTEGER NOT NULL DEFAULT 0 CHECK (is_starred IN (0, 1)),
  known_count INTEGER NOT NULL DEFAULT 0,
  unknown_count INTEGER NOT NULL DEFAULT 0,
  consecutive_known INTEGER NOT NULL DEFAULT 0,
  -- dart-fsrs v2.0.1 的 State 僅定義 1(learning)/2(review)/3(relearning)；
  -- 0 為 App 尚未首刷之哨兵值（反序列化時遇 0 直接建立新 Card，切勿呼叫 State.fromValue(0)）。
  -- 新 Card 之 stability / difficulty 為 null，故兩欄允許 NULL。
  fsrs_state INTEGER NOT NULL DEFAULT 0 CHECK (fsrs_state BETWEEN 0 AND 3),
  fsrs_step INTEGER,
  stability REAL,
  difficulty REAL,
  elapsed_days INTEGER NOT NULL DEFAULT 0,
  scheduled_days INTEGER NOT NULL DEFAULT 0,
  reps INTEGER NOT NULL DEFAULT 0,
  lapses INTEGER NOT NULL DEFAULT 0,
  due_at INTEGER,
  last_reviewed_at INTEGER,
  learned_at INTEGER,
  starred_at INTEGER,
  updated_at INTEGER NOT NULL
);

-- 6. 每次複習回合統計（User Table）
CREATE TABLE IF NOT EXISTS study_sessions (
  id TEXT PRIMARY KEY,
  deck_type TEXT NOT NULL CHECK (
    deck_type IN (
      'daily_mix', 'gsat_level', 'morpheme', 'starred',
      'learned_review', 'appendix', 'custom_filter'
    )
  ),
  deck_filter_json TEXT NOT NULL DEFAULT '{}',
  started_at INTEGER NOT NULL,
  ended_at INTEGER,
  total_cards INTEGER NOT NULL DEFAULT 0,
  known_swipes INTEGER NOT NULL DEFAULT 0,
  unknown_swipes INTEGER NOT NULL DEFAULT 0,
  requeued_mastered INTEGER NOT NULL DEFAULT 0,
  duration_ms INTEGER NOT NULL DEFAULT 0
);

-- 7. 不可變滑卡審閱日誌：支援 100% 精準 Undo 與學習熱力圖（User Table）
CREATE TABLE IF NOT EXISTS review_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT NOT NULL,
  word_key TEXT NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('swipe_right_known', 'swipe_left_unknown', 'mark_learned_manual')),
  fsrs_rating INTEGER NOT NULL CHECK (fsrs_rating BETWEEN 1 AND 4),
  is_requeue_attempt INTEGER NOT NULL DEFAULT 0 CHECK (is_requeue_attempt IN (0, 1)),
  response_time_ms INTEGER,
  prev_progress_snapshot_json TEXT,
  reviewed_at INTEGER NOT NULL,
  FOREIGN KEY (session_id) REFERENCES study_sessions(id) ON DELETE CASCADE
);

-- 8. 全文檢索虛擬表（FTS5）：同時索引主詞、大考原貌、變體/衍生字、中文釋義與字根拆解
-- 搜尋 plane、ad、agreement、himself、cafe 或「筷子」皆能毫秒命中
CREATE VIRTUAL TABLE IF NOT EXISTS words_fts USING fts5(
  word,
  raw_headword,
  variants_json,
  derived_forms_json,
  inflections_json,
  zh_meaning,
  root_breakdown,
  content='words',
  content_rowid='id',
  tokenize='unicode61 remove_diacritics 1'
);

-- FTS5 外部內容表同步 Triggers（確保單筆自建/修改即時同步；大量 ATTACH/CSV 匯入後則執行 rebuild）
CREATE TRIGGER IF NOT EXISTS words_ai AFTER INSERT ON words BEGIN
  INSERT INTO words_fts(
    rowid, word, raw_headword, variants_json, derived_forms_json,
    inflections_json, zh_meaning, root_breakdown
  ) VALUES (
    new.id, new.word, new.raw_headword, new.variants_json, new.derived_forms_json,
    new.inflections_json, new.zh_meaning, new.root_breakdown
  );
END;

CREATE TRIGGER IF NOT EXISTS words_ad AFTER DELETE ON words BEGIN
  INSERT INTO words_fts(
    words_fts, rowid, word, raw_headword, variants_json, derived_forms_json,
    inflections_json, zh_meaning, root_breakdown
  ) VALUES (
    'delete', old.id, old.word, old.raw_headword, old.variants_json, old.derived_forms_json,
    old.inflections_json, old.zh_meaning, old.root_breakdown
  );
END;

CREATE TRIGGER IF NOT EXISTS words_au AFTER UPDATE ON words BEGIN
  INSERT INTO words_fts(
    words_fts, rowid, word, raw_headword, variants_json, derived_forms_json,
    inflections_json, zh_meaning, root_breakdown
  ) VALUES (
    'delete', old.id, old.word, old.raw_headword, old.variants_json, old.derived_forms_json,
    old.inflections_json, old.zh_meaning, old.root_breakdown
  );
  INSERT INTO words_fts(
    rowid, word, raw_headword, variants_json, derived_forms_json,
    inflections_json, zh_meaning, root_breakdown
  ) VALUES (
    new.id, new.word, new.raw_headword, new.variants_json, new.derived_forms_json,
    new.inflections_json, new.zh_meaning, new.root_breakdown
  );
END;
-- 批次匯入／Seed ATTACH 更新後強制重建索引指令：
-- INSERT INTO words_fts(words_fts) VALUES('rebuild');

-- ==========================================
-- 效能索引（6,000+ 學測字庫實測查詢 < 10ms）
-- ==========================================

-- 級數瀏覽、高頻排序與附錄分區查詢
CREATE INDEX IF NOT EXISTS idx_words_level_active_freq
  ON words(is_active, gsat_level, frequency_rank, word_lower);

CREATE INDEX IF NOT EXISTS idx_words_appendix
  ON words(is_active, appendix_category, word_lower)
  WHERE appendix_category IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_words_word_lower
  ON words(word_lower);

-- 字首 / 字根分類清單與字族反查
CREATE INDEX IF NOT EXISTS idx_morphemes_type_count
  ON morphemes(type, word_count DESC, canonical_form);

CREATE INDEX IF NOT EXISTS idx_word_morphemes_morpheme
  ON word_morphemes(morpheme_id, word_id);

-- SRS 到期複習佇列、重點清單與已學過抽考
CREATE INDEX IF NOT EXISTS idx_progress_status_due
  ON user_word_progress(status, due_at);

CREATE INDEX IF NOT EXISTS idx_progress_starred
  ON user_word_progress(is_starred, starred_at DESC)
  WHERE is_starred = 1;

CREATE INDEX IF NOT EXISTS idx_progress_learned_refresh
  ON user_word_progress(status, last_reviewed_at ASC)
  WHERE status = 'learned';

-- 審閱日誌與連續天數（Streak）統計
CREATE INDEX IF NOT EXISTS idx_review_logs_session
  ON review_logs(session_id, id DESC);

CREATE INDEX IF NOT EXISTS idx_review_logs_word_time
  ON review_logs(word_key, reviewed_at DESC);

CREATE INDEX IF NOT EXISTS idx_review_logs_time
  ON review_logs(reviewed_at DESC);

CREATE INDEX IF NOT EXISTS idx_sessions_started
  ON study_sessions(started_at DESC);
```

---

## 3. 學習與滑卡狀態機 + 間隔重複演算法（SRS）

### 3.1 極簡二元滑卡手勢與 FSRS 演算法映射

對齊 e4f 零負擔刷字體驗與 `docs/02-ux-and-design.md` 的雙向滑動設計（右滑薄荷綠＝學會、左滑草莓粉＝不會），UI 不強迫學生在 4 個艱澀按鈕間猶豫，底層則由 `dart-fsrs` v2.0.1（FSRS 演算法）精準排程：

| 使用者手勢 / 操作 | Domain 語意動作 | FSRS Rating | 狀態轉換與排程效果 |
| :--- | :--- | :---: | :--- |
| **右滑（Swipe Right）** | `SwipeDecision.known`（學會） | `Rating.good (3)` | 推進記憶穩定度 $S$ 與 `due_at`；首次新字或到期複習直接晉升／維持 `learned`（已學過） |
| **左滑（Swipe Left）** | `SwipeDecision.unknown`（不會） | `Rating.again (1)` | 轉入 `learning`（學習中），若原為 `learned` 則 `lapses + 1`，並**即時排入本輪重抽佇列** |
| **點擊星號（★）** | `ToggleStar`（重點） | *(不影響 SRS)* | 切換 `is_starred = 0 / 1`，與「已學過 / 學習中 / 未學」完全獨立正交 |
| **點擊復原（Undo）** | `UndoLastSwipe` | *(精準回滾)* | 搭配 `flutter_card_swiper` 的 `controller.undo()`，於單一 Transaction 還原 `prev_progress_snapshot_json` 並刪除該筆 `review_logs` |

> **手勢方向自訂**：設定頁提供「反轉左右滑手勢」選項；UI 層轉換成 `SwipeDecision.known | unknown` 後才呼叫 Domain 層，演算法與資料完全解耦。

---

### 3.2 「未學 / 學習中 / 已學過」與本輪重抽狀態機

```mermaid
stateDiagram-v2
    [*] --> New : 初始單字 (status='new')

    New --> Learned : 右滑「學會」(首次即熟字)\nFSRS Good(3) · due = +2~3天
    New --> Learning : 左滑「不會」\nFSRS Again(1) · 排入本輪重抽

    state Learning {
        [*] --> InSessionRequeue : 本輪待重抽 (插入後方第3~5張)
        InSessionRequeue --> InSessionRequeue : 重抽再左滑「不會」\n再次排入後方第3~5張
        InSessionRequeue --> ShortTermDue : 重抽右滑「學會」\n完成本輪強化，不重推長期排程\n(保留隔日複習 due_at)
    }

    Learning --> Learned : 隔日/到期複習右滑「學會」\n(非本輪重抽) FSRS Good(3)
    Learned --> Learned : 到期複習右滑「學會」\nFSRS Good(3) · 穩定度S延長
    Learned --> Learning : 到期複習左滑「不會」\nFSRS Again(1) · lapses+1 · 排入本輪重抽

    note right of Learned
        「重點 (is_starred)」為正交獨立標籤，
        New / Learning / Learned 任一狀態皆可一鍵開關。
    end note
```

#### 四大關鍵防呆與體驗機制
1. **防止「假性學會」的本輪重抽規則**：
   - 當單字左滑「不會」進入 `learning` 後，會被動態插入目前牌組後方第 $K$ 張之後：
     $$K = \min\big(\max(3,\; \lfloor \text{remainingCards} / 3 \rfloor),\; 5\big)$$
   - 若剩餘張數 $< 3$，則排至牌尾（若牌堆已空則進入「本輪弱字驗收」）。
   - **關鍵原則**：同一回合內，每張卡只對 FSRS 狀態計算一次（首次審閱）；當本輪重抽再次出現並右滑「學會」時，UI 給予溫柔鼓勵（「本輪記住了！明天再複習確認 🍡」），寫入 `review_logs`（`is_requeue_attempt = 1`），但**不推進長期間隔、不直接標為 `learned`**，等到隔天非重抽狀態下再次右滑學會，才正式晉升為 `learned`（已學過）。
2. **「重點（Starred）」獨立正交 + 頑固字自動提示**：
   - 學生可自由將未學高頻字、易錯字或作文好字加入重點；同時當某字累計 `unknown_count >= 3` 且尚未加星時，畫面浮現可一鍵撤銷的棉花糖膠囊提示：「這個字卡關 3 次囉，已幫你收進重點 ★」。
3. **台灣學測情境 `dart-fsrs` v2.0.1 關鍵排程設定**：
   - **`learningSteps: const []` 與 `relearningSteps: const []`（必填設定）**：`dart-fsrs` v2.0.1 預設為 `[1 分鐘, 10 分鐘]` 與 `[10 分鐘]`；若未清空短時步進，新字首次右滑 `Rating.good` 只會排在 10 分鐘後而無法直接畢業進入 `State.review`（`due = +2~3 天`）。本系統將「回合內重抽」全權交由上層 `RequeuePolicy` 負責，因此 FSRS `Scheduler` **必須明確關閉分鐘級步進**：
     ```dart
     final scheduler = Scheduler(
       desiredRetention: settings.desiredRetention, // 預設 0.90（輕鬆 0.85 / 標準 0.90 / 衝刺 0.93）
       learningSteps: const [],                     // 關閉短時步進，新字右滑 Good 直接畢業至 +2~3 天
       relearningSteps: const [],                   // 本輪左滑重抽交由 RequeuePolicy 控制
       maximumInterval: 90,                         // 台灣學測備戰最大間隔上限 90 天
       enableFuzzing: true,                         // 防止大量卡片集中在同一天到期
     );
     ```
   - **安全反序列化守則**：`dart-fsrs` v2.0.1 的 `State` 僅含 `learning (1)`、`review (2)`、`relearning (3)`。當 `user_word_progress.fsrs_state == 0`（App 未首刷哨兵值）或尚未建立進度列時，直接以 `Card(cardId: hash(wordKey))` 建立全新物件（此時 `stability == null`、`difficulty == null`），**絕不可呼叫 `State.fromValue(0)`**。
4. **100% 原子級復原（Atomic Undo Stack）**：
   - 記憶體維護 `List<UndoEntry>`（記錄 `wordKey`, `reviewLogId`, `wasRequeueInsert`, `requeueInsertedIndex`）。
   - 點擊 Undo 時：於 Drift `transaction()` 內將 `user_word_progress` 還原為 `review_logs.prev_progress_snapshot_json`（若原本為 `new` 則刪除該列）、刪除對應 `review_logs`、扣回 `study_sessions` 計數、若剛才曾插入重抽卡則從佇列移除該複本，最後觸發 `CardSwiperController.undo()` 彈簧拉回卡片。

---

### 3.3 六大牌組查詢策略（Deck Query Strategies）

所有複習入口統一經由 `DeckQueryRepository` 產生單次練習牌組（預設 20 張/回合，支援 10 / 20 / 30 張調整）：

| 牌組模式 | 對應入口 | 核心查詢與排序策略 |
| :--- | :--- | :--- |
| **1. 每日混合複習（`daily_mix`）** | 首頁「開始今日複習」主按鈕 | 70% 名額取 `due_at <= now` 到期卡（`learning` 優先於 `learned`，再依最逾期優先）+ 30% 補入鎖定級數之 `new` 新字（`frequency_rank ASC`）；任一方不足時由另一方補滿。 |
| **2. 依學測級數（`gsat_level`）** | 首頁級數進度環 / 單字庫篩選 | `gsat_level = :level AND appendix_category IS NULL AND is_active = 1`，可疊加狀態（未學/學習中/已學過/重點）過濾。 |
| **3. 依字首 / 字根字族（`morpheme`）** | 字首/字根家族詳情頁「練習此字族」 | 透過 `word_morphemes` JOIN 取出完整字族（如 `root:spect` 的 `respect`, `inspect`, `expect`, `perspective`），優先排入未學與學習中字彙，強化字源串聯記憶。 |
| **4. 重點專攻（`starred`）** | 首頁重點捷徑 / 單字庫「重點」分頁 | `is_starred = 1`；支援 **智慧排程**（到期優先）與 **考前全刷 Cram Mode**（忽略 `due_at`，按 `unknown_count DESC` 排序）。 |
| **5. 已學過抽考（`learned_review`）** | 單字庫「已學過」分頁「隨機抽考」 | `status = 'learned'`，依 `last_reviewed_at ASC`（最久未看）或 `stability ASC` 抽考，防止遺忘。 |
| **6. 附錄專區（`appendix`）** | 單字庫「附錄」分頁 | `appendix_category = :cat`（如國家地區、月份、宗教等），獨立抽卡練習，不計入 Level 1–6 進度環百分比。 |

#### 核心查詢 SQL 範例

```sql
-- 1. 每日混合複習：到期複習卡（learning 優先、最逾期優先）
SELECT w.*, p.status, p.is_starred, p.fsrs_state, p.fsrs_step,
       p.stability, p.difficulty, p.due_at
FROM words w
INNER JOIN user_word_progress p ON p.word_key = w.word_key
WHERE w.is_active = 1
  AND p.status IN ('learning', 'learned')
  AND p.due_at IS NOT NULL
  AND p.due_at <= :now_ms
ORDER BY
  CASE p.status WHEN 'learning' THEN 0 ELSE 1 END ASC,
  p.due_at ASC
LIMIT :review_quota;

-- 2. 字首 / 字根字族牌組（連同高亮區間一次取出）
SELECT w.*, wm.matched_surface, wm.span_start, wm.span_end,
       COALESCE(p.status, 'new') AS status,
       COALESCE(p.is_starred, 0) AS is_starred
FROM word_morphemes wm
INNER JOIN words w ON w.id = wm.word_id
LEFT JOIN user_word_progress p ON p.word_key = w.word_key
WHERE wm.morpheme_id = :morpheme_id
  AND w.is_active = 1
ORDER BY
  CASE COALESCE(p.status, 'new')
    WHEN 'learning' THEN 0
    WHEN 'new' THEN 1
    ELSE 2
  END ASC,
  w.gsat_level ASC,
  w.frequency_rank ASC;

-- 3. 首頁 Level 1–6 進度環統計（排除附錄，精準對齊每級 ~1,000 字）
SELECT
  w.gsat_level,
  COUNT(*) AS total_words,
  SUM(CASE WHEN p.status = 'learned' THEN 1 ELSE 0 END) AS learned_words,
  SUM(CASE WHEN p.status = 'learning' THEN 1 ELSE 0 END) AS learning_words,
  SUM(CASE WHEN p.is_starred = 1 THEN 1 ELSE 0 END) AS starred_words
FROM words w
LEFT JOIN user_word_progress p ON p.word_key = w.word_key
WHERE w.is_active = 1
  AND w.appendix_category IS NULL
  AND w.gsat_level BETWEEN 1 AND 6
GROUP BY w.gsat_level
ORDER BY w.gsat_level ASC;
```

---

## 4. 跨平台分層架構、目錄結構、發音方案與實作路線圖

### 4.1 技術堆疊對齊（主推 Flutter vs 備案 React Native / Expo）

對齊 [01-oss-research.md](file:///c:/Users/appy002255/Desktop/學一下英文/docs/01-oss-research.md) 之開源評比結果，主推薦方案為 **從零建置 Flutter（Impeller 引擎）**，可在 iOS 與 Android 達成完全一致的棉花糖柔和彩色擴散陰影、3D 翻卡與 60/120 FPS 滑卡物理；若團隊長期深耕 TypeScript，本架構之 SQLite Schema 與 SRS 狀態機亦可零改動平移至 React Native (Expo) 備案：

| 架構層級 | 主推薦堆疊：Flutter (Impeller) | 授權 | Plan B 備案：React Native (Expo) |
| :--- | :--- | :---: | :--- |
| **UI 引擎與字型** | Flutter 3.x (Impeller) + 本地打包 `Nunito` / `Noto Sans TC` / `Charis SIL` | BSD / OFL | Expo SDK 52+ + `expo-font` |
| **滑卡物理與微動畫** | `flutter_card_swiper` + `flutter_animate` + `SpringSimulation` | MIT / BSD-3 | `rn-swiper-list` + `react-native-reanimated` + `react-native-gesture-handler` |
| **本機離線資料庫** | `drift` + `sqlite3_flutter_libs`（原生支援 FTS5、響應式 Stream 與 `ATTACH`） | MIT | `expo-sqlite` + `drizzle-orm` |
| **間隔重複演算法** | `fsrs` (`open-spaced-repetition/dart-fsrs` v2.0.1) | MIT | `ts-fsrs` (MIT) |
| **狀態管理與路由** | `flutter_riverpod` + `go_router` | MIT / BSD-3 | `zustand` + `expo-router` |
| **離線語音與音檔** | `flutter_tts` (`^4.2.x`)（+ 可選 `just_audio` 快取播放） | MIT | `expo-speech`（+ 可選 `expo-audio`） |
| **檔案匯入與備份** | `file_picker` + `csv` + `share_plus` + `crypto` | MIT / BSD | `expo-document-picker` + `papaparse` + `expo-sharing` |

---

### 4.2 乾淨分層架構（Clean Layered Architecture）

```mermaid
flowchart TB
    subgraph UI["Presentation Layer（UI & 棉花糖設計系統）"]
        S1["Home Dashboard<br/>級數進度環 · 每日目標"]
        S2["Flashcard Review<br/>flutter_card_swiper · 3D 翻面 · 字根積木"]
        S3["Library & Explorer<br/>級數 · 字首 · 字根 · 附錄 · FTS5 搜尋"]
        S4["Morpheme Detail<br/>字族拆解 · 一鍵家族刷卡"]
        S5["Stats, Settings & Import<br/>進度圖表 · 無損匯入精靈 · 備份"]
    end

    subgraph STATE["Application / State Layer（flutter_riverpod + go_router）"]
        P1["ReviewSessionNotifier<br/>管理牌組佇列、本輪重抽、Undo Stack"]
        P2["LibraryFilterNotifier & StreamProviders<br/>響應式監聽 Drift 查詢即時刷新"]
        P3["Settings & ImportWizardNotifier<br/>手勢方向、目標保留率、匯入預覽"]
    end

    subgraph DOMAIN["Domain Layer（純 Dart 商業邏輯，零框架依賴）"]
        D1["SrsSchedulerService<br/>封裝 dart-fsrs v2 · 二元滑卡狀態機"]
        D2["RequeuePolicy & AutoStarRule<br/>動態間隔重抽 · 卡關 3 次自動重點"]
        D3["VocabImportValidator<br/>欄位別名對照 · word_key 生成"]
    end

    subgraph DATA["Data / Infrastructure Layer（Offline-First 本機服務）"]
        DB["Drift AppDatabase (app_main.sqlite)<br/>WordDao · MorphemeDao · ProgressDao · SessionDao"]
        SYNC["SeedDbSyncService<br/>啟動比對 SHA-256 · ATTACH 無損更新"]
        TTS["PronunciationService<br/>flutter_tts (en-US/en-GB) + 可選 LRU 音檔快取"]
        BAK["BackupService<br/>進度 JSON 匯出與還原"]
    end

    UI --> STATE
    STATE --> DOMAIN
    STATE --> DATA
    DOMAIN --> DATA
    SYNC --> DB
```

---

### 4.3 具體專案目錄結構（Feature-First Folder Layout）

```text
gsat_marshmallow_vocab/
├── tools/
│   └── vocab_etl/                      # Build-Time Python ETL 工具（大考中心 PDF → SQLite）
│       ├── pyproject.toml
│       ├── data/
│       │   ├── raw/                    # 放置使用者提供的 CEEC 111 PDF / 自訂 CSV
│       │   ├── curated_morphemes.json  # 策展級字首/字根/字尾字典（含 allomorphs）
│       │   └── enriched/               # 審校定版之 ceec_111_enriched_v1.json
│       └── src/
│           ├── parse_ceec_pdf.py       # 三欄切分、斷行癒合、括號/斜線/代名詞/附錄解析
│           ├── enrich_vocab.py         # CMUdict IPA + 批次 LLM 台灣繁中/例句/構詞補完
│           ├── validate_spans.py       # 確定性驗證器（繁體檢查、span 區間計算、audit CSV）
│           └── build_sqlite.py         # 產出 gsat_vocab_seed.sqlite + FTS5 + SHA-256
├── assets/
│   ├── db/
│   │   ├── gsat_vocab_seed.sqlite      # 預編譯離線單字庫（隨 App 打包）
│   │   └── seed_manifest.json          # 版本號、SHA-256 校驗碼與大考中心出處聲明
│   └── fonts/                          # 離線內嵌字型（對齊 02-ux-and-design.md）
│       ├── Nunito-*.ttf
│       ├── NotoSansTC-*.otf
│       └── CharisSIL-Regular.ttf       # 精確顯示 IPA 音標符號
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── router.dart                 # go_router：5 大畫面與深層路由
│   │   └── theme/
│   │       ├── marshmallow_tokens.dart # Light (#FCF9F5) / Dark (#1A1514) 色票與陰影 Token (ThemeExtension)
│   │       ├── marshmallow_theme.dart  # ThemeData、24-32px 圓角、字型階梯
│   │       └── motion_specs.dart       # Spring (k=340/240)、翻牌曲線、Haptics 封裝
│   ├── core/
│   │   ├── db/
│   │   │   ├── app_database.dart       # Drift Database 定義與 Migration
│   │   │   ├── tables/                 # words, morphemes, user_word_progress, review_logs...
│   │   │   ├── daos/                   # word_dao, morpheme_dao, deck_query_dao, stats_dao
│   │   │   └── seed_db_sync_service.dart # ATTACH DATABASE 無損同步服務
│   │   ├── srs/
│   │   │   ├── srs_scheduler.dart      # 封裝 dart-fsrs v2.0.1 與二元滑卡狀態轉換
│   │   │   └── requeue_policy.dart     # 本輪重抽動態位移計算與 Undo 結構
│   │   └── audio/
│   │       └── pronunciation_service.dart # flutter_tts + 可選音檔快取抽象層
│   └── features/
│       ├── home/                       # 1. 首頁儀表板（級數進度環、今日目標、快速入口）
│       ├── review/                     # 2. 字卡滑動複習（正反面、字根積木、漸進光暈、Undo）
│       ├── library/                    # 3. 單字庫探索（級數/字首/字根/附錄/狀態/FTS5搜尋）
│       ├── morpheme/                   # 4. 字首/字根家族詳情頁與一鍵字族牌組
│       └── settings/                   # 5. 統計、偏好設定、自訂單字庫無損匯入精靈與備份
└── test/
    ├── srs/                            # FSRS 狀態機、本輪重抽與 Undo 單元測試
    ├── db/                             # Drift 記憶體資料庫、無損 ATTACH 同步與 FTS5 測試
    └── widget/                         # 滑卡互動、複合詞頭排版與無障礙字體測試
```

---

### 4.4 離線發音策略（Offline Pronunciation & TTS Strategy）

為兼顧「零網路完全離線」、「App 安裝包輕量（< 40 MB）」與「自然清楚的美式發音」，採**兩層漸進式發音架構**：

1. **Layer 1（MVP 主力，100% 離線零額外體積）— 系統高品質 TTS (`flutter_tts`)**：
   - **iOS**：透過 `AVSpeechSynthesizer` 優先挑選裝置上已安裝的 Enhanced/Premium `en-US` 語音（如 `Samantha` / `Ava`），並正確設定 `AVAudioSessionCategory.playback` 搭配 `mixWithOthers`，確保即使 iPhone 開啟側邊靜音開關仍可正常聽到單字發音，且不粗暴中斷背景輕音樂。
   - **Android**：透過原生 `TextToSpeech` 指定 `en-US`（設定頁可切換英式 `en-GB`），啟動時預熱引擎避免首次點擊延遲。
   - **智慧朗讀 CEEC 複合詞頭**：`PronunciationService.speakWord(word)` 優先朗讀 **`word.ttsText ?? word.word`**（例如 `chopstick(s)` 的 `tts_text` 為 `chopsticks`，自動唸最自然的複數形；`advertise(ment)/ad` 未覆寫則預設唸主詞 `advertise`），點擊衍生字／變體膠囊時才單獨朗讀該衍生詞（如 `advertisement`）；背面例句區獨立提供例句朗讀，並支援 **正常語速（1.0x） / 慢速聽寫（0.75x）** 切換。
2. **Layer 2（v1.1 進階擴充）— 可選真人發音快取層**：
   - `PronunciationService` 介面預先抽象為 `speakWord(WordEntity word)`：先檢查本機 LRU 快取目錄（`path_provider`）是否有 `word_key.opus` 真人發音檔，命中則由 `just_audio` 秒播；未命中則無縫降級回 Layer 1 `flutter_tts`（後續可在設定頁開放「Wi-Fi 下載高頻 2,000 字離線真人語音包，約 12 MB」）。

---

### 4.5 分階段實作路線圖（Phased Implementation Roadmap）

| 階段 | 預估工期 | 核心里程碑與交付物 |
| :--- | :---: | :--- |
| **Phase 0：資料工程與 ETL 建置** | **3–5 天** | • 實作 `tools/vocab_etl/` 解析使用者提供的 **CEEC 111 學年度詞彙表 PDF**（6,000 詞條 + 9 大附錄）<br/>• 處理全部特殊詞頭標記與斷行修復，產出異常覆核表<br/>• 跑完離線批次補完管線（IPA、台灣繁中釋義、學測例句、字首/字根拆解與 span 區間）<br/>• 編譯並驗證 `gsat_vocab_seed.sqlite` 與 `seed_manifest.json` |
| **Phase 1：MVP 核心滑卡閉環** | **2–3 週** | • Flutter 專案初始化 + 棉花糖 Light/Dark Design System（色票、24–32px 圓角、暖色陰影、離線字型）<br/>• Drift SQLite + `SeedDbSyncService` 預載入資料庫<br/>• **首頁儀表板**（1–6 級進度環、每日目標、快速開刷）<br/>• **字卡滑動複習頁**（`flutter_card_swiper` 左右滑動＋漸進色暈染＋3D 翻面＋字首/字根積木＋本輪重抽＋Undo＋重點 ★＋`flutter_tts` 離線發音）<br/>• **單字庫基礎瀏覽**（依級數、字首、字根、全部/未學/學習中/已學過/重點篩選） |
| **Phase 2：v1.0 完整學測備戰版** | **2 週** | • **字首 / 字根家族詳情頁**＋一鍵「練習此字族」牌組<br/>• **附錄專區**獨立瀏覽與抽卡（9 大附錄）<br/>• **FTS5 全文即時搜尋**（支援變體、衍生字、去重音、中文釋義毫秒搜尋）<br/>• **Runtime 自訂單字庫匯入精靈**（CSV/JSON 欄位對應預覽、無損合併）＋學習進度 JSON 備份/還原<br/>• **進度統計與設定頁**（連續天數 Streak、左右滑方向反轉、FSRS 目標保留率、觸覺強度、Reduced Motion 降級） |
| **Phase 3：v1.1 進階強化與上架** | **1–2 週** | • 重點考前全刷 **Cram Mode** 與「卡關 3 次自動推薦重點」提示<br/>• 離線語速切換（0.75x/1.0x）與可選真人發音 LRU 快取<br/>• 學習熱力圖（依 `review_logs` 統計）與弱點字根分析<br/>• 雙平台真機壓測、授權合規檢核（大考中心聲明／BYOD 開關）與 TestFlight / Google Play 內測發布 |

---

### 4.6 工程驗收檢核表（Verification Checklist）

開發與測試團隊在每個階段完成時，須通過以下可量化驗收項目：

- [ ] **CEEC PDF 解析完整度**：6,000 詞條（1–6 級）與 9 大附錄 100% 匯入無遺漏；抽測 5 大特殊詞頭（`agree(ment)`、`advertise(ment)/ad`、`chopstick(s)`、`he (him, his, himself)`、`café/cafe`）皆正確拆解且 FTS5 任一寫法皆可搜到。
- [ ] **構詞補完品質**：所有有字首/字根標記的單字通過確定性 span 驗證（`word.substring(span_start, span_end).toLowerCase() == matched_surface`）；零簡體中文殘留。
- [ ] **無損字庫更新測試**：模擬使用者已有 100 筆「已學過」、30 筆「重點」與 FSRS 紀錄，套用新版 `gsat_vocab_seed.sqlite` 或 Runtime 匯入 CSV 更新釋義後，驗證 100% 進度與 `due_at` 完好無損。
- [ ] **SRS 狀態機與 Undo 測試**：自動化單元測試涵蓋「新字右滑→已學過」、「新字左滑→本輪重抽→重抽右滑維持學習中→隔日右滑晉升已學過」、「Undo 完整回滾資料庫與重抽佇列」。
- [ ] **離線與效能指標**：飛航模式下冷啟動 < 500ms、單字庫/FTS5 查詢 < 10ms、iOS 與 Android 中階機滑卡與 3D 翻面維持穩定 60 FPS（支援 120Hz 螢幕流暢渲染）、靜音模式下 iOS 發音正常播放。
