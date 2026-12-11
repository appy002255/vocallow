# GXTRO Vocallow

台灣高中學測（GSAT）離線單字學習 App，收錄大考中心 111 學年度參考詞彙表 **6,166 個詞條**、**106–115 學年度 10 年歷屆學測真題**、**197 組字首字根字尾階層拆解**與 **FSRS 智慧間隔記憶排程**。

- **官方網站**：https://vocallow.appy002255.workers.dev/
- **網頁版 App（支援離線安裝 PWA）**：https://vocallow.appy002255.workers.dev/app/
- **Android APK 下載**：[Releases v1.0.0](https://github.com/appy002255/vocallow/releases/tag/v1.0.0)

---

## 核心功能

- **雙模式學習動線**
  - **字卡模式**：iOS 棉花糖彈簧滑卡（左滑不會／右滑學會）、3D 翻面、防假性學會當輪重抽與 FSRS 記憶排程。
  - **查詢模式**：樹狀分支拆解圖、剝洋蔥式階層拆解（詞幹／字首／字根／字尾）、音節結構、同源字族延伸與單字詳情。
- **10 年學測歷屆試題與隨機測驗**
  - 內建 106–115 學年度大考中心學測英文詞彙試題（124 題），支援**歷屆真題刷題**與**指定級數（Lv.1–6）例句克漏字／英選中**。
  - 作答後立即顯示 4 個選項中文釋義，點擊任一選項可直接跳轉至該單字查詢頁，結算後支援一鍵將錯題轉為字卡複習。
- **完整離線詞庫與雙語發音**
  - 完整收錄大考中心 Lv.1–6（6,012 詞）與 9 大附錄分類（154 詞），保留 KK / IPA 雙音標、繁中與 CEFR B1 英英釋義切換。
  - 支援線上美式真人發音與自然語音雙層引擎，並內建每日進度統計、連續天數持久化與 JSON 進度匯出／無損匯入。

---

## 專案結構

```text
.
├── app/              # Flutter 跨平台應用程式（Web PWA / Android / iOS / Windows）
├── site/             # 官網靜態頁面與 Cloudflare 設定（_headers / _redirects）
├── dist_site/        # Cloudflare Workers Static Assets 打包輸出目錄
└── tools/
    ├── build_web_deploy.ps1   # 匯出離線 JSON 並組裝 dist_site/
    └── vocab_etl/             # 大考中心詞彙表與 10 年學測真題 ETL 腳本
```

---

## 本機開發與建置

```powershell
# 執行 Flutter 靜態分析與測試
cd app
flutter analyze --no-fatal-infos
flutter test

# 建置網頁版部署包（輸出至 dist_site/）
powershell -ExecutionPolicy Bypass -File tools\build_web_deploy.ps1

# 建置 Android Release APK
cd app
flutter build apk --release
```

---

## 版權與免責聲明

《高中英文參考詞彙表（111 學年度起適用）》與 106–115 學年度學測英文試題之著作權歸**財團法人大學入學考試中心基金會**所有。本專案僅供非營利個人學習與技術研究使用，非大考中心官方出品。

