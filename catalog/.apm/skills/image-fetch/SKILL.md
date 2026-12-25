---
name: image-fetch
description: >-
  商品や対象の画像を探してローカルに保存する。検索クエリ設計、プロバイダ差し替え可能な検索手順（既定例: DuckDuckGo 画像検索）、curl でのダウンロード、保存前検証、出典 URL の記録を扱う。
---

# Image Fetch

商品・製品・概念などの画像を検索し、実体ファイルとして検証したうえで保存する手順。

## 目的

- 対象に一致する高解像度の実体画像（サムネイルではない）を取得する。
- HTML エラーページや壊れたファイル、極小画像を誤って保存しない。
- 保存先と出典 URL を対で記録し、後から権利・正確性を確認できるようにする。

## 検索クエリの作り方

1. 基本形: 日本語の商品名・ブランド名・型番をそのまま入れる。
   - 例: `グレンドロナック 12年 ボトル`
2. 補助語の追加: 欲しい画角・状態が曖昧なときに 1〜2 語だけ足す。
   - `公式` / `正規` / `ボトル` / `外観` / `パッケージ` / `白背景` / `商品画像`
3. 絞り込み: 結果がブレるときは、英語表記・容量（例: `700ml`）・型番に置き換える。
   - 例: `The Glendronach 12 Years Original bottle`

## 検索プロバイダ（差し替え可能）

プロバイダは固定せず、利用可能な環境に応じて差し替える。

| 優先度 | プロバイダ例                                     | 特徴                                                                                                                  |
| ------ | ------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------- |
| 既定例 | DuckDuckGo 画像検索（`duckduckgo.com` → `i.js`） | API キー不要だが非公式経路で壊れやすい。`HTTP 202` + `challenge` が返った場合は突破を試みず別プロバイダへ切り替える。 |
| 代替 1 | 公式画像検索 API / MCP 検索ツール                | 安定性が高く bot 判定を受けにくい。                                                                                   |
| 代替 2 | 公式サイト・EC 商品ページから直リンク抽出        | 出典が明確。`og:image` 等を参照できる。                                                                               |

## 一時ファイルの準備

実行ごとに専用ディレクトリを作り、検索・取得・検証は同じシェルで続ける。別のシェルで再開するときは、作成済みの `IMAGE_FETCH_TMP` を設定し、下の `RESULTS` と `OUT` の代入を実行し直す。検索や取得のコマンドが参照する `UA`、`QUERY`、`VQD`、`IMAGE_URL` も、必要なものを引き継ぐ。

```bash
IMAGE_FETCH_TMP=$(mktemp -d "${TMPDIR:-/tmp}/image-fetch.XXXXXXXX") || exit 1
RESULTS="$IMAGE_FETCH_TMP/results.json"
OUT="$IMAGE_FETCH_TMP/candidate.bin"
```

## 手順 A: DuckDuckGo 画像検索（非公式経路）

> [!WARNING]
> DuckDuckGo の `i.js` は非公式エンドポイントであり、仕様変更や bot 判定で予告なく失敗しうる。
> `HTTP 202` や JSON 内の `challenge` フィールドが返った場合は、チャレンジの回避・突破を試みず、速やかに代替プロバイダへ切り替えること。

- **既定のセーフサーチ設定**: **オフ**（`i.js` では `p=-1`、HTML 側の取得が関わる場合は `kp=-1` を既定で付ける）。

### 1. `vqd` トークン取得

HTML 側もセーフサーチオフ（`kp=-1`）を既定として指定する。

```bash
UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
QUERY="グレンドロナック 12年 ボトル"

VQD=$(curl -sS -A "$UA" -G "https://duckduckgo.com/" \
  --data-urlencode "q=$QUERY" \
  --data-urlencode "kp=-1" \
  | grep -oE 'vqd="[0-9a-zA-Z_-]+"|vqd=[0-9a-zA-Z_-]+' \
  | head -n 1 | sed -E 's/^vqd="?//; s/"$//')
echo "VQD=$VQD"
```

### 2. `i.js` エンドポイントで JSON 取得

セーフサーチオフの既定値として `p=-1` を付ける。

```bash
curl -sS -A "$UA" \
  -H "Referer: https://duckduckgo.com/" \
  -H "Accept: application/json, text/javascript, */*; q=0.01" \
  -G "https://duckduckgo.com/i.js" \
  --data-urlencode "l=jp-jp" \
  --data-urlencode "o=json" \
  --data-urlencode "q=$QUERY" \
  --data-urlencode "vqd=$VQD" \
  --data-urlencode "f=,,,,," \
  --data-urlencode "p=-1" \
  -o "$RESULTS"
```

### 3. 候補の抽出

JSON レスポンスの `results[]` から以下を抽出する。

- `image`: 元画像の直リンク（ダウンロード対象）
- `thumbnail`: サムネイル URL（**代替として保存しない**。一覧確認用のみ）
- `url`: 出典ページ URL（記録用）
- `width` / `height`: 画像寸法

```bash
python3 -c '
import json
import sys
with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)
if "challenge" in data:
    raise SystemExit("BLOCKED: DuckDuckGo returned challenge response")
for r in data.get("results", [])[:5]:
    print(r.get("width"), "x", r.get("height"), r.get("image"), "|", r.get("url"))
' "$RESULTS"
```

## 手順 B: curl でのダウンロード

- User-Agent を指定する。
- `-fSL` で HTTP エラーを検知しつつリダイレクトを追従する。
- タイムアウト（`--max-time 20`）を付ける。

```bash
curl -fSL --max-time 20 -A "$UA" -o "$OUT" "$IMAGE_URL"
```

## 保存前の検証

ダウンロードしたファイルをそのまま採用せず、必ず以下を確認する。

1. 形式確認（`file` コマンド）:
   ```bash
   file "$OUT"
   ```
   - `JPEG image data` / `PNG image data` / `Web/P image` / `GIF image data` などの画像形式であること。
   - `HTML document` / `JSON` / `ASCII text` などが返ってきた場合は失敗として破棄し、次候補へ進む。
2. サイズ下限:
   ```bash
   wc -c < "$OUT"
   ```
   - 目安として **10KB（10240 bytes）以上**。極小のプレースホルダーやトラッキングピクセルを除外する。
3. 寸法確認（macOS の `sips` など）:
   ```bash
   sips -g pixelWidth -g pixelHeight "$OUT"
   ```
   - 必要に応じて長辺の最低寸法（例: 400px 以上）を満たすことを確認する。
4. 画像全体のデコード確認:
   ```bash
   magick -regard-warnings "$OUT" null:
   ```
   - ImageMagick または同等のデコーダーで全ピクセルを読み取れることを確認する。コマンドが失敗した候補は破棄する。
5. 拡張子の確定:
   - 検証に通った実形式に合わせて `.jpg` / `.png` / `.webp` などの拡張子で保存先に移動する。

## 保存先と出典 URL の記録

- 指定された保存先ディレクトリへ配置し、終了時は今回の実行で作った一時ファイルと専用ディレクトリを片付ける。
- 報告または管理ファイルに以下をセットで記録する。
  - 保存パス
  - 検索クエリ
  - 画像直リンク（`image`）
  - 出典ページ URL（`url`）
  - 検証結果（形式、ファイルサイズ、寸法）

## 失敗時のフォールバック

1. HTML が返った / 403 / 404 / サイズ不足: 当該ファイルを破棄し、次の候補 URL を試す。
2. 良い候補が無い: クエリを変える（補助語の増減、英語表記・型番への切り替え）。
3. 検索プロバイダが challenge / エラーを返す: 回避を試みず、別の検索プロバイダ（代替 1 / 代替 2）へ切り替える。
4. 禁止事項: 取得に失敗したからといって `thumbnail` を本体画像として代替保存しない。
