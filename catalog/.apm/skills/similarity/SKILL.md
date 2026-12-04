---
name: similarity
description: Use when a TypeScript or JavaScript codebase needs duplicate-code detection, similar function or type-definition analysis, or refactoring-candidate triage based on `similarity-ts`. Do not use for Python, Go, Rust, or general multi-language clone detection.
---

# Similarity

`similarity-ts` で TS/JS の類似コードを検出し共通化候補を優先度付けする（広域リファクタ・ESLint/デッドコード整理は `refactoring` 担当）。

## Workflow & Quick Start

1. 計測（手順 1・5 は固定計測のため安いサブエージェント `model: haiku` へ委譲し、version・オプション・レポートパス・ペア数を返させる。手順 2〜4 の判断は親が実施）:
   ```bash
   similarity-ts -V                                    # 0.5.0+ 推奨（interface 検出）
   mkdir -p tmp && similarity-ts src/ > tmp/similarity-report.md
   similarity-ts --no-size-penalty src/ > tmp/similarity-report.md  # 0 件・少なすぎるとき再実行
   ```
2. 高類似度から精査: `95%+` 即共通化候補 / `90–95%` 高優先精査 / `87–90%`（既定閾値）計画候補 / `<87%` ノイズ（明示指定スコープのみ低閾値・手動補完可）。同型パターンはテーマ単位でまとめ、計画は `references/report-analysis.md` に従い生レポートと別ファイル（`tmp/similarity-plan.md` 等、既存非上書き）へ書く。
3. 実コードで表記揺れか業務ロジック差か見極める（ドメインが異なるなら重複のままが正解の場合あり）。
4. `rg` で全参照確認 → テスト確保 → 1 ペアずつ抽出（抽象化のための `any` 禁止、毎回 type-check / lint / test 実行）。
5. 同条件で再実行しペア数減少を確認。

## Key Options & 実測済みの落とし穴

関数と型は既定で両方対象（クラスのみ `--classes`）。主要オプション: `-t 0.9` / `--no-size-penalty` / `--no-functions` / `--no-types` / `--interfaces-only` / `--types-only` / `--allow-cross-kind` / `--filter-function` / `--filter-function-body` / `--min-lines` / `--min-tokens` / `--print` / `--extensions ts,tsx` / `--structural-weight 0.8 --naming-weight 0.2`。

- サイズペナルティ: 既定では 5 行完全コピーでも約 25% まで割り引かれるため、短い CRUD 系は `--no-size-penalty` を使う。
- JSX / 無名 callback 取りこぼし（0.5.0 再現）: JSX を含む関数（同ファイルの非 JSX 関数も巻き込む場合あり）や `test("...", () => {})` は拾われない。`.tsx` 0 件でも重複なしと断定せず手動/行単位確認で補完しレポートに明記する。
- 0.4.x の interface 未検出: 0.5.0+ が別パスにあればグローバル変更せずそちらを使用（更新はユーザー確認）。無ければ手動補完し使用版と影響範囲を冒頭明記する。
