---
name: cccc
description: Use when measuring function-level Cognitive or Cyclomatic Complexity（複雑度）with `cccc` (moznion/cccc), triaging its ranking, or deciding whether to adopt it as a report or a CI/lefthook gate. Duplicate detection is `similarity`.
---

# cccc

`cccc` で関数ごとの Cognitive Complexity（SonarSource 方式）と Cyclomatic Complexity を測り triage する（TS / Rust 混在も 1 バイナリで走査可。v1.8.0 実測）。分割実装は `refactoring` へ渡す。

## 実行

手順 1〜4 は subagent（Claude Code: Agent tool `model: sonnet`。コードを読んで誤判定分類するため haiku 不可）へ渡し、`tmp/cccc/` パス・`parse_error_count`・手順 3 結果・分類表と根拠を返させる。親は根拠を抜き取り確認して報告し、「採用判断」はユーザー対話で扱う。

1. 未導入時は `mise x github:moznion/cccc@1.8.0 -- cccc ...` で一時実行（完全版指定は `minimum_release_age` 非対象）
2. `tmp/cccc/` へ除外なしの基準出力を取る。`cccc.toml` が親方向から自動読込されるため `--no-config` 必須（`.gitignore` は自動尊重）。JSON 出力は解析エラーがあっても exit 0 なので `parse_error_count` を最初に報告する:

   ```bash
   mkdir -p tmp/cccc
   cccc --no-config <roots...> > tmp/cccc/all.json
   jq '.summary | {parse_error_count, parse_error_files}' tmp/cccc/all.json
   ```

3. テスト・stories・dev モック・vendored UI を `--exclude` で除外し再取得。**glob は走査ルートからの相対照合のため `**/` 始まり必須**（`cccc src --exclude 'src/dev/**'` は無警告で効かない）:

   ```bash
   cccc --no-config --exclude '**/__tests__/**' --exclude '**/*.{test,spec}.{ts,tsx}' \
     --exclude '**/*.stories.tsx' --exclude '**/tests/**' --exclude '**/tests.rs' \
     <roots...> > tmp/cccc/excl.json
   ```

   完了条件: 除外対象の prefix が `excl.json` の `files[].path` で 0 件（Rust のファイル内 `#[cfg(test)] mod tests` は手順 4 でテスト分類）。

4. `excl.json` から triage 対象抽出（`--top-cognitive` は出力形が変わるため全件集計では不使用。入れ子関数は `children[]` に入るため `recurse` 必須）:

   ```bash
   jq '[.files[] | .path as $p | .functions[] | recurse(.children[]?) | select(.cognitive > 15) | {path: $p, name, line, cognitive, cyclomatic}]' tmp/cccc/excl.json
   ```

   完了条件: 全件を「本物 / ノイズ / 誤判定 / テスト」へ分類し、件数と各件の根拠を報告。

## 読み方・採用判断

- 同名呼び出しの再帰扱い（誤判定）: `fn build` 内の `x.build()`、`fn new` 内の `Vec::new()`、`fn default` 内の `Bar::default()`、`toString()` 内の `this.a.toString()` 等を 1 回ごと +1 誤加算する（TS / Rust 共通）。cyclomatic が小さいのに cognitive だけ高いのが手がかり — 本体の同名呼び出し数と差の整合を確認する
- dispatcher: フラットな `switch` / `match` は cognitive +1 のみ。上位に来る dispatcher は case 内ネストが原因（dev モックは除外、本番は case 単位で確認）
- 他ツール差: biome の `noExcessiveCognitiveComplexity`（既定 `info` の opt-in ルール）とは値が食い違うためしきい値を流用しない
- 採用判断: いきなり `--max-cognitive` gate にせず report タスクから始める（`--max-cognitive N` は超過時のみ非ゼロ終了・stderr 空なので違反関数は JSON から抽出）。clippy の `cognitive_complexity` は既定無効（`restriction`）のため Rust の関数単位ランキングで特に有効。全量走査が速いため差分測定や `--cache` は遅さ実測後に検討する
