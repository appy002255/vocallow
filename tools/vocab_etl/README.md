# GXTRO Vocallow — Phase 0 單字庫 ETL 資料管線 (`tools/vocab_etl/`)

本目錄提供 **GXTRO Vocallow (`com.gxtro.vocallow`)** 的建置期（Build-Time）Python 資料工程工具，將使用者提供之 **大考中心《高中英文參考詞彙表（111 學年度起適用）》PDF** 解析、離線補完並編譯為 App 預載的 SQLite 資料庫（`gsat_vocab_seed.sqlite`）。

> **著作權提醒**：原始詞彙表著作權屬財團法人大學入學考試中心基金會所有，**僅供非營利目的使用，轉載請註明出處**；若日後轉作營利使用，須事前取得書面授權或改採使用者自行匯入（BYOD）模式。

---

## 1. 管線檔案一覽

| 檔案 | 功能說明 |
| :--- | :--- |
| `parse_ceec_pdf.py` | 解析大考中心 111 學年度 PDF（支援 `pdfplumber` 三欄座標切分，未安裝時自動降級使用 `pypdf`）：癒合跨欄／字中斷行、解析 6 類特殊詞頭、生成穩定 `word_key` 與 `tts_text`，並解析 9 大附錄分類。 |
| `enrich_vocab.py` | 離線補完管線：整合 `ipa-dict` / `CMUdict`（ARPAbet 自動轉美式 IPA 與台灣 KK 音標）、`ECDICT` + `OpenCC s2twp`（繁中在地化）、`MorphoLex-en` 與核心構詞字典的確定性 Span 對齊驗證器，並提供批次 LLM 結構化補完介面與半形引號正規化。 |
| `build_seed_db.py` | 依 `docs/03-architecture-and-data.md` 完整 DDL 建立預載資料庫 `gsat_vocab_seed.sqlite`（含 `kk_phonetic`、`tts_text`、`words_fts` FTS5 同步 Triggers 與 `rebuild`、`seed_manifest.json`），並提供 `sync_seed_into_app_db()` 無損 `ATTACH DATABASE` 升級驗證函式。 |
| `tests/test_etl.py` | 完整單元測試與大考中心 111 PDF 實測整合測試。 |

---

## 2. Windows PowerShell 快速開始（一鍵建置與執行）

請於專案根目錄（`c:\Users\appy002255\Desktop\學一下英文`）開啟 PowerShell：

### 步驟 A：建立虛擬環境並安裝依賴（Python 3.12+）

```powershell
python -m venv tools\vocab_etl\.venv
.\tools\vocab_etl\.venv\Scripts\Activate.ps1
pip install -r tools\vocab_etl\requirements.txt
```

> 若本機已安裝 `pypdf` 與 `opencc`（例如系統 Python 3.12），亦可不建立 venv 直接執行以下指令。

### 步驟 B：執行單元測試與真實 PDF 解析驗證

```powershell
python -m unittest discover -s tools\vocab_etl\tests -v
```

### 步驟 C：解析大考中心 111 學年度詞彙表 PDF

```powershell
python tools\vocab_etl\parse_ceec_pdf.py `
  --pdf "高中英文參考詞彙表(111學年度起適用).pdf" `
  --out tools\vocab_etl\data\parsed\ceec_111_parsed.json `
  --csv tools\vocab_etl\data\parsed\ceec_111_parsed.csv `
  --audit tools\vocab_etl\data\parsed\etl_audit.csv
```

實測輸出基準：**共 6,166 詞條**（核心 1–6 級每級各 **1,002 詞條**、合計 **6,012 詞條**；9 大附錄合計 **154 詞條**；異常未解析行數為 **0**）。

### 步驟 D：執行離線補完（音標／繁中釋義／字首字根 Span 驗證）

將可選開源辭典檔（`ecdict.csv`、`en_US.txt`、`cmudict.dict`、`morpholex.csv`）放置於 `tools\vocab_etl\data\external\` 後執行（若未放置，仍會套用內建核心示範詞條並完成結構驗證）：

```powershell
python tools\vocab_etl\enrich_vocab.py `
  --in tools\vocab_etl\data\parsed\ceec_111_parsed.json `
  --out tools\vocab_etl\data\enriched\ceec_111_enriched.json `
  --ecdict tools\vocab_etl\data\external\ecdict.csv `
  --ipa-dict tools\vocab_etl\data\external\en_US.txt `
  --cmudict tools\vocab_etl\data\external\cmudict.dict `
  --morpholex tools\vocab_etl\data\external\morpholex.csv `
  --audit tools\vocab_etl\data\enriched\enrichment_audit.csv
```

### 步驟 E：編譯預載 SQLite 資料庫並複製到 Flutter 資產目錄

```powershell
python tools\vocab_etl\build_seed_db.py `
  --in tools\vocab_etl\data\enriched\ceec_111_enriched.json `
  --db tools\vocab_etl\data\output\gsat_vocab_seed.sqlite `
  --manifest tools\vocab_etl\data\output\seed_manifest.json

# 複製至 Flutter App 預載目錄（待 Flutter 專案建立完成後）
Copy-Item tools\vocab_etl\data\output\gsat_vocab_seed.sqlite app\assets\db\ -Force
Copy-Item tools\vocab_etl\data\output\seed_manifest.json app\assets\db\ -Force
```
