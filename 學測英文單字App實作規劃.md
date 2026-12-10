# 台灣學測英文單字雙平台 App：整體實作規劃書

> **文件定位**：本文件為「學測英文單字行動裝置軟體（iOS + Android）」的總覽藍圖與開發入口，整合開源調研、棉花糖設計系統、CEEC 111 學年度詞彙表資料管線與 FSRS 演算法架構，確保開發團隊拿到原始 PDF 後即可直接落地開發。
> **核心定位**：結合 **E4F（WordBranch）字首／字根拆解與狀態追蹤** × **棉花糖現代簡約風極致觸感滑卡** × **現代 FSRS 離線科學排程** × **完整支援大考中心 111 詞彙表與自訂單字庫無損匯入**。

---

## 1. 專案願景與需求對應總表

本規劃完整對應 `新增 文字文件.txt` 與使用者提供之 **財團法人大學入學考試中心《高中英文參考詞彙表 — 111 學年度起適用》（108 年版，共約 6,000 詞條＋9 大附錄）PDF**：

| 使用者核心需求 | 對應產品設計與技術落地規格 | 詳見規格文件 |
| :--- | :--- | :--- |
| **iOS / Android 雙平台運行** | 主推 **Flutter 3.x (Impeller)** 單一程式碼庫原生編譯，確保雙平台棉花糖柔和彩色陰影與 60/120 FPS 手感 100% 一致（另備 React Native / Expo 方案） | `docs/01-oss-research.md` §4<br>`docs/03-architecture-and-data.md` §4 |
| **如 e4f 之字卡複習＋已學過／重點儲存** | 保留 E4F（WordBranch）字首／字根／字尾拆解與「未學 / 學習中 / 已學過 / ★重點」管理，並升級為沉浸式 3D 翻卡＋字根積木一鍵探索字族 | `docs/01-oss-research.md` §1<br>`docs/02-ux-and-design.md` §4.2 |
| **左滑／右滑操作「學會」與「不會」** | 預設**右滑（薄荷綠）＝學會（FSRS `Good`）**、**左滑（草莓粉）＝不會（FSRS `Again`＋本輪動態重抽）**，支援漸進色光暈染、原子復原（Undo）、觸覺回饋與方向反轉設定 | `docs/02-ux-and-design.md` §4.2 & §5<br>`docs/03-architecture-and-data.md` §3 |
| **單字分化：級數、字首、字根（＋附錄）** | 完整對應大考中心 **Level 1–6 級數進度環**、**字首（Prefix）**、**字根（Root）**、**字尾（Suffix）**多對多關聯與字根家族牌組，並獨立收錄 **9 大附錄專區** | `docs/02-ux-and-design.md` §4.3–4.4<br>`docs/03-architecture-and-data.md` §2 & §3.3 |
| **像棉花糖的現代簡約風** | 暖棉花糖米白（Light `#FCF9F5`）與烤棉花糖可可夜（Dark `#1A1514`）雙主題、低皮質醇粉彩（全數通過 **WCAG 2.1 AA**）、24–32px 蓬鬆圓角、暖色擴散軟陰影、`Nunito + Noto Sans TC + Charis SIL` 字體 | `docs/02-ux-and-design.md` §2 |
| **使用者自備單字庫（CEEC 111 PDF＋後續自訂擴充）** | 建置期 Python ETL 解析大考中心三欄 PDF 並離線補齊「台灣繁中釋義 / KK 與 IPA 音標 / 學測例句 / 字首字根」後預編譯 SQLite；執行期支援 CSV/JSON 無損匯入與學習進度備份，絕不覆寫個人學習紀錄 | `docs/03-architecture-and-data.md` §1 |

---

## 2. 開源與競品調研結論：為何不直接 Fork，改採 Flutter + MIT/BSD 積木

### 2.1 競品基準與差異化機會
- **e4f 考據**：即台灣經典字源工具《E4F 字根字首字尾字典（English4Formosa）》（現升級整合為 **WordBranch**）。其「綠/黃已學與待學追蹤」、「首根尾與字族串聯」極具記憶威力，但原生偏重進階檢定字庫與工具風介面，缺乏低壓療癒的滑卡節奏與自訂字庫匯入。
- **盤點 9 個 GitHub 跨平台閃卡專案結論（不建議 Fork）**：功能較完整的開源專案如 `Anki-Android`、`TubeCards` 屬強傳染性 **GPL-3.0**，`Flashcard-Expo-V2` 屬禁止商業與修改的 **CC BY-NC-ND 4.0**，`drt-flashcards` 則無授權檔；其餘 MIT 專案則缺乏字首／字根多對多關聯與高質感滑卡動畫。**全新打造並組合 MIT/BSD 開源套件是最乾淨、無授權地雷且最快落地的路線。**

### 2.2 推薦技術堆疊總覽（全 MIT / BSD 寬鬆授權）

| 模組層級 | 主推薦方案 ⭐：Flutter (Impeller) | 授權 | Plan B 備案：React Native (Expo) |
| :--- | :--- | :---: | :--- |
| **UI 引擎與字型** | Flutter 3.x (Impeller) + 本地打包 `Nunito` / `Noto Sans TC` / `Charis SIL` | BSD / OFL | Expo SDK 52+ + `expo-font`（Android 柔光陰影需補 Skia） |
| **滑卡物理與微動畫** | `flutter_card_swiper` (v7+：`controller.swipe(CardSwiperDirection.left/right)`、`controller.undo()`、`horizontalThresholdPercentage`) + `flutter_animate` | MIT / BSD-3 | `rn-swiper-list` + `react-native-reanimated` + `react-native-gesture-handler` |
| **離線本機資料庫** | `drift` (`2.35.3`) + `sqlite3_flutter_libs`（響應式 Stream、FTS5、`ATTACH`） | MIT | `expo-sqlite` + `drizzle-orm` |
| **間隔重複演算法** | `fsrs`（`open-spaced-repetition/dart-fsrs` v2.0.1） | MIT | `ts-fsrs` (MIT) |
| **狀態管理與路由** | `flutter_riverpod` + `go_router` | MIT / BSD-3 | `zustand` + `expo-router` |
| **離線語音發音** | `flutter_tts`（`^4.2.x`，最新穩定版 `4.2.4`；+ v1.1 可選 `just_audio` 快取） | MIT | `expo-speech`（+ 可選 `expo-audio`） |
| **檔案匯入與備份** | `file_picker` + `csv` + `share_plus` + `crypto` | MIT / BSD | `expo-document-picker` + `papaparse` + `expo-sharing` |

> **為何 Flutter 勝出？** 「棉花糖現代簡約風」極度仰賴柔和彩色擴散陰影（非 Android 預設灰黑陰影）與 60/120 FPS 滑卡＋3D 翻面整合；Flutter 的 Impeller 引擎可在 iOS 與 Android 達到 100% 像素級一致。若團隊純熟 TypeScript，亦可依 Plan B 對照表無縫平移，底層 SQLite Schema 與 SRS 狀態機完全共用。

---

## 3. 棉花糖現代簡約風 UI/UX 與互動亮點

### 3.1 雙主題核心色票（全數通過 WCAG 2.1 AA 對比檢核）

| 語意角色 | Light：棉花糖晨光（預設） | Dark：烤棉花糖可可夜 | 應用位置 |
| :--- | :--- | :--- | :--- |
| **主畫布 / 卡片表層** | `#FCF9F5` / `#FFFFFF` | `#1A1514` / `#26201E` | 全頁暖米白畫布、雲朵白主字卡（`32px` 圓角） |
| **主文字 / 次文字** | `#2D2624` / `#665B56` | `#F7EFEA` / `#C9BCB5` | 英文主單字、繁中釋義、例句（無純黑刺眼感） |
| **學會 / 已掌握（薄荷奶霜）** | 底 `#E3F7EE` · 字 `#1B6B4D` | 底 `#1E332B` · 字 `#AEEBD1` | 右滑暈染、「學會 ✓」印章、已學過標籤 |
| **不會 / 再複習（草莓牛奶）** | 底 `#FDEBF0` · 字 `#A82848` | 底 `#3A2229` · 字 `#FFC2D0` | 左滑暈染、「再複習 ↺」印章、學習中提示 |
| **重點收藏（奶油蛋黃）** | 底 `#FFF6DA` · 字 `#855600` | 底 `#382E1C` · 字 `#FFE7A3` | 重點星號（★）、連續天數 Streak |
| **構詞積木（首 / 根 / 尾）** | 薰衣草 `#F2EEFE` / 晴空 `#E8F6FE` / 蜜桃 `#FFF0E6` | 深紫 `#2D2640` / 深藍 `#1E303D` / 深橘 `#3B2920` | 字卡背面彩色棉花糖積木、點擊直達字族頁 |

### 3.2 五大核心畫面與關鍵體驗
1. **首頁儀表板（Home Dashboard）**：今日目標進度環、連續天數（Streak）、一鍵「繼續複習今日牌組」主 CTA、「★重點」與「↺未學與待加強」Bento 捷徑，以及 Level 1–6 彩虹糖果粉彩進度環。
2. **字卡滑動複習頁（Flashcard Swipe Review）**：
   - 全螢幕沉浸式三層立體牌堆；正面專注回憶與發音（附選用「提示：顯示字根積木」膠囊），輕點空白處 3D 翻面看**彩色字首字根積木、分詞性中文釋義與學測例句**。
   - **雙重滑動判定門檻**（拖曳距離 ≥ 36% 卡寬 或 甩動速度 ≥ 800 pt/s）、Spring 彈簧回饋（Snap-Back `k=340, b=26` / Fly-Off `k=240, b=22`）、iOS/Android 觸覺震動、一鍵復原（Undo）與無障礙底部按鈕（`✕ 不會` / `✓ 學會`）。
3. **單字庫與分類探索（Word Library）**：4 大分類切換（`級數 Lv.1–6 | 字首 | 字根 | 附錄`）× **5 態狀態篩選膠囊**（`全部 / 未學 / 學習中 / 已學過 / ★重點`）× 毫秒級中英 FTS5 即時搜尋（支援去重音、變體與衍生字命中）。
4. **字首／字根家族詳情頁（Morpheme Detail）**：顯示字根語源核心意義與記憶訣竅、列出該家族所有學測單字，並提供一鍵 **「練習此字根家族」** 專屬刷卡牌組。
5. **進度統計、設定與自訂單字庫無損匯入精靈**：學習數據、左右滑手勢反轉、`[ KK / IPA ]` 音標切換、FSRS 目標保留率、自訂 CSV/JSON 欄位預覽無損匯入、進度 JSON 備份還原、大考中心非營利出處與開源授權頁。

### 3.3 大考中心特殊詞頭排版對策（防 375px 小螢幕爆版）
針對大考中心 PDF 特有格式，採 **「主詞頭聚焦＋副變體膠囊分層」** 排版：
- 括號衍生名詞（`agree(ment) v./(n.)`、`argue(argument)`）：主標放大顯示基礎字，下方附柔和膠囊 `[ + -ment → agreement ]` 與虛線衍生詞性 `[ (n.) ]`，背面分詞性條列釋義。
- 斜線並列變體（`advertise(ment)/ad`、`chairperson/chair/chairman/chairwoman`、`O.K./OK/okay`）：主標取首項（特例 `O.K./OK/okay` 取 `okay` 利於發音），其餘變體收斂為水平 `Wrap` 小膠囊（列表頁以 `+N 變體` 防爆版），點擊任一變體皆可個別發音。
- 複數括號（`chopstick(s)`、`saving(s)`）與代名詞變化（`he (him, his, himself)`）：分別以常用複數發音覆寫（`tts_text = chopsticks`）與格位小膠囊清楚呈現。

---

## 4. CEEC 111 PDF 資料管線、SQLite 架構與 FSRS 滑卡排程

### 4.1 CEEC 111 PDF 解析與離線補完管線（Build-Time + Runtime 雙軌）
由於大考中心 PDF **僅含「單字、詞性、級別（1–6）」與 9 大附錄**（不含釋義、音標、例句、字首字根），建置期透過 `tools/vocab_etl/` Python 管線完成一次離線編譯：

```mermaid
flowchart LR
    P["CEEC 111 PDF<br/>(6,000 詞條 + 9 附錄)"] --> S1["Stage 1: pdfplumber 三欄解析<br/>座標切欄 · 斷行癒合 · 特殊標記拆解"]
    S1 --> S2["Stage 2: 開源詞典對齊<br/>ipa-dict/CMUdict (IPA+KK)<br/>ECDICT+OpenCC (s2twp)<br/>MorphoLex-en 字源候選"]
    S2 --> S3["Stage 3: 離線批次 LLM 補完<br/>台灣高中繁中釋義 · 學測例句<br/>受控字根標註 + Span 驗證"]
    S3 --> S4[("gsat_vocab_seed.sqlite<br/>預載打包，離線 < 300ms 秒開")]
    S4 --> S5["App 啟動 / Runtime 匯入<br/>ATTACH 無損 Upsert 內容表<br/>100% 保留學習紀錄"]
```

- **無損升級機制**：所有學習進度一律以穩定自然鍵 `word_key`（如 `advertise::v_n`、`appendix:months::january`）關聯而非自增 `id`；更新內建字庫時於單一 Transaction `ATTACH DATABASE` 同步 `words` / `morphemes`，**透過 `word_key` 與 `morpheme_key` JOIN 映射主庫 ID 重建 `word_morphemes`**，並執行 `INSERT INTO words_fts(words_fts) VALUES('rebuild');` 確保全文檢索零失步，全程絕不觸碰 `user_word_progress`。

### 4.2 核心 SQLite 資料表摘要（離線優先）
- **`words`**：含 `word_key`, `raw_headword`, `word`, `pos`, `zh_meaning`, `ipa`, `kk_phonetic`, `tts_text`, `gsat_level (0–6)`, `appendix_category`（9 大分類：`numbers`, `weekdays`, `months`, `seasons`, `countries_regions`, `continents`, `oceans`, `religions`, `pos_terms`）, `variants_json`, `derived_forms_json`, `inflections_json`, `example_en/zh`, `root_breakdown`, `notes`。
- **`morphemes` & `word_morphemes`**：構詞主檔與多對多關聯（含 `span_start` / `span_end` 供字卡積木高亮）。
- **`user_word_progress`**：以 `word_key` 為主鍵，儲存 `status (new/learning/learned)`、`is_starred`（正交重點標記）、FSRS 參數（`fsrs_state`, `fsrs_step`, nullable `stability` & `difficulty`, `due_at`, `lapses`）。
- **`study_sessions` & `review_logs`**：回合統計與不可變滑卡日誌（存 `prev_progress_snapshot_json` 達成 100% 原子 Undo）。
- **`words_fts` (FTS5)**：外部內容全文檢索表（附單筆同步 Triggers＋批次 `rebuild`），支援搜尋任一變體、衍生字、去重音拼法與中文釋義 < 10ms 命中。

### 4.3 二元滑卡狀態機與 `dart-fsrs` v2.0.1 關鍵防呆
- **右滑「學會」＝ `Rating.good (3)`**；**左滑「不會」＝ `Rating.again (1)`**；**重點（★）** 完全獨立正交（卡關 3 次自動浮現推薦加入重點提示）。
- **防假性學會本輪重抽**：左滑不會的卡片進入 `learning`，由 `RequeuePolicy` 動態插回目前牌堆後方第 $3\text{–}5$ 張重抽；同回合重抽答對後順利結束本輪，但維持 `learning` 並保留隔日複習，隔日非重抽再次右滑學會才正式晉升 `learned`（已學過）。
- **`dart-fsrs` v2.0.1 必填設定**：初始化 `Scheduler` 時務必設為 `learningSteps: const []`、`relearningSteps: const []`、`maximumInterval: 90`、`desiredRetention: 0.90`，確保新字首次右滑直接畢業至 `+2~3 天`（本輪重抽交由上層控管），且 `fsrs_state == 0` 僅作 App 未首刷哨兵值（切勿呼叫 `State.fromValue(0)`）。
- **離線發音策略**：MVP 由 `flutter_tts`（`^4.2.x`）優先朗讀 `word.ttsText ?? word.word`（iOS 開啟 `playback + mixWithOthers` 確保靜音模式仍可發音），v1.1 預留 `just_audio` 真人音檔 LRU 快取層無縫降級。

### 4.4 著作權與開源授權合規防線
- **大考中心 PDF（第 1 頁著作權聲明）**：屬財團法人大學入學考試中心基金會所有，**「僅供非營利目的使用，轉載請註明出處；若作為營利目的使用，應事前書面同意授權」**。
  - **非營利個人／公益免費版**：可隨 App 打包編譯字庫，並於設定頁「關於與授權」明確標註大考中心出處。
  - **未來商業化（廣告／付費）雙軌策略**：(A) 事前向大考中心申請書面授權；或 (B) 切換為 **BYOD 模式**（App 僅內建開源示範字包，由使用者自行匯入官方詞彙表轉換檔）。
- **開源資料集授權隔離**：App 程式碼與核心套件全採 MIT / BSD；補完底層優先選用寬鬆授權之 `ECDICT` (MIT) + `OpenCC` (Apache-2.0) + `ipa-dict` (MIT) + `CMUdict`；引用 `MorphoLex-en` 須核對 `LICENSE.md` 並引用原論文（*Sánchez-Gutiérrez et al., 2018*）；若採用 `Kaikki.org / Wiktionary` 或 `etymology-db`（CC BY-SA），衍生資料表須維持 CC BY-SA 標示（不傳染 App 程式碼），且不直接將 `Tatoeba` 音檔與無授權 repo 打包入正式版。

---

## 5. 分階段實作路線圖與下一步行動清單

| 階段 | 預估工期 | 核心交付里程碑 |
| :--- | :---: | :--- |
| **Phase 0：資料工程與 ETL** | **3–5 天** | 建置 `tools/vocab_etl/`，解析 CEEC 111 PDF（6,000 詞條＋9 附錄）→ 補完繁中釋義／KK 與 IPA／學測例句／字首字根與 Span → 產出驗證通過之 `gsat_vocab_seed.sqlite` |
| **Phase 1：MVP 核心滑卡閉環** | **2–3 週** | Flutter 專案初始化＋棉花糖 Light/Dark `ThemeExtension`＋Drift DB 預載＋首頁儀表板＋字卡滑動複習（左右滑動、3D 翻面、字根積木、本輪重抽、Undo、重點★、`flutter_tts` 發音）＋單字庫基礎瀏覽 |
| **Phase 2：v1.0 完整學測備戰版** | **2 週** | 字首／字根家族詳情與一鍵字族刷卡、9 大附錄專區、FTS5 變體即時搜尋、Runtime CSV/JSON 無損匯入精靈與學習進度備份還原、統計與設定頁（Streak、手勢反轉、KK/IPA 切換、Reduced Motion） |
| **Phase 3：v1.1 進階強化與上架** | **1–2 週** | 重點考前全刷 Cram Mode、卡關 3 次自動推薦重點、語速切換（0.75x/1.0x）與可選真人音檔快取、學習熱力圖、雙平台效能壓測與授權合規上架（TestFlight / Google Play） |

### 立即啟動的下一步行動清單（Next Actions）
1. **確認發布定位（非營利個人／免費無廣告 vs 未來營利）**：決定預載大考中心字庫或啟用 BYOD 匯入流程。
2. **將大考中心 111 詞彙表 PDF 放入 `tools/vocab_etl/data/raw/`**：立即啟動 **Phase 0**，驗證 6,000 詞條＋9 附錄與 6 類特殊詞頭解析正確率。
3. **執行 `flutter create` 初始化專案骨架**：依 `docs/03-architecture-and-data.md` §4.3 建立 Feature-First 目錄與 Drift Schema，同步匯入 `docs/02-ux-and-design.md` §6 的棉花糖 Design Tokens 進入 Phase 1 開發。

---

## 6. 深入規格文件導覽（Detailed Specs Index）

| 文件路徑 | 涵蓋主題與工程師查閱重點 |
| :--- | :--- |
| [`docs/01-oss-research.md`](docs/01-oss-research.md) | E4F（WordBranch）與 6 大競品評比、9 個 GitHub 開源閃卡專案授權盤點、Flutter vs React Native (Expo) 技術決策、CEEC PDF 解析參考與開源詞典／字源資料集授權清單 |
| [`docs/02-ux-and-design.md`](docs/02-ux-and-design.md) | 棉花糖現代簡約風完整 Design System（Light/Dark WCAG AA 色票、圓角/暖色陰影、字體階梯、可直接匯出之 Token JSON）、5 大畫面 ASCII 線框圖、大考中心 6 類複合詞頭與 9 大附錄排版規則、Spring 物理與觸覺回饋規格 |
| [`docs/03-architecture-and-data.md`](docs/03-architecture-and-data.md) | CEEC 111 PDF 解析與雙軌 ETL 管線、標準 CSV/JSON 範本、完整 SQLite DDL（含 `kk_phonetic`/`tts_text`/FTS5 Triggers/`ATTACH` 無損升級 SQL）、Mermaid ER 圖與狀態機、`dart-fsrs` v2.0.1 設定、Flutter 目錄結構、離線發音與量化驗收檢核表 |
