# 學測英文單字 App — UX 互動與「棉花糖現代簡約風」設計系統規格書

> **文件定位**：本文件定義雙平台（iOS & Android）台灣學測英文單字 App 的視覺設計語言、色彩與排版 Token、資訊架構（IA）、核心畫面線框圖（Wireframes）、大考中心詞彙特殊格式排版規範、字卡滑動與微互動物理參數，供前端／行動端工程師直接實作。
> **設計主軸**：結合 **E4F (English4Formosa / WordBranch)** 的字首字根拆解與分類複習邏輯，融入 **「棉花糖現代簡約風（Marshmallow Modern Minimalist）」** 的低壓、蓬鬆、高觸感操作體驗。
> **對齊技術堆疊與資料來源**：主推薦架構對齊 **Flutter (Impeller)** + `flutter_card_swiper` + `flutter_animate` + `flutter_tts` + `go_router`（並附 Plan B React Native / Expo 對應）；詞庫排版全面對應使用者提供之 **大考中心《高中英文參考詞彙表（111 學年度起適用）》約 6,000 詞條（Lv.1–6）＋附錄專區**。

---

## 1. 設計趨勢研究與核心理念（Design Philosophy & Benchmarks）

高中生準備台灣學測（對應大考中心 111 學年度起適用之 1–6 級約 6,000 詞條與附錄）時，最容易因為「題海壓力」與「介面冰冷沉重」而中途放棄。我們分析了四款指標性語言學習產品的設計策略，作為本 App 的體驗基準：

| 參考標竿 | 核心 UX / 視覺亮點 | 本 App 擷取與改良策略 |
| :--- | :--- | :--- |
| **E4F (WordBranch)** | 強調「字首＋字根＋字尾」視覺拆解、字根家族聯想、「已學（綠）／待學（黃）」明確追蹤。 | **保留核心學習引擎**：將字根拆解轉化為字卡背面的「彩色棉花糖積木（Morpheme Chips）」，點擊即可直達該字根家族並開練專屬牌組，同時簡化過密資訊以降低認知負荷。 |
| **Drops** | 飽滿圓潤的膠囊按鈕（Pill Buttons）、大面積柔和色塊、像玩解謎遊戲般流暢的拖曳手勢。 | **擷取觸覺趣味性**：採用 `24px–32px` 蓬鬆大圓角與果凍彈性微互動（Squishy Press），讓單字複習手感如輕捏棉花糖般愉悅。 |
| **Mochi** | 溫潤低干擾的背景、純淨字卡層級、極速翻面與間隔重複（SRS）節奏。 | **擷取極簡專注感**：字卡複習採「全螢幕沉浸模式」，藏起底部導覽列，並提供大量留白，確保視覺焦點 100% 落在單字本身。 |
| **Duolingo** | 連續天數（Streak）、微慶祝動畫與即時正向回饋。 | **降飽和改良**：捨棄高飽和霓虹螢光色，改採**低皮質醇（Low-Cortisol）暖粉彩色票**（薄荷奶霜、草莓牛奶、奶油蛋黃、薰衣草霧紫），長時間夜間讀書不刺眼。 |

### 三大設計原則（Pillars）
1. **軟萌但不幼稚（Playful Minimalism）**：用溫暖米白畫布、柔和擴散陰影與大圓角營造「蓬鬆（Pillowy）」質感，同時維持現代極簡的版面秩序與俐落排版，符合高中生與大學生審美。
2. **一拇指極速心流（Thumb-First Swipe Flow）**：90% 的複習動作（翻面、左滑不會、右滑學會、復原、收藏重點）皆可在單手拇指舒適區內完成，並輔以精準的觸覺震動（Haptics）。
3. **色彩即語意且符合無障礙（Accessible Pastel Semantics）**：粉彩色只用於「容器底色、徽章與漸層暈染」，文字與關鍵圖示強制搭配對應深階色，**全系統嚴格通過 WCAG 2.1 AA（對比度 ≥ 4.5:1）檢核**。

---

## 2.「棉花糖現代簡約風」設計系統（Marshmallow Design System）

### 2.1 色彩系統與無障礙對比驗證（Color Tokens）

本系統拒絕生硬的純黑（`#000000`）與冷灰，全系列中性色皆混入極微量暖可可底韻。提供 **Light（預設：棉花糖晨光 Marshmallow Day）** 與 **Dark（選用：烤棉花糖可可夜 Toasted Marshmallow / Cocoa Night）** 雙主題。

#### A. 基礎畫布、表層與文字（Neutrals & Ink）

| Token 名稱 | Light：棉花糖晨光 | Dark：烤棉花糖可可夜 | 實測對比度 (Light / Dark) | 用途說明 |
| :--- | :--- | :--- | :--- | :--- |
| `bg.canvas` | `#FCF9F5` (暖棉花糖米白) | `#1A1514` (深焙可可底) | Base Canvas | App 主畫布底色，降低長時間閱讀眩光 |
| `bg.surface` | `#FFFFFF` (雲朵純白) | `#26201E` (烤棉花糖表層) | Card Surface | 主字卡、Bento 區塊卡片表層 |
| `bg.surfaceSecondary` | `#F5EFE8` (香草牛奶) | `#322A27` (濃縮咖啡凹槽) | Recessed | 搜尋欄、進度條底軌、分段切換底槽 |
| `bg.surfaceElevated` | `#FFFDFB` (微溫糖霜) | `#3B322E` (可可奶泡) | Elevated | Bottom Sheet、懸浮底部導覽膠囊 |
| `border.subtle` | `#EAE1D8` (燕麥奶線) | `#473D39` (淡松露線) | UI Border | 輕量分隔線、次要卡片微描邊（1px） |
| `border.strong` | `#D9CCC0` (餅乾邊線) | `#5C4F4A` (焦糖可可線) | Focus / Active | 輸入框聚焦、未選中按鈕邊框 |
| `text.primary` | `#2D2624` (溫潤可可黑) | `#F7EFEA` (烤棉花糖白) | **14.85:1 / 14.14:1** (AAA) | 英文主單字、標題、主要中文釋義 |
| `text.secondary` | `#665B56` (烤杏仁灰褐) | `#C9BCB5` (杏仁奶灰) | **6.57:1 / 8.67:1** (AA/AAA) | 例句中文翻譯、副標題、說明文字 |
| `text.tertiary` | `#756862` (拿鐵奶泡灰) | `#A3948D` (柔和香草灰) | **5.37:1 / 5.49:1** (AA) | 音標、詞性輔助、次要時間戳記 |

#### B. 語意粉彩與互動主色（Semantic Pastel Accents）

| 語意角色 | Token 群組 | Light Token (`bg` / `surface` / `accent` / `text`) | Dark Token (`bg` / `surface` / `accent` / `text`) | Text on `bg` 對比度 (L / D) | 應用場景 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **學會 / 已掌握** (薄荷奶霜 Mint Cream) | `semantic.known` | `#E3F7EE` / `#A8E6CF` / `#4EB88E` / `#1B6B4D` | `#1E332B` / `#2B4D40` / `#7CD9B4` / `#AEEBD1` | **5.77:1 / 9.98:1** (AA/AAA) | 右滑暈染、學會印章、已學過狀態標籤、達標進度環 |
| **不會 / 再複習** (草莓牛奶 Strawberry Milk) | `semantic.unknown` | `#FDEBF0` / `#FFB7C5` / `#F07590` / `#A82848` | `#3A2229` / `#542F3A` / `#F794AA` / `#FFC2D0` | **5.98:1 / 9.63:1** (AA/AAA) | 左滑暈染、再複習印章、未掌握提醒、錯誤提示 |
| **重點 / 收藏** (奶油蛋黃 Buttercream) | `semantic.star` | `#FFF6DA` / `#FFE082` / `#E8A825` / `#855600` | `#382E1C` / `#524326` / `#F7CF65` / `#FFE7A3` | **5.84:1 / 10.92:1** (AA/AAA) | 重點星號（★）、連續天數（Streak）、重點牌組入口 |
| **品牌主按鈕 / 聚焦** (柔薰衣草 Lavender Primary) | `brand.primary` | Fill `#6E58B8` + Text `#FFFFFF` (或粉彩次按鈕 `#F2EEFE` + `#563D9E`) | Fill `#C3B2F7` + Text `#1A1514` (或 `#2D2640` + `#DFD5FC`) | **5.60:1 / 9.50:1** (AA/AAA) | 「開始複習」主 CTA、選中 Tab、進度主色 |
| **字首 Prefix** (薰衣草霧紫 Lavender Mist) | `morpheme.prefix` | `#F2EEFE` / `#D8CCF8` / `#8F75DF` / `#563D9E` | `#2D2640` / `#42385E` / `#C3B2F7` / `#DFD5FC` | **7.21:1 / 10.30:1** (AAA) | 字首積木（如 `pre-`, `re-`, `in-`） |
| **字根 Root** (晴空粉藍 Sky Pastel) | `morpheme.root` | `#E8F6FE` / `#BBE3FA` / `#4FA3D9` / `#1A5F8A` | `#1E303D` / `#2B4659` / `#8FD0F5` / `#C4E7FC` | **6.25:1 / 10.47:1** (AA/AAA) | 字根積木（如 `spect`, `dict`, `port`） |
| **字尾 Suffix** (蜜桃奶霜 Soft Peach) | `morpheme.suffix` | `#FFF0E6` / `#FFD6BA` / `#E88D5A` / `#9E471C` | `#3B2920` / `#543A2C` / `#F7B68E` / `#FFD9C2` | **5.59:1 / 10.47:1** (AA/AAA) | 字尾積木（如 `-tion`, `-able`, `-ous`） |

> **滑動印章（Swipe Stamp）高對比特別規範**：當字卡拖曳時浮現於字卡上方的實心粉彩印章，採用 `surface` 作為印章底色搭配特調深字色，確保動態閱讀清晰：
> - Light「學會 ✓」：`bg #A8E6CF` / `text #14533B`（**6.39:1**）；Dark：`bg #7CD9B4` / `text #102920`（**9.15:1**）
> - Light「再複習 ↺」：`bg #FFB7C5` / `text #8A1C38`（**5.57:1**）；Dark：`bg #F794AA` / `text #38121B`（**7.69:1**）

#### C. 學測級數徽章色階（GSAT Level 1–6 Pastel Candy Scale）

以柔和的彩虹糖粉彩色階自然區分難度，讓學生一眼辨識單字級數：

| 學測級數 | 定位 | 粉彩主題 | Light (`bg` / `text`) | Dark (`bg` / `text`) |
| :--- | :--- | :--- | :--- | :--- |
| **Level 1** | 基礎核心 | 薄荷奶霜 Mint | `#E3F7EE` / `#1B6B4D` | `#1E332B` / `#AEEBD1` |
| **Level 2** | 基礎必備 | 晴空粉藍 Sky | `#E8F6FE` / `#1A5F8A` | `#1E303D` / `#C4E7FC` |
| **Level 3** | 學測中階 | 奶油蛋黃 Butter | `#FFF6DA` / `#855600` | `#382E1C` / `#FFE7A3` |
| **Level 4** | 學測主力 | 蜜桃奶霜 Peach | `#FFF0E6` / `#9E471C` | `#3B2920` / `#FFD9C2` |
| **Level 5** | 頂標進階 | 草莓牛奶 Strawberry | `#FDEBF0` / `#A82848` | `#3A2229` / `#FFC2D0` |
| **Level 6** | 進階挑戰 | 薰衣草紫 Lavender | `#F2EEFE` / `#563D9E` | `#2D2640` / `#DFD5FC` |

---

### 2.2 形狀、間距與陰影規範（Shape, Spacing & Elevation）

#### 圓角規範（Pillowy Radii）
- `radius.flashcard`: **`32px`**（主滑動字卡，呈現蓬鬆枕頭輪廓）
- `radius.sheet`: **`32px`**（底部彈出抽屜頂部圓角）
- `radius.card`: **`24px`**（首頁 Bento 卡片、級數卡片、字根家族標頭卡）
- `radius.item`: **`18px`**（單字列表項目卡片、搜尋框）
- `radius.morpheme`: **`14px`**（字首／字根／字尾積木標籤，視覺如小塊軟糖）
- `radius.pill`: **`9999px`**（主 CTA 按鈕、狀態膠囊、底部懸浮導覽列）

#### 間距系統（4pt Grid + Generous Whitespace）
- 基礎倍數：`4 / 8 / 12 / 16 / 20 / 24 / 32 / 40px`
- 頁面水平留白（Screen Gutter）：**`20px`**
- 卡片內距（Card Padding）：一般卡片 **`20px`**、主字卡 **`28px`**（確保單字周圍有寬裕呼吸空間）
- 卡片垂直間距（Card Gap）：**`14px–16px`**
- 觸控最小熱區（Touch Target）：所有可點擊元件（含星號、發音鈕、積木）至少 **`44×44 pt` (iOS) / `48×48 dp` (Android)**

#### 擴散軟陰影（Soft Colored Diffuse Shadows — 嚴禁黑灰硬陰影）
棉花糖風格的關鍵在於「光感漂浮」而非髒黑陰影。Light 模式一律使用**暖可可底色**或**主題粉彩**的低透明度大模糊擴散陰影；Dark 模式則搭配 `1px` 頂部微亮內描邊（Top Rim Highlight）建立層次：

| 層級 Token | Light 模式陰影規格 | Dark 模式陰影與微光規格 | 適用元件 |
| :--- | :--- | :--- | :--- |
| `shadow.card` | `0 8px 24px -4px rgba(92, 68, 56, 0.07)` + `0 2px 6px rgba(92, 68, 56, 0.04)` | `0 8px 24px rgba(10, 7, 6, 0.45)` + `1px solid rgba(255, 245, 238, 0.06)` | 首頁 Bento 卡片、單字列 |
| `shadow.flashcard` | `0 16px 40px -8px rgba(92, 68, 56, 0.11)` + `0 4px 12px rgba(92, 68, 56, 0.05)` | `0 18px 44px rgba(8, 5, 4, 0.60)` + `1px solid rgba(255, 245, 238, 0.08)` | 浮在最上層的主滑動字卡 |
| `shadow.ctaGlow` | `0 10px 24px -4px rgba(110, 88, 184, 0.28)` | `0 10px 26px -4px rgba(195, 178, 247, 0.22)` | 主 CTA 膠囊按鈕（如「開始複習」） |
| `shadow.navFloat` | `0 12px 32px -4px rgba(92, 68, 56, 0.12)` + Backdrop Blur `16px` | `0 12px 32px rgba(0, 0, 0, 0.55)` + Backdrop Blur `16px` | 底部懸浮膠囊導覽列 |

---

### 2.3 字體搭配與字級階梯（Typography Pairing）

針對「英文主字 × 國際音標/KK音標 × 繁體中文釋義」混排情境，挑選筆畫末梢微圓、親和力高且開源免費商用的字體組合：

- **英文單字、字首字根與數字（Latin Display & UI）**：**`Nunito`**（首選，圓潤友善且極具棉花糖氣質；若團隊偏好更俐落的現代幾何感，可替換為 **`Plus Jakarta Sans`**）。
- **繁體中文釋義、例句與介面標籤（Traditional Chinese）**：**`Noto Sans TC`**（Google Fonts 思源黑體繁體，與 Nunito 的字重比例搭配極佳；iOS 可降級至 PingFang TC）。
- **音標專用（IPA / KK Phonetics）**：**`Charis SIL`** 或系統支援完整 Unicode IPA 區塊之無襯線字體（避免 `ˈ`, `ɪ`, `æ`, `ʃ`, `θ`, `ə`, `ŋ` 在特定 Android 機型出現缺字或字高不齊）。

| Type Token | 字體家族 | 字級 / 行高 | 字重 | 字距 | 應用位置 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `display.word` | Nunito | `36px / 44px` | `800 (ExtraBold)` | `-0.4px` | 字卡正面主單字（長單字 > 13 字母自動縮放至 `28px`） |
| `display.morpheme` | Nunito | `28px / 36px` | `800 (ExtraBold)` | `-0.2px` | 字首／字根家族頁大標（如 `spect`） |
| `title.screen` | Noto Sans TC | `24px / 32px` | `700 (Bold)` | `0px` | 頁面主標題 |
| `title.section` | Noto Sans TC | `18px / 26px` | `700 (Bold)` | `0px` | 區塊標題、字卡背面主中文釋義 |
| `body.wordRow` | Nunito | `18px / 24px` | `700 (Bold)` | `0px` | 單字庫列表英文單字 |
| `body.exampleEn` | Nunito | `15px / 23px` | `600 (SemiBold)` | `0px` | 字卡背面英文例句 |
| `body.regular` | Noto Sans TC | `15px / 23px` | `400 (Regular)` | `0.2px` | 例句中譯、字根聯想解說、設定說明 |
| `label.phonetic` | Charis SIL / System | `15px / 20px` | `400 (Regular)` | `0.3px` | KK / IPA 音標（搭配 `text.tertiary`） |
| `label.chip` | Nunito + Noto Sans TC | `13px / 18px` | `700 (Bold)` | `0.2px` | 級數徽章、字首字根積木、狀態標籤 |
| `caption.meta` | Noto Sans TC | `12px / 16px` | `500 (Medium)` | `0.2px` | 統計數字輔助標註、操作提示微文案 |

---

## 3. 資訊架構與使用者旅程（Screen Map & IA）

### 3.1 導覽架構原則
- **三主分頁（Floating Pill Bottom Nav）**：**今日首頁（Home）**、**單字庫（Library）**、**進度與設定（Stats）**。導覽列採懸浮膠囊式設計（距底 `16px + SafeArea`），減少壓迫感。
- **全螢幕沉浸層（Modal / Full-Screen Routes）**：**字卡滑動複習頁（Swipe Review）** 與 **字首／字根家族詳情頁（Morpheme Family）** 皆以全螢幕獨立推入（Push / Modal），確保複習與拆解探索不受底部導覽干擾。

### 3.2 核心使用者流程圖（Mermaid User Flow）

```mermaid
flowchart TD
    Home["🏠 首頁儀表板 (Home Dashboard)<br/>每日目標 / 連續天數 / 快速續讀 / 級數進度環"]
    Library["📚 單字庫與分類探索 (Word Library)<br/>級數 Lv.1-6 / 字首 / 字根 / 附錄專區 / 狀態篩選 / 搜尋"]
    Settings["⚙️ 進度與設定 (Progress & Settings)<br/>學習統計 / 滑動方向自訂 / 自訂單字庫匯入 / 授權聲明"]

    Swipe["🃏 字卡滑動複習 (Flashcard Swipe Review)<br/>正面發音與複合變體 ⇄ 翻面看拆解與分詞性例句<br/>右滑:學會 / 左滑:不會 / 復原 / 重點★"]
    Morpheme["🧩 字首／字根家族詳情 (Morpheme Detail)<br/>語源核心意義 + 該家族所有學測單字"]
    Appendix["🗂️ 附錄主題專區 (Appendix Detail)<br/>國家洲名 / 星期月份 / 數字 / 海洋 / 宗教 / 詞類"]
    Summary["🎉 本輪複習結算 (Session Complete)<br/>掌握率摘要 + 一鍵重練不會的字"]
    Import["📥 匯入／更新自訂單字庫 (Import Wizard)<br/>CSV/JSON 預覽與無損合併進度"]

    Home -->|"快速續讀 / 開始今日牌組"| Swipe
    Home -->|"點擊 重點 / 未學 / 任一級數環"| Library
    Home -->|"點擊 級數快速練習"| Swipe

    Library -->|"開始複習篩選清單"| Swipe
    Library -->|"點擊某字首 (pre-) 或字根 (spect)"| Morpheme
    Library -->|"點擊附錄主題卡片"| Appendix
    Library -->|"點擊單字直接看卡"| Swipe

    Swipe -->|"點擊字卡背面任一字首／字根積木"| Morpheme
    Morpheme -->|"一鍵「練習此字根家族」"| Swipe
    Appendix -->|"一鍵「練習此附錄主題」"| Swipe
    Swipe -->|"完成本輪牌組"| Summary
    Summary -->|"重練本輪不會單字"| Swipe
    Summary -->|"返回"| Home

    Settings -->|"匯入 / 更新單字檔"| Import
    Import -->|"匯入完成"| Library
```

---

## 4. 核心畫面設計與線框規格（Detailed Screen Specs）

### 4.1 首頁儀表板（Home / Dashboard）

**設計目標**：打開 App 三秒內就知道「今天還差幾個字達標」，並且**一鍵進入複習**，減少選擇障礙。

```text
+------------------------------------------+
|  早安，準備衝學測 ✨          [ 🔥 7 天 ]  |  <- 奶油黃膠囊 Streak Pill
+------------------------------------------+
|  ╭────────────────────────────────────╮  |
|  │  今日目標進度          [ 18 / 30 ] │  |  <- 雲朵白 Hero 卡 (radius: 24)
|  │  (  60%  )   還差 12 字達成今日目標 │  |     左側薄荷進度環 + 溫暖鼓勵微文案
|  │                                    │  |
|  │  [   ▶ 繼續複習今日牌組 (剩12字)   ] │  |  <- 薰衣草主 CTA 膠囊 (shadow.ctaGlow)
|  ╰────────────────────────────────────╯  |
|                                          |
|  快速複習入口                              |
|  ╭────────────────╮  ╭────────────────╮  |
|  │ ★ 重點單字      │  │ ↺ 未學與待加強  │  |  <- 2欄粉彩微底色 Bento 卡片
|  │   42 字待複習   │  │   128 字       │  |     (左:奶油黃底 / 右:草莓奶底)
|  ╰────────────────╯  ╰────────────────╯  |
|                                          |
|  學測級數進度                    看全部 > |
|  ╭─────────╮ ╭─────────╮ ╭─────────╮     |
|  │  Lv.1   │ │  Lv.2   │ │  Lv.3   │     |  <- 3x2 迷你級數圓環網格
|  │  (92%)  │ │  (78%)  │ │  (54%)  │     |     各使用對應糖果粉彩色環
|  ╰─────────╯ ╰─────────╯ ╰─────────╯     |
|  ╭─────────╮ ╭─────────╮ ╭─────────╮     |
|  │  Lv.4 ★ │ │  Lv.5   │ │  Lv.6   │     |  <- Lv.4 標註「學測主力」小點
|  │  (31%)  │ │  (12%)  │ │  ( 4%)  │     |
|  ╰─────────╯ ╰─────────╯ ╰─────────╯     |
|                                          |
|      ╭────────────────────────────╮      |
|      │  [🏠首頁]   📚單字庫   ⚙️進度 │      |  <- 懸浮半透明毛玻璃膠囊導覽
|      ╰────────────────────────────╯      |
+------------------------------------------+
```

- **互動細節**：
  - 點擊「繼續複習今日牌組」直接載入上次中斷的進度或當日 SRS 到期清單（Quick Resume）。
  - 點擊任一級數圓環卡片：短按直接進入該級數的字卡複習，卡片右上角小圖示可切換進入該級數的清單檢視。
  - 若尚未匯入或剛更新單字庫，首頁頂部會顯示柔和的薰衣草提示橫幅引導確認字庫狀態。

---

### 4.2 字卡滑動複習頁（Flashcard Swipe Review — 核心體驗）

**設計目標**：創造全 App 最迷人的觸覺與視覺心流。預設 **右滑＝學會（已掌握）**、**左滑＝不會（再複習）**（可於設定反轉），搭配即時色光暈染、漸進式印章、單指點擊翻面與一鍵收藏重點。

#### A. 字卡正面（Front Face）與背面（Back Face）結構線框

```text
         [ 字卡正面：專注測驗回想 ]                      [ 字卡背面：字根拆解＋例句 ]
+------------------------------------------+   +------------------------------------------+
|  ✕   [ ━━━━━░░░░░ 12/30 ]    ↺復原   ☆   |   |  ✕   [ ━━━━━░░░░░ 12/30 ]    ↺復原   ★   |
+------------------------------------------+   +------------------------------------------+
|                                          |   |                                          |
|   ╭──────────────────────────────────╮   |   |   ╭──────────────────────────────────╮   |
|   │  [ Lv.4 ]              ( 待加強 ) │   |   |   │  [ Lv.4 ]          🔊   [ ★ 重點 ] │   |
|   │                                  │   |   |   │  inspect  v.  /ɪnˈspɛkt/         │   |
|   │                                  │   |   |   │  ──────────────────────────────  │   |
|   │             inspect              │   |   |   │  🧩 字首字根拆解 (點擊看家族)      │   |
|   │                                  │   |   |   │  [ in- 往內 ] + [ spect 看 ]      │   |
|   │         v.  /ɪnˈspɛkt/           │   |   |   │   ╰薰衣草紫╯     ╰晴空粉藍╯        │   |
|   │                                  │   |   |   │                                  │   |
|   │          (  🔊 聆聽發音  )        │   |   |   │  v. 檢查；視察；審視               │   |
|   │                                  │   |   |   │                                  │   |
|   │                                  │   |   |   │  ╭────────────────────────────╮  │   |
|   │                                  │   |   |   │  │ The officer will inspect   │  │   |
|   │     [ 提示：顯示字根積木 ▾ ]       │   |   |   │  │ your passport at the gate. │  │   |
|   │         輕點字卡翻面              │   |   |   │  │ 官員會在登機門檢查你的護照。 │  │   |
|   ╰──────────────────────────────────╯   |   |   │  ╰────────────────────────────╯  │   |
|      ╰────────────────────────────╯      |   |   │  💡 聯想：往裡面看 → 仔細檢查      │   |
|         ╰──────────────────────╯         |   |   ╰──────────────────────────────────╯   |
|                                          |   |                                          |
|    ( ✕ 不會 )                ( ✓ 學會 )  |   |    ( ✕ 不會 )                ( ✓ 學會 )  |
+------------------------------------------+   +------------------------------------------+
```

#### B. 左右滑動動態回饋（Progressive Swipe Feedback）

```text
       ← 向左滑動（不會 / 再複習）                         向右滑動（學會 / 已掌握） →
   ╭──────────────────────────────────╮             ╭──────────────────────────────────╮
   │ \ 草莓牛奶漸層覆蓋   [ ↺ 再複習 ] │             │ [ ✓ 學會 ]    薄荷奶霜漸層覆蓋 / │
   │  \  (#FDEBF0, α: 0→0.85)         │             │        (#E3F7EE, α: 0→0.85)   /  │
   │   \   卡片逆時針微傾 (0° → -12°)  │             │  卡片順時針微傾 (0° → +12°)  /   │
   ╰──────────────────────────────────╯             ╰──────────────────────────────────╯
     觸及門檻時：觸發微震動 + 印章放大鎖定             觸及門檻時：觸發微震動 + 印章放大鎖定
```

#### C. 關鍵元件與互動規則
1. **三層立體牌堆（Card Stack Depth）**：畫面上同時渲染最多 3 張卡，減少視覺突兀感：
   - 第 1 張（Active）：`scale: 1.00`, `translateY: 0px`, `opacity: 1.0`
   - 第 2 張（Next）：`scale: 0.94`, `translateY: 14px`, `opacity: 0.85`（隨第 1 張拖曳進度 `0→1` 線性過渡至 `scale: 1.00`, `translateY: 0px`）
   - 第 3 張（Back）：`scale: 0.88`, `translateY: 26px`, `opacity: 0.55`
2. **輕點翻面（Tap-to-Flip）**：點擊字卡空白區域觸發 3D Y 軸翻轉；點擊「發音鈕」、「星號」或「字首字根積木」時**阻斷事件冒泡（Stop Propagation）**，不會誤翻字卡。
3. **正面漸進提示（Optional Morpheme Hint）**：正面底部提供輕量膠囊「提示：顯示字根積木」，點擊後不翻面、直接在正面展開無中文解釋的結構（如 `in-` + `spect`），幫助學生先用 E4F 邏輯推敲字義再翻面驗證。
4. **字卡背面字首字根積木（Visual Morpheme Chips）**：
   - 字首採**薰衣草霧紫**、字根採**晴空粉藍**、字尾採**蜜桃奶霜**，每個積木顯示「詞素＋簡短核心字義」（例如 `in- 往內`、`spect 看`）。
   - **點擊任一積木**：彈出半屏預覽 Bottom Sheet 顯示該字根同家族 3–5 個高頻學測字，並附「查看完整字根家族 →」按鈕，可無縫跳轉而不遺失當前牌組進度。
5. **一鍵收藏重點（Star / 重點）**：右上角與字卡內皆可點擊切換 `☆ → ★`（奶油蛋黃彈跳動畫＋輕微震動），即使已滑過仍可按「復原」補標。
6. **復原按鈕（Undo）**：支援至少連續復原最近 10 張滑動紀錄，被復原的卡片以柔和彈簧軌跡從原飛出方向滑回牌堆頂端，並還原狀態計數。
7. **無障礙底部按鈕（Tap Fallback）**：底部左右兩顆大圓角粉彩按鈕（`✕ 不會` 草莓粉 / `✓ 學會` 薄荷綠）與滑動手勢等價，點擊後觸發與手勢相同的飛出動畫，兼顧單手拇指操作與動作障礙使用者。
8. **單字無字根資料時的優雅降級（Graceful Degradation）**：若基礎單字（如 Lv.1 的 `apple`、`dog`）或附錄詞條沒有字首字根拆解欄位，背面將自動隱藏積木區塊並適度置中釋義與例句，維持極簡美感不留空白醜洞。

#### D. 大考中心複合詞頭與多詞性排版規則（CEEC Compound Headwords & Multi-POS Layout）

因應使用者提供之 **大考中心 111 學年度《高中英文參考詞彙表》** 特有詞條格式，字卡與列表不可直接硬印原始長字串（如 `chairperson/chair/chairman/chairwoman` 或 `they (them, their, theirs, themselves)`），須採用「主詞頭聚焦＋副變體膠囊分層」排版規則：

```text
   ╭──────────────────────────────────╮       ╭──────────────────────────────────╮
   │  [ Lv.3 ]                        │       │  [ Lv.1 ]                        │
   │                                  │       │                                  │
   │           advertise              │       │               he                 │
   │     [ + -ment (n.) ] [ = ad ]    │       │  [ him · his · himself ]         │
   │     [ v. ]  [ (n.) ]             │       │           [ pron. ]              │
   │         /ˈædvɚˌtaɪz/             │       │            /hiː/                 │
   │         ( 🔊 聆聽發音 )           │       │         ( 🔊 聆聽發音 )           │
   ╰──────────────────────────────────╯       ╰──────────────────────────────────╯
     範例一：括號衍生名詞＋斜線口語變體             範例二：代名詞變化群組
     (原始：advertise(ment)/ad v./(n.))          (原始：he (him, his, himself) pron.)
```

| 大考中心原始詞條類型 | 實例 | 字卡正面（Front）視覺規則 | 字卡背面（Back）與發音規則 |
| :--- | :--- | :--- | :--- |
| **括號衍生名詞** | `agree(ment) v./(n.)`<br>`argue(argument) v./(n.)`<br>`capital(ism) n.` | 主詞頭大字顯示基礎字（`agree`），下方顯示柔和香草膠囊 `[ + -ment → agreement ]`（或完整展開 `[ argument ]`）；詞性列主詞性實底 `[ v. ]`、括號衍生詞性以 `1px dashed` 虛線膠囊 `[ (n.) ]` 區隔。 | 背面依詞性分段條列釋義（先列 `v.`，再列 `n. agreement`），且點擊副膠囊可直接朗讀衍生詞發音。 |
| **斜線並列變體** | `airplane/plane n.`<br>`chairperson/chair/chairman/chairwoman n.`<br>`O.K./OK/okay` | 預設取首項作主詞頭（如 `chairperson`；特例如 `O.K./OK/okay` 依資料層規範取最標準拼法 `okay` 以利發音與查詢），其餘變體收斂為水平 `Wrap` 小膠囊（`[ chair ] [ chairman ] [ chairwoman ]`），最多顯示 2 行，避免 375px 螢幕撐爆。 | 支援點擊任一變體膠囊個別觸發 `flutter_tts` 發音；搜尋時輸入任一變體皆可命中該卡。 |
| **複數括號** | `chopstick(s) n.`<br>`saving(s) n.` | 行內保留原貌 `chopstick(s)`，其中 `(s)` 套用 `text.tertiary` 淡階色（略降對比但仍達 AA），視覺聚焦字幹又不遺漏常考複數提示。 | 預設以常考複數或主形式朗讀（依資料層 `tts_text` 欄位），背面加註「常作複數」微標籤。 |
| **代名詞變化群** | `he (him, his, himself) pron.`<br>`they (them, their, theirs, themselves) pron.` | 主格大字顯示（`he` / `they`），格位變化以「受格 · 所有格 · 反身代名詞」圓角藥丸組橫向排列，方便快速掃視。 | 背面提供精簡「格位小表」（主/受/所有/所有代名詞/反身），取代空白字根區塊。 |
| **重音與特殊符號** | `café/cafe`、`fiancé/fiance`、`o’clock` | 採用支援完整 Latin Extended-A 的 `Nunito` 字形，保留法語重音符號 `é` 為主詞頭，無重音美式拼法收於副變體膠囊；搜尋框自動進行去重音比對（輸入 `cafe` 可查到 `café`）。 | 統一處理彎引號 `’` 與直引號 `'` 正規化，避免 TTS 朗讀異常停頓。 |
| **多詞性標籤** | `prep./conj./adv.`<br>`adj./adv./n./v.` | 正面最多顯示 4 枚微型詞性膠囊（`Wrap` 置中，間距 `6px`），字級 `12px`，不與音標擠壓成同一行。 | 背面按「詞性膠囊標題＋中文釋義」分區排版，每個詞性附 1 條代表釋義，保持視覺整潔。 |

---

### 4.3 單字庫與分類探索頁（Word Library & Taxonomy Explorer）

**設計目標**：支援使用者快速依據 **學測級數（Level 1–6，約 6,000 詞條）**、**字首（Prefixes）**、**字根（Roots）**、**大考中心附錄（Appendix）** 與 **學習狀態（全部／未學／學習中／已學過／重點）** 交叉篩選（與資料庫 `user_word_progress.status` 五態 1:1 對齊），並能隨時把當前篩選結果「一鍵轉成滑動字卡牌組」。

```text
+------------------------------------------+
|  單字庫                         [ 匯入 ]  |
|  ╭────────────────────────────────────╮  |
|  │ 🔍 搜尋英文、變體(ad)、中文或字根   │  |  <- 香草牛奶圓角搜尋欄 (支援去重音)
|  ╰────────────────────────────────────╯  |
|                                          |
|  ╭────────────────────────────────────╮  |
|  │ [ 級數 ]   字首     字根     附錄  │  |  <- 4段式棉花糖膠囊切換器
|  ╰────────────────────────────────────╯  |
|                                          |
| (全部) (未學) (學習中) (已學過) (★重點) > |  <- 可水平滑動 5 態篩選膠囊 (對齊 DB)
|                                          |
|  ── 級數快選 ──────────────────────────  |
|  [全部] [Lv.1] [Lv.2] [Lv.3] [Lv.4★] ... |
|                                          |
|  ╭────────────────────────────────────╮  |
|  │ advertise (+ment/ad)     [Lv.3] ☆ │  |  <- 複合詞頭列表列 (副變體淡色縮排)
|  │ v. 登廣告；(n.) 廣告       🔊 ●已學 │  |     長變體自動顯示「+3 變體」不爆版
|  ╰────────────────────────────────────╯  |
|  ╭────────────────────────────────────╮  |
|  │ inspect  v.              [Lv.4] ☆ │  |  <- 單字卡片列 (radius: 18)
|  │ 檢查；視察  [in-][spect]   🔊 ●已學 │  |     左側微狀態點 + 迷你積木標
|  ╰────────────────────────────────────╯  |
|  ╭────────────────────────────────────╮  |
|  │ perspective  n.          [Lv.5] ★ │  |
|  │ 觀點；透視  [per-][spect]  🔊 ○未學 │  |
|  ╰────────────────────────────────────╯  |
|                                          |
|     ╭────────────────────────────────╮   |
|     │  ▶ 滑動複習此篩選清單 (48 字)   │   |  <- 懸浮吸底 CTA 膠囊
|     ╰────────────────────────────────╯   |
+------------------------------------------+
```

- **單字列複合詞頭防爆版規則**：列表列右側保留固定寬度區給 `[Lv.X]` 與 `★`；當詞條具多項變體（如 `chairperson/chair/chairman/chairwoman`）時，第一行僅顯示 `chairperson` + 淡階色精簡副標 `(+3 變體)`，確保在 375px 小螢幕維持清晰兩行高度。
- **切換至「字首」或「字根」分頁時的版面**：
  - 呈現 2 欄式「棉花糖詞素卡片網格（Morpheme Grid）」，依學測出現頻率或字母 A–Z 排序。
  - 每張詞素卡片顯示：詞素名稱（如 `spect`）、核心中文意義（`看、觀察`）、收錄學測單字數（`14 字`）、以及一條迷你薄荷進度條（`已學會 5/14`）。點擊即進入 **4.4 字首／字根家族詳情頁**。
- **切換至「附錄（Appendix）」分頁時的版面（大考中心附錄專區）**：
  - 專為大考中心詞彙表末尾附錄設計，以 **2 欄柔和粉彩主題圖卡網格** 呈現完整的 **9 大分類**（與資料庫 `appendix_category` 一一對應），每張卡片帶專屬圖示、詞條數與掌握度進度條：
    - `🔢 數字與序數`（`numbers`）｜`📆 星期`（`weekdays`）｜`📅 月份`（`months`）
    - `🌸 四季`（`seasons`）｜`🌍 國家與地區`（`countries_regions`）｜`🗺️ 七大洲名`（`continents`）
    - `🌊 海洋與地理`（`oceans`）｜`⛪ 宗教與文化`（`religions`）｜`🏷️ 詞類縮寫表`（`pos_terms`）
  - 點擊任一附錄主題卡片進入 **附錄主題清單頁**，採「速查雙欄卡片（英文＋發音＋中譯）」呈現，底部同樣提供 **「▶ 用字卡滑動複習此附錄主題」** 膠囊 CTA，讓考前拼字複習（例如星期三 `Wednesday`、二月 `February`、國家形容詞）一氣呵成。

---

### 4.4 字首／字根家族詳情頁（Prefix & Root Family Detail）

**設計目標**：致敬 E4F 最受歡迎的「字根家族森林」概念，以極簡棉花糖視覺呈現「一記多字」的邏輯連結，並提供專屬牌組即時開練。

```text
+------------------------------------------+
|  ← 返回                       [ 晴空字根 ]|
+------------------------------------------+
|  ╭────────────────────────────────────╮  |
|  │  [ ROOT 字根 ]   Latin: specere    │  |  <- 晴空粉藍淡底大圓角標頭卡
|  │                                    │  |     (字首頁則自動換為薰衣草霧紫底)
|  │  spect / spic                      │  |
|  │  核心意義：看、觀察 (to look)        │  |
|  │                                    │  |
|  │  家族掌握度  ━━━━░░░░░░  4 / 12 字  │  |
|  ╰────────────────────────────────────╯  |
|                                          |
|  學測收錄衍生字 (12)      [ 依級數排序 ▾ ] |
|                                          |
|  ╭────────────────────────────────────╮  |
|  │ [in-] + [spect]           [Lv.4] ☆ │  |  <- 視覺高亮拆解列
|  │ 往內   +  看  →  inspect (v.)       │  |     一眼看出字義推導公式
|  │ 檢查；視察                 ● 已學過 │  |
|  ╰────────────────────────────────────╯  |
|  ╭────────────────────────────────────╮  |
|  │ [re-] + [spect]           [Lv.2] ★ │  |
|  │ 回頭   +  看  →  respect (v./n.)    │  |
|  │ 尊敬；方面                 ● 已學過 │  |
|  ╰────────────────────────────────────╯  |
|  ╭────────────────────────────────────╮  |
|  │ [per-] + [spect] + [-ive] [Lv.5] ★ │  |
|  │ 穿透   +  看     + 名詞  → perspective│
|  │ 觀點；透視法               ○ 未學   │  |
|  ╰────────────────────────────────────╯  |
|                                          |
|  ╭────────────────────────────────────╮  |
|  │  🃏 用字卡練習這個字根家族 (12 字)  │  |  <- 吸底主 CTA 膠囊
|  ╰────────────────────────────────────╯  |
+------------------------------------------+
```

- **互動亮點**：
  - 列表內每一列皆可點擊直接展開該字完整字卡，或點擊星號快速加入「重點」。
  - 底部「用字卡練習這個字根家族」可長按或透過右側篩選切換「練習全部 12 字」或「只練尚未學會的 8 字」。

---

### 4.5 學習進度與設定頁（Progress & Settings）

**設計目標**：提供有成就感的溫柔數據儀表板，並把「自訂單字庫匯入／更新」與「手勢個人化」做得直覺零門檻。

```text
+------------------------------------------+
|  進度與設定                               |
+------------------------------------------+
|  ╭────────────────────────────────────╮  |
|  │  已學會       重點收藏      連續天數 │  |  <- 3欄圓潤數字統計卡
|  │  642 字       85 字        🔥 7 天  │  |
|  ╰────────────────────────────────────╯  |
|  ╭────────────────────────────────────╮  |
|  │  本週複習節奏 (近 7 日)             │  |  <- 圓角柱狀圖 (薄荷+奶油粉彩)
|  │   ▁  ▃  ▆  ▅  █  ▄  ▆              │  |     今日柱體發光高亮
|  │   一 二 三 四 五 六 日               │  |
|  ╰────────────────────────────────────╯  |
|                                          |
|  學習與手勢設定                            |
|  ╭────────────────────────────────────╮  |
|  │ 每日目標字數           [ 30 字/日 ] │  |  <- 滑桿 (10–100)
|  │ 滑動方向     [ 左:不會 / 右:學會 ⇄ ]│  |  <- 一鍵反轉，友善左撇子
|  │ 音標顯示格式          [ KK / IPA ] │  |  <- 分段膠囊
|  │ 翻面自動唸讀發音          [ 🔘 開 ] │  |
|  │ 外觀主題    [ ☀️棉花糖晨光 / 🌙可可夜 ]│  |  <- 支援跟隨系統
|  ╰────────────────────────────────────╯  |
|                                          |
|  自訂單字庫與資料管理                       |
|  ╭────────────────────────────────────╮  |
|  │ 📥 匯入 / 更新單字庫 (CSV / JSON) > │  |  <- 顯示目前版本與總字數
|  │    目前字庫：大考中心 111 詞彙表     │  |     (Lv.1-6 約6,000字 + 附錄)
|  │ 📤 匯出學習紀錄備份 (JSON)        > │  |     強調「保留已學過與重點紀錄」
|  │ 📄 關於與詞彙表著作權出處聲明     > │  |  <- CEEC 非營利出處標示＋開源致謝
|  ╰────────────────────────────────────╯  |
+------------------------------------------+
```

#### 自訂單字庫匯入精靈（Import Wizard Bottom Sheet 流程）
1. **選擇檔案**：支援 iOS Files / Android 檔案選擇器匯入 `.csv` 或 `.json`（預設已預載經離線補完之大考中心 111 學年度詞彙表，並允許使用者隨時替換或擴充自訂字庫）。
2. **即時預覽與驗證**：顯示偵測到的總字數、欄位對應結果（含級數、字首、字根、釋義覆蓋率）、複合詞頭解析預覽與重複字處理提示。
3. **無損合併確認**：清楚標示「**只更新字庫內容，完整保留現有的『已學過』、『重點★』與 FSRS 複習進度**」，提供單一安全按鈕完成匯入並顯示粉彩成功回饋。

#### 詞彙表出處與授權合規呈現（About & Attribution）
- 依大考中心《高中英文參考詞彙表（111 學年度起適用）》第 1 頁著作權聲明，在「關於與資料來源」頁面清楚標示出處為「財團法人大學入學考試中心基金會」並註明非營利學習用途聲明；同時列出所使用之開源辭典／字源資料集與 MIT/BSD 套件授權資訊。

---

## 5. 元件物理動畫與觸覺回饋工程規格（Animation & Haptics Specs）

本節提供具體可落地的數值參數。核心架構已對齊主推薦方案 **Flutter (Impeller)** 生態套件，同時保留 Plan B **React Native (Expo + Reanimated)** 對照，確保雙平台重現一致的「棉花糖彈性手感」。

### 5.1 字卡滑動手勢與物理參數（Swipe Deck Physics）

| 互動行為 | 觸發條件 / 計算公式 | 動畫物理參數（標準彈簧 `mass = 1.0`） | 視覺表現重點 |
| :--- | :--- | :--- | :--- |
| **跟手拖曳（Active Drag）** | 手指移動水平位移 `dx`、垂直位移 `dy` | 即時跟隨（0ms 延遲）；`rotation = clamp(dx / screenWidth * 14°, -15°, +15°)` | 旋轉軸心設於字卡下方 `1.15 * cardHeight`（自然扇形弧度）；`dy` 套用 `0.35` 阻尼係數避免卡片亂飄 |
| **色光暈染與印章漸顯** | `progress = clamp(abs(dx) / thresholdX, 0, 1)` | 線性插值至 `progress = 1.0` 時印章 `scale: 0.85 → 1.05 → 1.0` 鎖定 | 左滑疊加草莓牛奶層（`α: 0→0.82`）；右滑疊加薄荷奶霜層（`α: 0→0.82`）；底部下一張卡片同步 `scale: 0.94 → 1.00` |
| **雙重判定門檻（Dual-Criteria Commit）** | **條件 A（距離）**：`abs(dx) >= 0.36 * screenWidth`<br>**條件 B（快甩）**：`abs(velocityX) >= 800 pt/s` 且 `abs(dx) >= 0.15 * screenWidth` | — | 同時兼顧「慢拖猶豫確認」與「熟手極速刷卡」，絕不發生滑很遠卻彈回的挫敗感 |
| **放手回彈（Snap-Back）** | 放手時未達雙重門檻 | `stiffness: 340`, `damping: 26`（微阻尼，極小回彈不暈眩） | 支援**中途打斷（Interruptible）**：回彈途中若再次按下可立即接管拖曳 |
| **確認飛出（Commit Fly-Off）** | 放手時達門檻，或點擊底部「學會／不會」鈕 | `stiffness: 240`, `damping: 22`，目標 `targetX = sign(dx) * (screenWidth * 1.35)`，繼承 `velocityX` | 總離場耗時約 `220–280ms`，乾淨俐落，不拖慢連續刷卡節奏 |
| **復原滑回（Undo Return）** | 點擊頂部 `↺ 復原` | `stiffness: 280`, `damping: 24`，從原飛出側滑回原點 | 同時將當前牌堆輕微下壓退回第 2 層 |

### 5.2 微互動動畫參數（Tactile Micro-Interactions）

| 元件／動作 | 動畫曲線 / 彈簧參數 | 耗時與位移規格 |
| :--- | :--- | :--- |
| **3D 字卡翻面（Tap-to-Flip）** | `cubic-bezier(0.22, 1, 0.36, 1)`（Ease-Out Quint） | `360ms`；`perspective: 1000`、`rotateY: 0° → 180°`；翻至 `90°` 時瞬間切換正背面 DOM/Widget，中段輕微 `scale: 1.0 → 1.03 → 1.0` 模擬卡片離桌面翻轉厚度 |
| **棉花糖按鈕按壓（Squishy Press）** | `stiffness: 420`, `damping: 22` | 按下 `scale: 0.96`（大型卡片 `0.98`），放開回彈至 `1.00`，模擬輕壓棉花糖的 Q 彈阻尼 |
| **重點星號切換（Star Pop）** | `stiffness: 380`, `damping: 14`（故意略欠阻尼產生喜悅彈跳） | `scale: 1.0 → 1.28 → 1.0` 搭配 6 顆奶油黃小光點輻射散開（`280ms`） |
| **發音聲波回饋（Audio Ripple）** | `ease-out` 循環 | 發音播放期間，喇叭圖示旁的粉彩膠囊外圍發出柔和擴散水波環（`scale: 1.0 → 1.18`, `opacity: 0.4 → 0`） |
| **達標／牌組完成慶祝** | 輕量粉彩粒子 | 飄落薄荷、草莓、奶油、薰衣草四色圓角紙花（上限 28 顆，持續 `1.4s`，不遮擋 CTA 按鈕） |

### 5.3 跨平台框架實作對照表（Framework Mapping — 對齊主選 Flutter 堆疊）

配合專案主推薦技術棧 **Flutter (Impeller)**（以及備案 Plan B：React Native / Expo），以下為本設計系統各核心視覺與互動元件的直接實作對應：

| 設計規格 | 主選：Flutter (Impeller) 實作對應 | 備案 (Plan B)：React Native (Expo) 實作對應 |
| :--- | :--- | :--- |
| **設計系統 Token** | `ThemeExtension<MarshmallowTheme>`（Light / Dark 無痛切換 `lerp` 動畫） | `tokens.ts` + Context / NativeWind Theme |
| **字卡滑動牌堆與復原** | **`flutter_card_swiper`** v7+（`CardSwiperController.swipe(CardSwiperDirection.left / right)`、`controller.undo()` 搭配 `allowUnswipe` / `onUndo`，並由 `cardBuilder` 即時參數 `horizontalThresholdPercentage` 驅動草莓/薄荷色光暈染與印章縮放） | **`rn-swiper-list`** + `react-native-gesture-handler` `Gesture.Pan()` |
| **Spring 與微互動動畫** | **`flutter_animate`**（星號彈跳、進場微動效、按鈕 Squishy Press）＋ `SpringDescription(mass: 1.0, stiffness: 340, damping: 26)` | `react-native-reanimated` `withSpring(val, { mass: 1, stiffness: 340, damping: 26 })` |
| **3D 翻面** | `AnimatedBuilder` + `Transform(alignment: Alignment.center, transform: Matrix4.identity()..setEntry(3, 2, 0.001)..rotateY(angle))` | `transform: [{ perspective: 1000 }, { rotateY: `${deg}deg` }]` + `backfaceVisibility: 'hidden'` |
| **柔和彩色陰影與毛玻璃** | Impeller 原生多層 `BoxShadow`（iOS/Android 渲染 100% 一致，免處理 Android `elevation` 黑影限制）+ `BackdropFilter(sigmaX: 16, sigmaY: 16)` | `shadowColor/Offset/Radius` (iOS) + 軟陰影 SVG/Skia (Android) + `expo-blur` |
| **離線發音與聲波狀態** | **`flutter_tts`**（監聽 `setStartHandler` / `setCompletionHandler` 驅動發音膠囊水波擴散動畫） | `expo-speech` (`onStart` / `onDone`) |
| **全螢幕複習與家族路由** | **`go_router`**（`ShellRoute` 承載懸浮底部膠囊導覽；`parentNavigatorKey` 推入全螢幕字卡複習頁與字根家族頁） | `expo-router` (`(tabs)` + fullScreenModal stack) |

### 5.4 觸覺回饋對應表（Haptic Feedback Matrix）

**黃金原則**：僅在「離散狀態切換」或「跨越門檻瞬間」觸發輕脆震動，**拖曳過程中嚴禁連續震動**，避免刷卡 50 張後手指麻痺。

| 互動事件 | iOS Haptics | Android Haptics | 備註 |
| :--- | :--- | :--- | :--- |
| **拖曳跨越 Commit 門檻（進入/退出）** | `UIImpactFeedbackGenerator(.light)` | `HapticFeedbackConstants.CLOCK_TICK` / `CONTEXT_CLICK` | 每次跨越門檻僅觸發 1 次（Debounce / Edge-Triggered） |
| **字卡成功「學會」或「不會」飛出** | `UIImpactFeedbackGenerator(.medium)`（僅按鈕點擊時觸發；手勢已於跨門檻觸發則不重複震動） | `HapticFeedbackConstants.CONTEXT_CLICK` | 保持輕脆不沉重 |
| **點擊翻面（Flip）** | `UISelectionFeedbackGenerator()` | `HapticFeedbackConstants.TEXT_HANDLE_MOVE` (極輕微) | 模擬指尖輕彈紙卡 |
| **點擊重點星號（★）** | `UIImpactFeedbackGenerator(.soft)` | `HapticFeedbackConstants.CONTEXT_CLICK` | 僅在「加入重點」時觸發 |
| **完成本輪複習／達成每日目標** | `UINotificationFeedbackGenerator(.success)` | `HapticFeedbackConstants.CONFIRM` | 搭配粉彩微慶祝動畫 |
| **復原（Undo）** | `UIImpactFeedbackGenerator(.light)` | `HapticFeedbackConstants.CLOCK_TICK` | 確認動作已撤銷 |

---

## 6. 無障礙與邊界情境檢核（Accessibility & Edge Cases）

1. **減少動態效果模式（Reduced Motion）**：
   - 當系統開啟 `Reduce Motion`（iOS）或關閉動畫縮放（Android）時：
     - 字卡 3D 翻面改為 `180ms` 純淡入淡出（Cross-fade）。
     - 字卡滑動停用旋轉傾斜，改為水平平滑淡出。
     - 關閉慶祝紙花粒子，保留溫柔的靜態完成插畫。
2. **動態字體縮放（Dynamic Type / Font Scaling）**：
   - 主單字支援自動單行縮字（`autoSize / adjustsFontSizeToFit`，最小降至 `24px`），避免如 `telecommunication`、`environmentally` 等長單字在 375px 小螢幕被異常斷行。
   - 字卡背面內容區配置內部輕量 `ScrollView`（僅在超長例句或字體放大至 130%+ 時啟用滾動），確保卡片高度穩定不撐爆螢幕。
3. **單手與輔助操作完整度**：
   - 每個滑動動作皆有明確螢幕閱讀器語意標籤（VoiceOver / TalkBack Actions：「標記為已學會」、「標記為不會並再複習」、「翻面查看解釋」、「收藏為重點」），並透過底部按鈕提供等價點擊入口。
4. **空白與載入狀態（Empty & Loading States）**：
   - **全部複習完畢**：顯示可愛的軟萌棉花糖雲朵插畫＋「今天的單字都消化完囉！要不要複習『重點單字』或逛逛『字根家族』？」。
   - **篩選無結果（如搜尋無字）**：提供「清除篩選條件」單一膠囊按鈕，不讓使用者卡在死胡同。
   - **骨架屏（Skeleton）**：採用香草牛奶色（`#F5EFE8`）搭配微暖米白光澤緩慢掃描，拒絕刺眼灰塊閃爍。

---

## 7. 設計 Token 快速匯出範本（Engineering Handoff JSON）

以下 JSON 結構可直接作為設計 Token 單一真相來源（Single Source of Truth），轉換為 Dart `ThemeExtension` 或 TypeScript `tokens.ts`：

```json
{
  "theme": {
    "light": {
      "bg": {
        "canvas": "#FCF9F5",
        "surface": "#FFFFFF",
        "surfaceSecondary": "#F5EFE8",
        "surfaceElevated": "#FFFDFB"
      },
      "border": { "subtle": "#EAE1D8", "strong": "#D9CCC0" },
      "text": { "primary": "#2D2624", "secondary": "#665B56", "tertiary": "#756862", "inverse": "#FFFFFF" },
      "brand": { "primary": "#6E58B8", "onPrimary": "#FFFFFF", "softBg": "#F2EEFE" },
      "semantic": {
        "known":   { "bg": "#E3F7EE", "surface": "#A8E6CF", "accent": "#4EB88E", "text": "#1B6B4D", "badgeText": "#14533B" },
        "unknown": { "bg": "#FDEBF0", "surface": "#FFB7C5", "accent": "#F07590", "text": "#A82848", "badgeText": "#8A1C38" },
        "star":    { "bg": "#FFF6DA", "surface": "#FFE082", "accent": "#E8A825", "text": "#855600", "badgeText": "#6E4500" }
      },
      "morpheme": {
        "prefix": { "bg": "#F2EEFE", "surface": "#D8CCF8", "accent": "#8F75DF", "text": "#563D9E" },
        "root":   { "bg": "#E8F6FE", "surface": "#BBE3FA", "accent": "#4FA3D9", "text": "#1A5F8A" },
        "suffix": { "bg": "#FFF0E6", "surface": "#FFD6BA", "accent": "#E88D5A", "text": "#9E471C" }
      },
      "levels": {
        "1": { "bg": "#E3F7EE", "text": "#1B6B4D" },
        "2": { "bg": "#E8F6FE", "text": "#1A5F8A" },
        "3": { "bg": "#FFF6DA", "text": "#855600" },
        "4": { "bg": "#FFF0E6", "text": "#9E471C" },
        "5": { "bg": "#FDEBF0", "text": "#A82848" },
        "6": { "bg": "#F2EEFE", "text": "#563D9E" }
      }
    },
    "dark": {
      "bg": {
        "canvas": "#1A1514",
        "surface": "#26201E",
        "surfaceSecondary": "#322A27",
        "surfaceElevated": "#3B322E"
      },
      "border": { "subtle": "#473D39", "strong": "#5C4F4A" },
      "text": { "primary": "#F7EFEA", "secondary": "#C9BCB5", "tertiary": "#A3948D", "inverse": "#1A1514" },
      "brand": { "primary": "#C3B2F7", "onPrimary": "#1A1514", "softBg": "#2D2640" },
      "semantic": {
        "known":   { "bg": "#1E332B", "surface": "#2B4D40", "accent": "#7CD9B4", "text": "#AEEBD1", "badgeText": "#102920" },
        "unknown": { "bg": "#3A2229", "surface": "#542F3A", "accent": "#F794AA", "text": "#FFC2D0", "badgeText": "#38121B" },
        "star":    { "bg": "#382E1C", "surface": "#524326", "accent": "#F7CF65", "text": "#FFE7A3", "badgeText": "#302205" }
      },
      "morpheme": {
        "prefix": { "bg": "#2D2640", "surface": "#42385E", "accent": "#C3B2F7", "text": "#DFD5FC" },
        "root":   { "bg": "#1E303D", "surface": "#2B4659", "accent": "#8FD0F5", "text": "#C4E7FC" },
        "suffix": { "bg": "#3B2920", "surface": "#543A2C", "accent": "#F7B68E", "text": "#FFD9C2" }
      },
      "levels": {
        "1": { "bg": "#1E332B", "text": "#AEEBD1" },
        "2": { "bg": "#1E303D", "text": "#C4E7FC" },
        "3": { "bg": "#382E1C", "text": "#FFE7A3" },
        "4": { "bg": "#3B2920", "text": "#FFD9C2" },
        "5": { "bg": "#3A2229", "text": "#FFC2D0" },
        "6": { "bg": "#2D2640", "text": "#DFD5FC" }
      }
    }
  },
  "radius": { "flashcard": 32, "sheet": 32, "card": 24, "item": 18, "morpheme": 14, "pill": 9999 },
  "motion": {
    "swipe": {
      "distanceRatio": 0.36,
      "velocityThresholdPtPerSec": 800,
      "velocityMinDistanceRatio": 0.15,
      "maxRotationDeg": 14,
      "snapBack": { "mass": 1.0, "stiffness": 340, "damping": 26 },
      "flyOff":   { "mass": 1.0, "stiffness": 240, "damping": 22 }
    },
    "flipDurationMs": 360,
    "pressScale": 0.96
  }
}
```
