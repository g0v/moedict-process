moedict-process
===============

萌典（moedict）的資料工廠。從教育部官方原始檔出發，產出
[moedict.tw](https://www.moedict.tw/)、離線 App 與凍結版
[moedict.org](https://www.moedict.org/) 所需的全部字典資料 —— 解析、翻譯整併、
打包（pack）、索引與跨語言對照，一律在本 repo 完成。
解析與打包共用 Bend 核心，編譯成 JavaScript 後由 Bun 呼叫。

自 2026-07-10 起，本 repo 取代 `moedict-webkit` 的 LiveScript / Perl / Python 2
pack 工具鏈，成為唯一的資料重建路徑（見〈Downstream consumers〉）。

```mermaid
flowchart LR
    A["moedict-data<br/>dict_revised *.xlsx"] -->|"bun run parse"| B["dict-revised.json"]
    B -->|"bun run to-sqlite"| C["dict-revised.sqlite3"]
    T["cedict / handedict / cfdict"] -->|"scripts/translation/"| D["dict-revised-translated.json<br/>dict-csld.json"]
    B --> D
    D -->|"bun run pack"| E["a/ t/ h/ c/<br/>pack/ ptck/ phck/ pcck/<br/>index · xref · special"]
    E --> F["moedict.tw (R2)<br/>moedict-app<br/>moedict.org (gh-pages)"]
```

Requirements
------------

* [Bun](https://bun.com/) ≥ 1.4.4
* Optional: `xz` on `PATH`（產 `dict-revised.json.xz` 用，缺少則跳過）
* Optional: Python 3.9+ 與 `lxml`（只有 `scripts/translation/` 需要）：
  `pip install -r scripts/translation/requirements.txt`
* 只有重編或驗證核心才需要 [Bend](https://bend-lang.com/) 2.0.41。
  完整驗證另需 Git、Clang、Rust 與兩版 Lean，見下方說明。

```sh
bun install --frozen-lockfile
```

Pipeline stages
---------------

| Stage | Command | Input | Output |
|-------|---------|-------|--------|
| Parse | `bun run parse`（或 `make json`） | `dict_revised/*.xlsx` | `dict-revised.json`(.xz) |
| SQLite | `bun run to-sqlite`（或 `make db`） | `dict-revised.json` | `dict-revised.sqlite3` |
| Translate | `scripts/translation/*.py` | cedict / handedict / cfdict + 上列 JSON | `dict-revised-translated.json`、`dict-csld.json` |
| Pack | `bun run pack [a\|t\|h\|c\|all]` | 各語系來源 JSON | 完整 pack 輸出樹 |

### Stage 1 — Parse（國語辭典）

官方 `.xlsx` 放在 [`g0v/moedict-data`](https://github.com/g0v/moedict-data)，
先下載到 `dict_revised/`：

```sh
mkdir dict_revised
cd dict_revised
wget https://raw.githubusercontent.com/g0v/moedict-data/main/dict_revised/dict_revised_1.xlsx
cd ..
bun run parse       # → dict-revised.json (.xz)
bun run to-sqlite   # → dict-revised.sqlite3
```

環境變數可覆寫預設路徑：

| 變數 | 預設值 |
|------|--------|
| `MOEDICT_SOURCE_DIR` | `dict_revised` |
| `MOEDICT_OUTPUT` / `MOEDICT_JSON` | `dict-revised.json` |
| `MOEDICT_DB` | `dict-revised.sqlite3` |
| `MOEDICT_SCHEMA` | `dict-revised.schema` |

### Stage 2 — Translations（英/法/德 + 兩岸詞典）

`scripts/translation/` 是 `moedict-webkit/translation-data` 的 Python 3 移植：

- `xml2txt.py` — CFDICT XML → cedict 格式文字
- `txt2json.py` — 把 cedict / cfdict / handedict 併入國語辭典
  → `dict-revised-translated.json`（pack 階段偏好此檔）
- `csld2json.py` — 同樣整併兩岸詞典 → `dict-csld.json`（`pack c` 的輸入）

用法、路徑參數與授權見
[`scripts/translation/README.md`](scripts/translation/README.md)。
對照表 CC-CEDict、CFDict、HanDeDict 均為 CC BY-SA 4.0 國際授權。

### Stage 3 — Pack

```sh
MOEDICT_PACK_INPUT=<inputDir> MOEDICT_PACK_OUTPUT=<outputDir> \
  bun run pack a        # a=國語 t=臺灣台語 h=臺灣客語 c=兩岸 | all
```

| 環境變數 | 預設值 | 說明 |
|----------|--------|------|
| `MOEDICT_PACK_INPUT` | `dict_data` | 來源目錄（見下） |
| `MOEDICT_PACK_OUTPUT` | `.` | 輸出目錄 |
| `PACK_CONCURRENCY` | CPU 數 | autolink worker 數；`1` = 單執行緒 |

輸入目錄放各語系來源：`dict-revised-translated.json`（或
`dict-revised.json`）、`dict-twblg.json` + `dict-twblg-ext.json`、
`dict-hakka.json`、`dict-csld.json`、`dict-concised.audio.json`（選用），
以及 xref 對照側輸入 `x-華語對照表.csv` 與 `work-in-progress.json`。

臺灣台語打包另讀 `moedict-data-twblg/uni/詞目總檔.csv`：屬性 `2`
的無義項音讀若已有同名辭典條目，會補成 `definitions: []` 的異音（不複製
`主編碼`，避免前端誤當音檔 ID）；只有無義項音讀、沒有既有條目的詞目仍只
收入 `t/index.json`。

輸出為 moedict 前後端消費的完整資料樹：逐條目 JSON（`a/ t/ h/ c/`）、
bucket 檔（`pack/ ptck/ phck/ pcck/`）、`index.json`、`xref.json`、
`lenToRegex.*.json` / `precomputed.json`、`@部首` 與 `=分類` 特殊檔。
逐檔格式規格（含排序、跳字規則與已知差異）：
[`docs/pack-format-contract.md`](docs/pack-format-contract.md)。

**PUA policy** — 輸出必須不含私用區字元：`assertNoPua` 把關所有輸出面。
僅三組經考據的例外以指名方式放行或轉換：

1. `VARIANT_PUA_ALLOWLIST` — 131 個 `revised-dict.woff` 第 15 平面 MOE 異體字（原樣通過）
2. `HAKKA_LITERAL_PUA` — 16 個客語 BMP-PUA 字元（僅 `h`）
3. `src/pack/csld-pua.ts` — 兩岸詞典 3 個 Big5 時代殘留（載入時轉為正式碼位：
   `U+E38F→著`、`U+E840→䓖`、`U+F8F8→刪除`）

其餘一律 hard-fail 並附語系/詞條脈絡；不靜默剝除、不猜測對應。

Verification & tests
--------------------

```sh
bun test                 # unit + property + integration
bun run typecheck        # tsc strict
bun run lint             # eslint
bun run test:coverage    # coverage report
bun run stryker          # mutation testing
bun run bend:compile     # 修改 bend/kernel.bend 後重編，連同產物提交
bun run verify:bend      # BendTT、比對編譯產物、執行 ABI 案例
bun run verify           # 上述檢查 + AnTT、變異反例、Lean / Mathlib
bun run verify:watch     # 證明來源變更時重跑完整驗證
```

首次完整驗證，先安裝 Bend 2.0.41、[elan](https://github.com/leanprover/elan)
與 [rustup](https://rustup.rs/)，再執行：

```sh
elan toolchain install leanprover/lean4:v4.34.0   # BendTT 首次建置
elan toolchain install leanprover/lean4:v4.37.1   # b2r 與 Mathlib
bun run b2r setup --antt
bun run verify
```

`bun.lock` 固定 `bend2rattle` 0.5.0。第一次執行會在 `bend/lean/.lake`
下載並建置 Mathlib 所需模組。`BEND_RECEIPTS_DIR=<dir> bun run verify`
另存兩張 AnTT 驗證收據。完整驗證缺少工具或產物過期會失敗，不會跳過。

見[驗證範圍與重現方式](docs/bend-verification.md)。Bun 仍負責工作簿、
正規表示式、JSON、SQLite 與檔案系統；這些行為靠測試和實際輸出比對確認。

### 引文與釋義中的圖字標記

[`data/gif-semantics.json`](data/gif-semantics.json) 保留 19 張教育部原圖及
21 處原文。畫面顯示原圖，搜尋、複製、朗讀與輔助科技使用 `text`。
例如「安枕」的詩題顯示 `f2bd4_.gif`，複製得到「枕上」；詩句裡原有的
「枕」不變。「釃」的「䍤」也保留原圖。不要全域取代字串或套用字型。

`bun run verify:semantics` 可離線驗證。加上含 `pack`、`ptck`、`phck`、
`pcck` 的目錄路徑，可唯讀比對每個位置。原[核准清冊](data/gif-markers.json)
與[考證資料](data/gif-marker-review.json) 分別保存先前的轉寫決定和字形證據，
不用來改寫辭典或 pack。詳見[標記驗證](docs/bend-verification.md#gif-markers)。

### Golden tests（legacy 對照）

`tests/pack/golden-output.test.ts` 以凍結的 legacy 輸出子集
（`tests/pack/fixtures/legacy/`，含 manifest 與出處紀錄）驗證 pack 對舊管線的
對等性。設好輸入即整套執行，未設則自動略過：

```sh
MOEDICT_PACK_INPUT=<inputDir> MOEDICT_PACK_CONCURRENCY=18 \
  bun test tests/pack/golden-output.test.ts
```

- `a` / `h` / `t` / `c` 各語系獨立 golden 區塊；`c` 需要 `dict-csld.json`
  在輸入目錄內才會啟用
- `c` 的輸入釘在 `moedict-data-csld@f7bd225`（fixture 年代；HEAD 有 432 處
  編輯漂移）— 重建指令見 fixtures README
- 比較模式（逐位元 / 結構性 / 語意）與所有已知漂移都記載於
  [`tests/pack/fixtures/legacy/README.md`](tests/pack/fixtures/legacy/README.md)

Output conventions
------------------

為保持字典 JSON 順序穩定，本實作固定：

- `JSON.stringify` 手動 sort keys（`canonicalJson` 與 legacy `sort-json.pl` 逐位元相同）
- Array / title sort 以 Unicode codepoint 比較，非 UTF-16 code unit
  （`U+FA3E` 的相容漢字 vs `U+2000D` 等超平面字的排序會錯）
- Bucket 行序與 bucket key 依 UTF-8 位元組序（等同 `LC_ALL=C sort`）
- `parseDefs` 的 line-strip **不**剝除 U+FEFF（與 `String.prototype.trim()` 不同），
  否則帶 BOM 的條目會被誤分類

詳見 `src/process.ts::codepointCompare` 與 `src/parse.ts::stripDefLine`。

### Dedup behaviour

舊版以整份 heteronym 序列化字串做去重，碰到 `b` 欄位一份 ASCII 空白、一份
U+3000 全形空白的雙胞胎條目時判定為不同，兩份都留下，導致下游 `moedict.tw`
同一詞條顯示兩次釋義（影響 33,699 個詞彙，如「花枝招展」、「耀眼」、「退件」）。

`src/dedup.ts` 改以正規化後的 `(bopomofo, pinyin)` 做識別鍵；相同鍵出現多次時，
保留序列化後較長、內容較完整的那份。既有輕聲 / 非輕聲變體（同 `audio_id` 但
bopomofo 不同）不受影響。

Downstream consumers
--------------------

| Consumer | 取用方式 |
|----------|----------|
| [`g0v/moedict.tw`](https://github.com/g0v/moedict.tw) | pack 輸出進 `data/dictionary/`，再以其 scripts 產全文檢索與拼音索引後上傳 R2 |
| [`g0v/moedict-app`](https://github.com/g0v/moedict-app) | `scripts/prepare-data.sh` 從 moedict.tw 樹複製 |
| [`g0v/moedict-webkit`](https://github.com/g0v/moedict-webkit) | 凍結的 moedict.org 靜態前端（gh-pages 供檔）；其 pack 工具鏈已於 2026-07-10 退役，由本 repo 接手 |

See also
--------

* Pack format spec: [`docs/pack-format-contract.md`](docs/pack-format-contract.md)
* Data source: https://github.com/g0v/moedict-data/tree/main/dict_revised
* Project site: http://3du.tw/ ( https://g0v.hackpad.tw/3du.tw-ZNwaun62BP4 )
* Bug tracker: https://github.com/g0v/moedict-process/issues
* Slack: g0v-tw #moedict <https://app.slack.com/client/T02G2SXKM/C8DEZ566S>
