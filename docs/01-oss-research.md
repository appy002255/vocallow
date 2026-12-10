# 學測英文單字雙平台 App：開源生態與競品調研報告

> 本報告針對台灣學測（GSAT）英文單字雙平台行動應用程式（iOS & Android）進行競品拆解、開源專案與授權盤點、關鍵開源套件與字源資料集評估，並提出明確的技術選型建議，供架構設計與 UI/UX 設計對齊採用。

---

## 1. 「e4f」深度解析與競品基準分析 (App Benchmark)

### 1.1 「e4f」是什麼？核心 UX 機制拆解

在台灣的英文單字學習生態中，**「e4f」** 指的是由台灣留美碩博士團隊開發的經典字源單字工具 **《E4F 字根字首字尾字典》（English4Formosa）**。該團隊後續已將其核心系統升級、整合並更名為 **WordBranch（字中字+ 字首字根）**（Google Play：[tw.wordbranch.app](https://play.google.com/store/apps/details?id=tw.wordbranch.app)）。早期獨立的 E4F 行動端 App 隨作業系統更迭已陸續下架或停止獨立更新，但它的記憶法與字卡複習體驗在台灣考生間仍具高度代表性。

從使用者需求回推，E4F / WordBranch 令人印象最深刻的核心 UX 機制包含：

1. **「已學過 / 待學 / 重點」視覺化狀態管理**：
   - 單字被清晰標記為「已學過（綠色）」與「待學（黃色）」，配合重點收藏與個人查詢足跡自動歸檔，避免反覆查閱同一個生字卻毫無累積感。
   - 進階設計為**「已學救待學」聯想機制**：利用使用者已標記「已學過」的基礎字（如 `author`），主動串聯並推導「待學」的高階衍生字（如 `authority`）。
2. **「雙、字、根、無」結構化拆解與單字家族**：
   - **雙單字**：`flagship = flag + ship`
   - **字中字**：由已知短字推導長字（如 `linear` ← `line`）
   - **首根尾（Prefix / Root / Suffix）**：將長單字拆解為可複用的字首、字根、字尾，並以字族樹（如 `equ-` → `equal`, `equation`, `equator`；`port` → `transport`, `import`, `export`）一次串起多個字彙。
3. **字卡複習（Flashcards）與檢定清單**：
   - 提供翻牌、發音、拼字練習與進度視覺化，涵蓋學測、指考、TOEIC、TOEFL、GRE 等分類。
4. **E4F 針對台灣學測生的痛點與缺口**：
   - 原生字庫偏向 TOEFL / GRE / SAT 等進階字彙，若未緊扣教育部《高中英文參考詞彙表》（六級制，約 4,500–7,000 單），學測生容易在超綱衍生字上耗費過多時間。
   - 介面偏重字典與樹狀拆解工具屬性，缺乏現代感、低壓療癒的「左右滑動直覺刷卡（Swipe Deck）」手感，也無法直接匯入考生自己整理好的客製化單字庫。

---

### 1.2 台灣與國際主流競品基準評比

| 競品 App | 核心定位與強項 | 核心互動 / UX 機制 | 對本專案的借鏡重點 | 明顯缺口（本專案機會點） |
| :--- | :--- | :--- | :--- | :--- |
| **WordBranch（原 E4F）** | 台灣字源拆解標竿；首根尾 + 字中字家族樹 | 綠/黃「已學過/待學」標記、已學帶新字、字卡翻牌 | **必學**：單字拆解呈現、「已學過/重點」狀態分流、點擊字根展開字族 | 介面較偏傳統工具風、缺乏順滑左右滑卡節奏、不支援使用者匯入自有字庫 |
| **WORD UP** | 台灣大考與檢定暢銷 App；出版社 7000 單字書數位化 | 滑動/翻轉字卡、AI 艾賓浩斯排程、拼字/聽力/三態測驗、自建卡堆 | **必學**：「先複習、後學習」每日排程、倒數計畫與多元複習入口 | 完整字庫多為付費解鎖書本；缺乏系統性的字首/字根跨字串聯與棉花糖極簡美學 |
| **Drops** | 國際微學習標竿；5 分鐘碎片化遊戲體驗 | 高度流暢的拖曳與方向滑動（下滑收藏已會、上滑跳過）、震動回饋、柔和向量設計 | **必學**：零設定門檻、高愉悅度微互動（Micro-interactions）、柔和低壓的視覺節奏 | 偏向基礎詞義辨識，無法應付台灣學測深度語意/例句與自訂大字庫 |
| **Anki / AnkiDroid** | 間隔重複（SRS）黃金標準；支援 FSRS / SM-2、完全離線 | 正面回憶 → 翻面 → 四段評分（Again / Hard / Good / Easy） | **必學**：採用現代 **FSRS** 演算法、100% 離線本機資料庫與高效率主動回憶 | UI 高度工程化且枯燥、學習曲線陡峭、無原生左右滑動手勢與字根分類 |
| **Quizlet** | 全球學生最普及字卡平台；社群共享題庫 | 翻卡、行動端左右滑動分類、Learn / Test / Match 多模式 | **必學**：極簡明確的「左滑再練 / 右滑已掌握」直覺心智模型 | 免費版廣告與付費牆嚴重限縮智慧學習模式；長期記憶排程弱於 FSRS |
| **台灣學測專門 App**<br>（如《學測單字+》、《死神單字》、《Tomaru》） | 緊貼 108 課綱大考中心 6 級字表（4,500–7,000 單）與歷屆考古題 | 分級卡包、閃卡、錯題回練；《Tomaru》強調無廣告清爽介面 | **必學**：以大考中心 **Level 1–6 級數** 作為主軸導覽，貼合台灣高中生刷字習慣 | 皆鎖死內建字庫，**無法載入使用者自己的單字庫**，且幾乎沒有「字首/字根拆解」整合 |

**產品差異化定位總結**：
本專案正好切中目前市場的黃金空白區——將 **「E4F 的字首/字根拆解 + 已學過/重點管理」**、**「Drops / Quizlet 的直覺左右滑動與棉花糖療癒手感」**、**「Anki 的現代 FSRS 離線科學複習」**，以及 **「完全支援使用者匯入自有學測單字庫」** 四者合一。

---

## 2. 跨平台開源閃卡與單字 App 盤點 (GitHub 實地查核)

為評估是否適合「直接 Fork 改造」或「僅作架構參考」，以下盤點並核實 GitHub 上具代表性的跨平台（Flutter、React Native / Expo、Capacitor）及經典開源記憶卡專案：

| 專案名稱與驗證連結 | 技術堆疊 | 授權條款 (License) | 社群規模 / 狀態備註 | 評估結論：Fork vs 參考 |
| :--- | :--- | :--- | :--- | :--- |
| **[ankidroid/Anki-Android](https://github.com/ankidroid/Anki-Android)** | Android 原生 (Kotlin/Java + Rust 後端) | **GPL-3.0**（後端 AGPL-3.0、API LGPL-3.0） | ~12,000 stars，高度活躍 | **僅供參考（不可 Fork）**。非跨平台（無 iOS），且具強 Copyleft 傳染性；適合參考其 FSRS 整合與複習統計邏輯。 |
| **[friebetill/TubeCards](https://github.com/friebetill/TubeCards)** | Flutter (Dart) | **GPL-3.0** | ~357 stars，跨平台 SRS 閃卡 | **僅供參考（不建議 Fork）**。採 GPL-3.0 授權（若日後想上架閉源或商業化會受限），且資料模型高度綁定 YouTube 影片學習流程。 |
| **[thekbbohara/spaced](https://github.com/thekbbohara/spaced)** | React Native / Expo | **MIT** | 輕量全離線主動回憶與單卡 SRS | **適合參考（不建議 Fork）**。授權友善且離線結構單純，但缺乏字根多對多關聯、自訂詞庫匯入管道與高階棉花糖動畫。 |
| **[Key-To-Korean/reactnd-flashcards](https://github.com/Key-To-Korean/reactnd-flashcards)** | React Native / Expo + Redux | **MIT** | 內建 ~6,000 韓文單字、清單分頁與推播 | **僅供參考（不建議 Fork）**。可觀摩數千筆單字的清單載入與分頁模式，但依賴舊版 Redux/Expo 架構，重構成本高於重寫。 |
| **[synergyboat/flashcard-ai-app-cross-platform](https://github.com/synergyboat/flashcard-ai-app-cross-platform)** | Flutter / React Native / SwiftUI / Compose | **MIT** | ~11 stars，跨框架基準對照範例 | **僅供參考**。適合作為 Flutter 與 RN 翻卡動畫實作的語法對照樣本，非完整產品架構。 |
| **[Domenico-Esposito/simple-flashcards](https://github.com/Domenico-Esposito/simple-flashcards)** | React Native / Expo | 開源（需依 repo 授權檔確認） | 含牌組管理、TikTok 風格刷題與統計 | **僅供互動參考（不建議 Fork）**。功能偏向簡易測驗，缺少 FSRS 排程與字根字首資料結構。 |
| **[WoodyLinwc/Flashcard-Expo-V2](https://github.com/WoodyLinwc/Flashcard-Expo-V2)** | React Native / Expo + SQLite | **CC BY-NC-ND 4.0** | 離線 SQLite 閃卡 App | **嚴禁 Fork**。CC BY-NC-ND 明確禁止商業用途（NC）與修改衍生（ND）。 |
| **[denismegerle/drt-flashcards](https://github.com/denismegerle/drt-flashcards)** | Flutter (Web & Android) | **未宣告開源授權 (No License)** | 含資料模型、主題與多語系 | **嚴禁 Fork**。無授權檔在著作權法上等同保留所有權利（All Rights Reserved）。 |
| **[jonathan-is-working/hanzi-note](https://github.com/jonathan-is-working/hanzi-note)** | Capacitor + React + TypeScript | 請以 repo 為準 | 離線中文複習 App + FSRS | **僅供參考（不建議採 Capacitor）**。驗證了 WebView 混合式 App 可整合 FSRS，但手勢滑卡與彈簧物理流暢度不如 Flutter 或 RN Reanimated。 |

### 盤點關鍵發現
市面上**並不存在**同時具備「MIT/BSD 寬鬆授權 + 雙平台 60/120 FPS 滑卡物理 + FSRS 演算法 + 離線 SQLite 自訂詞庫 + 字首/字根多對多關聯」的現成開源專案。若硬是 Fork 現有專案，不但會面臨 GPL/CC-ND 授權地雷，還必須大改資料層與重寫幾乎所有 UI，得不償失。

---

## 3. 加速開發的關鍵開源套件與字源資料集

與其 Fork 龐雜或受限的現成 App，不如在成熟的跨平台框架上直接組合經過實戰驗證的 **MIT / BSD 授權開源積木**：

### 3.1 卡片滑動與微互動動畫 (Swipe Deck & Animations)

| 生態系 | 套件名稱與驗證連結 | 授權 | 核心能力與適用場景 |
| :--- | :--- | :--- | :--- |
| **Flutter** | **[flutter_card_swiper](https://pub.dev/packages/flutter_card_swiper)** ([GitHub](https://github.com/ricardodalarme/flutter_card_swiper)) | **MIT** | ~205+ stars，社群首選（v7+）。支援四向滑動（可鎖定僅左右滑動）、透過 `CardSwiperController` 執行程式滑動 `controller.swipe(CardSwiperDirection.left / right)` 與復原 `controller.undo()`（搭配 `onUndo` 回呼），且 `cardBuilder` 直接回傳即時拖曳百分比（`horizontalThresholdPercentage` / `verticalThresholdPercentage`），可直接驅動「右滑薄荷綠 / 左滑草莓粉」的漸層色罩與方向徽章。 |
| **Flutter** | **[appinio_swiper](https://pub.dev/packages/appinio_swiper)** | 開源 (pub.dev) | 支援追蹤即時位移與旋轉角度、自訂背景堆疊卡片間距與偏移量，可作為 `flutter_card_swiper` 的備選。 |
| **Flutter** | **[flutter_animate](https://pub.dev/packages/flutter_animate)** ([GitHub](https://github.com/gskinner/flutter_animate)) | **BSD-3-Clause** | ~1,100+ stars（Flutter Favorite）。用極簡宣告式鏈結即可做出棉花糖式 Q 彈縮放（Scale/Spring）、柔和淡入與微震動效果。 |
| **React Native** | **[rn-swiper-list](https://github.com/Skipperlla/rn-swiper-list)** | **MIT** | ~310 stars，建立在 Reanimated 與 Gesture Handler 之上，提供流暢的 Tinder 式滑卡與撤銷能力。 |
| **React Native** | **[react-native-reanimated](https://github.com/software-mansion/react-native-reanimated)** | **MIT** | 透過 JSI 在原生 UI Thread 執行彈簧物理與手勢驅動動畫，消除舊版 JS Bridge 掉幀問題。 |

### 3.2 間隔重複演算法 (Spaced Repetition / SRS)

傳統 SM-2 演算法容易陷入「難字間隔永遠縮死（Ease Hell）」問題，現代記憶卡 App（包含新版 Anki）均已轉向 **FSRS (Free Spaced Repetition Scheduler)**，由 [open-spaced-repetition](https://github.com/open-spaced-repetition) 組織開源維護，採用 **DSR（Difficulty 難度、Stability 穩定度、Retrievability 提取率）** 三變數模型：

| 語言 / 框架 | 套件名稱與驗證連結 | 授權 | 版本 / 規模 | 說明 |
| :--- | :--- | :--- | :--- | :--- |
| **Dart / Flutter** | **[fsrs (`dart-fsrs`)](https://pub.dev/packages/fsrs)** ([GitHub](https://github.com/open-spaced-repetition/dart-fsrs)) | **MIT** | `2.0.1` (~68 stars) | 官方組織維護之純 Dart 實作，零原生編譯負擔，可直接對接本 App 的「右滑 = Good（學會）/ 左滑 = Again（不會）」簡化評分映射。 |
| **TypeScript / RN** | **[ts-fsrs](https://github.com/open-spaced-repetition/ts-fsrs)** | **MIT** | ~911 stars | FSRS 在 JS/TS 生態中最成熟的實作，同時適合 React Native (Expo) 端或建置期模擬測試腳本。 |

### 3.3 離線本機資料庫與基礎建設 (Offline-First SQLite)

| 生態系 | 套件名稱與驗證連結 | 授權 | 說明 |
| :--- | :--- | :--- | :--- |
| **Flutter** | **[drift](https://pub.dev/packages/drift)** ([GitHub](https://github.com/simolus3/drift)) | **MIT** | ~3,300+ stars，穩定版 `2.35.3`。型別安全且支援響應式 Stream 查詢的 SQLite ORM，完美支援預先打包 SQLite 單字庫檔案、複雜多對多查詢（級數 × 字首 × 字根 × 狀態篩選）與安全版本遷移（Schema Migration）。（輕量替代：`sqflite` — [pub.dev](https://pub.dev/packages/sqflite)，BSD-2-Clause） |
| **Flutter** | **[flutter_riverpod](https://pub.dev/packages/flutter_riverpod)** & **[go_router](https://pub.dev/packages/go_router)** | **MIT** / **BSD-3-Clause** | Flutter 官方與社群主流之狀態管理與宣告式路由組合。 |
| **React Native** | **[expo-sqlite](https://github.com/expo/expo)** (+ Drizzle ORM) | **MIT** | Expo 官方內建 SQLite 套件，支援 WAL 模式與同步/非同步查詢，搭配 Drizzle ORM 具極佳的 TypeScript 開發體驗。 |

### 3.4 大考中心（CEEC）108/111 學測詞彙表解析專案與離線補完資料集（針對實際提供之 PDF）

由於使用者已提供實際詞庫來源——**大學入學考試中心《高中英文參考詞彙表 — 111 學年度起適用》（108 年版，共約 6,000 詞條＋附錄）PDF**，且原始 PDF **僅含「單字、詞性、級別（1–6）」**，不含中文釋義、音標（KK/IPA）、例句與字首/字根拆解，因此「PDF 解析正規化 → 多源開源辭典/字源批次補完 → SQLite 預載打包」是本專案最核心的建置期管線。

#### A. 大考中心 108/111 詞彙表開源解析參考專案

| 專案與驗證連結 | 內容與用途 | 授權與使用注意 |
| :--- | :--- | :--- |
| **[EngTW/English-for-Programmers (108-edition JSON)](https://github.com/EngTW/English-for-Programmers/tree/main/lists/Taiwan-high-school-6K-108-edition)** | 台灣程式開發者社群將大考中心 108 年版《高中英文參考詞彙表》清理為 JSON 格式，並記錄了 PDF 清理心得與 Schema 設計。 | 根目錄未宣告標準開源授權檔，且原始資料仍受大考中心非營利條款約束；**建議僅作交叉驗證（QA 對照）與邊界案例參考**，正式管線直接由使用者提供之官方 PDF 解析產出。 |
| **[KAROKERI/hs7000-anki](https://github.com/KAROKERI/hs7000-anki)** | 針對 111 學年度起適用版本之開源 Python PDF 解析與 Anki 卡片生成腳本。 | 資料源屬大考中心（非營利），卡片模板沿用 CC BY-NC 4.0；**適合參考其處理括號衍生字與斜線變體的正規表達式思路**，不直接複製模板。 |
| **[jsvine/pdfplumber](https://github.com/jsvine/pdfplumber)**（~10.9k stars） / **[py-pdf/pypdf](https://github.com/py-pdf/pypdf)**（~10.3k stars） | Python PDF 座標級擷取套件。`pdfplumber` 可精準依據 X/Y 座標切分大考中心 PDF 的「三欄版面」，避免跨欄文字沾黏並偵測跨行斷字（如 `sportsman/sportswoma\nn`）。 | **MIT** (`pdfplumber`) / **BSD-3-Clause** (`pypdf`)，完全寬鬆授權，推薦作為主解析引擎。 |

#### B. 合法開源英中辭典、音標、繁中在地化與例句資料集

| 補完欄位 | 推薦開源資料集 / 工具與驗證連結 | 授權條款 (License) | 特性與在 ETL 管線中的角色 |
| :--- | :--- | :--- | :--- |
| **英文釋義 / 中文釋義 / 詞形變化** | **[skywind3000/ECDICT](https://github.com/skywind3000/ECDICT)**（~8.7k+ stars） | **MIT License** | 免費開源英中詞典資料庫，收錄海量詞條、詞性、中文釋義、詞頻（BNC/FRQ）與動詞/名詞變化（`exchange`）。因內建中文為簡體，須串接下方 `OpenCC` 轉為台灣正體。 |
| **簡轉繁＋台灣用語轉換** | **[BYVoid/OpenCC](https://github.com/BYVoid/OpenCC)** | **Apache-2.0** | 使用 **`s2twp`** 設定檔，將 ECDICT 等簡體釋義自動轉為**台灣正體中文標準與台灣習慣詞彙**（再由人工抽檢學測核心多義詞）。 |
| **IPA 音標（美式 / 英式）** | **[open-dict-data/ipa-dict](https://github.com/open-dict-data/ipa-dict)**（~800 stars） | **MIT License** | 提供純淨的 `en_US` / `en_UK` IPA 音標表，寬鬆授權且易於鍵值比對。 |
| **美式發音音素（可轉 KK / IPA）** | **[cmusphinx/cmudict](https://github.com/cmusphinx/cmudict)**（~837 stars） | **寬鬆自由使用 (Permissive / 請求註明出處)** | 卡內基美隆大學美式英語發音詞典（ARPAbet 音素），可程式化對映轉換為台灣學生熟悉的 **KK 音標** 或標準美式 IPA。 |
| **雙語例句庫（英中對照）** | **[Tatoeba](https://tatoeba.org)** 文本語料庫 | **CC BY 2.0 FR**（部分為 **CC0 1.0**） | 含大量自然英文與中文雙語句對，可篩選長度適中（8–18 字）、符合高中難度的例句。**需註明出處**；注意其**音檔採個別作者授權，不可批次混用**。 |
| **字源 / IPA / 詞素全方位補強** | **[Kaikki.org / wiktextract](https://github.com/tatuylonen/wiktextract)**（[kaikki.org](https://kaikki.org)） | **CC BY-SA** + GFDL（源自 Wiktionary） | 將英文 Wiktionary 抽取為結構化 JSONL，涵蓋 IPA、詞性（含 `prefix`、`suffix`、`root`）、字源與翻譯。可商業使用，惟**須標示來源（Attribution）且衍生修改之辭典資料表須同採 CC BY-SA（不會傳染 App 程式碼本體）**。 |

#### C. 英文「字首 / 字根 / 字尾」開源型態學資料集

1. **[MorphoLex-en](https://github.com/hugomailhot/MorphoLex-en)**
   - 收錄約 70,000 個英文單字的心理語言學型態學資料庫，包含字根頻率、衍生切分（derivational splits）與字族規模，極適合為大考中心 6,000 詞條自動比對與驗證型態拆解。
   - **授權與合規注意**：使用前須核對 repo 內之 `LICENSE.md` 條款，並依學術規範明確引用原論文（*Sánchez-Gutiérrez et al., 2018*）。
2. **[OpenEtymology](https://github.com/openetymology/OpenEtymology)**
   - 專為考試英文設計、以字源／字首／字根／字尾結構化整理的開源單字資料集，語意結構與中文考生習慣高度貼合。
   - **授權與合規注意**：採 **CC BY-SA 4.0** 授權；且該 repo 僅公開輸出書檔（`.txt` / `.pdf` / `.epub`），不含完整結構化生產資料庫，較適合作為教學拆解風格對照與人工抽檢參考，而非直接當作主資料源。
3. **[morphemes.json](https://github.com/morphemes/morphemes.github.io)**
   - 結構化 JSON 資料表，整理數千組英文 prefix / root / suffix 的英文核心釋義與例字，可直接參考並建立本 App `morphemes` 資料表的繁中種子辭典。
   - **授權與合規注意**：導入前須核實該專案 repo 的實際授權宣告與來源歸屬，避免未明授權資料直接打包進正式發佈版本。
4. **[etymology-db](https://github.com/droher/etymology-db)**
   - 萃取自 Wiktionary 的數百萬筆字源演化關係（CSV / Parquet），適合進階建構「同源字族關聯圖」。
   - **授權與合規注意**：資料源自 Wiktionary，須遵循 **CC BY-SA** 來源標示與相同方式分享條款（衍生散布資料表須維持 CC BY-SA）。

#### D. 資料著作權與授權合規摘要（極重要）
* **大考中心（CEEC）《高中英文參考詞彙表》PDF**：著作權歸財團法人大學入學考試中心基金會所有，明確規定**「僅供非營利目的使用，轉載請註明出處；若作為營利目的使用，應事前書面同意授權」**。
  * 若本 App 為**非營利 / 免費無廣告公益上架**（或個人使用）：可預載解析後的詞表並於 App「關於 / 資料來源」頁面明確標註大考中心出處。
  * 若未來規劃**營利（付費下載、內購、廣告）**：須事前向大考中心申請書面授權，或改由使用者於 App 內自行匯入官方 PDF / 自有 CSV 檔（App 本體僅打包 MIT/Apache/CC-BY 辭典與字源引擎）。
* **開源辭典授權疊加建議**：優先以 **MIT / Apache-2.0 / CMUdict** 組合（`ECDICT` + `OpenCC` + `ipa-dict` + `CMUdict`）作為零 Share-Alike 傳染風險的核心底層；若引入 `Kaikki.org / Wiktionary`（CC BY-SA）或 `Tatoeba`（CC BY 2.0 FR），須於 App 內「開源與資料來源致謝頁」完整標註來源與授權連結，並將源自 Wiktionary 的衍生資料表獨立維持 CC BY-SA 釋出合規。

### 3.5 離線發音 (Offline TTS) 與字典音檔策略

| 方案 | 實作套件 / 來源 | 授權 | 優點 | 限制與應對策略 |
| :--- | :--- | :--- | :--- | :--- |
| **本機系統離線 TTS（MVP 首選）** | Flutter：**[flutter_tts](https://pub.dev/packages/flutter_tts)**（`^4.2.x`，最新穩定版 `4.2.4`）<br>Expo：**[expo-speech](https://github.com/expo/expo)** | **MIT** | 100% 離線可用、零 App 體積膨脹、零伺服器成本。底層分別呼叫 iOS `AVSpeechSynthesizer` 與 Android `TextToSpeech`。 | `flutter_tts` 具備較細緻的 `getVoices()`（可鎖定美式 `en-US` / 英式 `en-GB`）、語速、音調與 iOS AudioSession 控制；部分舊款 Android 裝置若缺離線語音包，App 應偵測並提示使用者於系統設定下載 Google TTS 英文語音包。 |
| **線上音檔快取（v1.1 增強）** | Wiktionary 音檔 / Free Dictionary API ([meetDeveloper/freeDictionaryAPI](https://github.com/meetDeveloper/freeDictionaryAPI)) | 後端程式碼 GPL-3.0（僅遠端呼叫不傳染 App） | 真人發音自然度高；可於聯網時將學測單字發音快取至本機，離線重播。 | 需注意外部公開 API 限流風險；建議若需離線真人發音，應以建置期整理好的合法 CC 授權音檔或 CDN 快取為主。 |
| **裝置端神經語音（進階備案）** | Sherpa-ONNX + Piper / Kokoro 模型 | 開源模型各異 | iOS 與 Android 100% 一致的自然語音，完全不依賴手機系統語音包。 | 會增加數十 MB 安裝包體積，MVP 階段無須導入，列為未來選配。 |

---

## 4. 技術選型總決策：Fork vs 重建 & Flutter vs React Native (Expo)

### 4.1 決策一：「Fork 現有開源專案」vs「基於成熟框架 + 開源套件全新打造」

**明確建議：採用「全新打造（Clean Build）+ 組合 MIT/BSD 開源核心套件」，不建議 Fork 現有開源 App。**

原因如下：
1. **授權合規與未來彈性**：目前功能最完整的跨平台/行動開源記憶卡（`Anki-Android`、`TubeCards`）皆採 **GPL-3.0**，`Flashcard-Expo-V2` 採 **CC BY-NC-ND 4.0**，`drt-flashcards` 則無授權檔。全新建置並僅引用 MIT / BSD 套件，可確保 100% 乾淨的智慧財產權，無論未來免費上架、加入內購或開源釋出均無法律風險。
2. **資料結構高度客製化**：本專案的核心是「使用者自有學測單字庫」搭配「級數 (1–6) × 字首 × 字根」多對多關聯與「已學過 / 重點 / FSRS」狀態機，現有通用閃卡開源專案均以純文字正反面卡（Note/Card）設計，改造舊專案的資料層比用 `drift` 重新設計乾淨 Schema 更耗時。
3. **視覺與手感為核心賣點**：「像棉花糖的現代簡約風」仰賴統一的 Design Tokens、柔和彩色陰影與流暢微互動，從零實作設計系統反而最快速、最不留技術債。

---

### 4.2 決策二：Flutter vs React Native (Expo) 針對本專案的深度對決

| 評估維度 | **Flutter（主推薦方案 ⭐）** | **React Native / Expo（備選方案 Plan B）** | 本專案關鍵勝負點 |
| :--- | :--- | :--- | :--- |
| **棉花糖柔和美學與跨平台視覺一致性** | **極佳**。透過 **Impeller** 渲染引擎直接繪製每一像素。柔和彩色擴散陰影（`BoxShadow` 搭配半透明粉彩）、大圓角卡片、3D 翻卡、中英混排字體（`Nunito` + `Noto Sans TC`）在 iOS 與 Android 上 **100% 像素一致**。 | **良好，但 Android 陰影有坑**。iOS 原生支援柔和彩色 `shadowColor`，但 Android 原生 `elevation` 陰影偏灰黑且各廠牌表現不一，實現「棉花糖柔光彩色陰影」往往需額外引入 Skia 或 SVG 陰影套件。 | **Flutter 明顯勝出**。視覺風格是使用者明確點名的核心需求。 |
| **左右滑動物理與彈簧微互動** | **極佳**。原生 `SpringSimulation` 與 `flutter_card_swiper` (MIT) + `flutter_animate` (BSD-3-Clause) 直接跑在原生編譯引擎上，輕鬆穩跑 60/120 FPS，且拖曳百分比可直接驅動背景漸層色變與震動回饋。 | **極佳**。透過 New Architecture (Fabric/JSI) + `react-native-reanimated` + `rn-swiper-list` (MIT) 亦可達流暢 UI Thread 動畫，但手勢與動畫 worklet 除錯門檻略高。 | **Flutter 略勝**（實作心智負擔更低、翻卡與滑卡整合更自然）。 |
| **離線 SQLite 與自訂單字庫匯入** | **優秀**。`drift` (MIT) 提供編譯期 SQL 檢查、響應式 Stream 自動刷新 UI、預打包 SQLite 匯入與安全遷移，極適合學測 7,000 單的複雜篩選查詢。 | **極佳**。`expo-sqlite` + Drizzle ORM 的 TypeScript 開發體驗與熱重載速度極為出色。 | **平手**（RN/Expo DX 略甜，Flutter `drift` 強型別與效能同樣頂尖）。 |
| **FSRS 演算法與離線發音** | `fsrs` (`dart-fsrs`, MIT) + `flutter_tts` (MIT，語音列舉與控制更細緻)。 | `ts-fsrs` (MIT，社群星數最高) + `expo-speech` (MIT，API 較簡潔)。 | **平手**（Flutter 的 `flutter_tts` 在發音控制上略具優勢）。 |
| **開發體驗 (DX) 與專案維護** | Dart 強型別單一語言、單一 Widget 樹、建置雙平台套件相依衝突少；若無 Web 共用程式碼需求，開發速度極快。 | 若開發者本身已精通 React / TypeScript，或未來計畫將同一套程式碼延伸為網頁版（Next.js / Expo Web），學習成本最低。 | 視團隊背景而定：**追求極致雙平台視覺手感選 Flutter；純 TS/Web 團隊選 Expo**。 |

---

### 4.3 最終推薦技術棧總覽 (Recommended Tech Stack)

基於本專案「**高質感棉花糖極簡 UI + 流暢左右滑卡 + 100% 離線自有詞庫 + 雙平台一致體驗**」的定位，本報告正式推薦以下技術組合：

* **主推薦方案（Primary Stack）— Flutter**：
  * **Framework**：Flutter (Dart, Impeller 渲染引擎)
  * **Swipe & Animation**：`flutter_card_swiper` (MIT, v7+) + `flutter_animate` (BSD-3-Clause) + 系統 HapticFeedback
  * **Local Database**：`drift` (MIT, SQLite 響應式 ORM)
  * **SRS Engine**：`fsrs` (`open-spaced-repetition/dart-fsrs`, MIT, v2.0.1)
  * **State & Routing**：`flutter_riverpod` (MIT) + `go_router` (BSD-3-Clause)
  * **Offline Pronunciation**：`flutter_tts` (MIT, `^4.2.x` / 穩定版 `4.2.4`)
  * **ETL / 詞彙補完管線**：建置期 Python 離線腳本，以 `pdfplumber` (MIT) 解析大考中心 108/111 詞彙表三欄 PDF，串接 `ECDICT` (MIT) + `OpenCC s2twp` (Apache-2.0) 補齊台灣繁中釋義、`ipa-dict` (MIT) / `CMUdict` 補齊 IPA/KK 音標、`Tatoeba` (CC BY 2.0 FR) 補齊例句，以及 `Kaikki.org` / `MorphoLex-en` / `morphemes.json` 補齊字首與字根後打包為預載 SQLite。

* **備選方案（Plan B）— React Native (Expo)**：
  * 若實作團隊僅熟悉 TypeScript / React，可無縫對應為：Expo SDK + `expo-sqlite` + Drizzle ORM + `rn-swiper-list` (MIT) + `react-native-reanimated` (MIT) + `ts-fsrs` (MIT) + `expo-speech` (MIT) + `expo-haptics`（並需特別以 Skia / 客製陰影層補強 Android 的棉花糖柔光陰影表現）。
