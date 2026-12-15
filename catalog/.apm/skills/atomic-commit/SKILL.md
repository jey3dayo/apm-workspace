---
name: atomic-commit
model: sonnet
context: fork
agent: general-purpose
background: false
description: >-
  「コミット」「最小単位でコミット」「atomic commit」、未コミット変更整理、dotenvx-managed
  `.env*` を含むコミット計画、commit+push 依頼（分割のみ。本スキルは push せず、呼び出し元が実行）に使う。
  push 単独、PR 作成、branch 作成は対象外。
---

# Atomic Commit

fork 実行では会話履歴が見えない。親は対象ファイルと意図を ARGUMENTS で渡す（未指定時は dirty 全体を対象にするが、意図不明な並行変更は保留）。1 論理グループ = 1 コミットで順番に積む。worktree 操作・隔離判断は `git-worktree` 担当。

## ワークフロー

1. 変更把握: `git status`、`git diff --name-only`、`git diff --cached --name-only`、`git diff -- <non-env paths>` で dirty / staged / untracked 全件を把握する。`.env*` と secret 疑いファイル（staged / untracked / サブディレクトリ含む）は差分本文を読まず「環境ファイルの安全検査」へ回す。
2. スタイル確認: `git log --oneline -10` で Conventional Commits（type / scope / 言語）の傾向に合わせる。
3. 論理グループ化: 優先順は (高) 機能・目的の一致 / 変更種別（設定・テスト・docs）→ (中) ディレクトリ・モジュール → (低) ファイル種別。1 ファイルに無関係変更が混在すれば hunk 分割（対話可なら `git add -p`、不可なら対象 hunk の patch を `git apply --cached`）。依存される側を先に並べる。未完成・意図不明は保留し理由を報告。
4. グループごとにコミット:
   - 明示ファイル指定で `git add <files...>` のみ（`git add -A` / `git add .` / `git add -u` / `git commit -a` 禁止）。
   - commit 直前に `git diff --cached --name-only` がグループと一致することを確認。自分が誤って stage したグループ外だけ `git restore --staged <file>` で外し、他セッション/親が積んだ staged hunk は外さず保留報告する。
   - メッセージは簡潔な変更記述のみ（署名・フッター不要）。hook が失敗または書換したら停止して報告（明示指示なく `--no-verify` 禁止）。
5. 完了確認: `git status` と `git log --oneline -<件数>` で意図したコミットと除外ファイル（名前・理由）を報告。

## 環境ファイルの安全検査

dirty な `.env*` は自動除外せず dotenvx 管理か判定する。どの段階でも secret の値・差分本文は出さず、ファイル名・key 名・管理方式・差分有無のみ扱う。

- `.envrc` / `.envrc.*` は direnv 構文を除外し、`export KEY=VALUE` / `KEY=VALUE`（変数参照・空値除く）のみ平文候補として検査する。
- 管理判定（補助）: `git ls-files -z --cached --others --exclude-standard -- ':(glob)**/.env*' | xargs -0 -r /usr/bin/grep -lE '^(DOTENV_PUBLIC_KEY(_[A-Z0-9_]+)?=|[A-Z0-9_]+=encrypted:)'`（現れない raw `.env` は stage しない）。
- 平文 secret 検査（正本は helper の終了コード）:

```bash
~/.agents/skills/atomic-commit/scripts/check-env-secrets.sh [<repo-root>]
```

- `exit 0`: 平文 secret 候補なし → コミット可
- `exit 1`: 候補あり → 標準出力の `<file>: <KEY>`（1 件 1 行）のみ報告し、stage / commit せず停止
- `exit 2`: 検査未完 / 未対応形式 → 理由を報告し、stage / commit せず停止

空出力でなく終了コードで判断する。キー名による推定のため検出漏れはあり得る（`DOTENV_PUBLIC_KEY*` と `encrypted:` 値は除外）。

- commit 対象の index を作業ツリーの変更で見落とさず、binary 属性や rename で追加行が消えても検査できるよう、index・作業ツリー・未追跡の各実体を独立に全文読む。
- 型変更（`T`）も列挙し、各版の実体で判定する。通常ファイル以外（symlink / gitlink）や未解決の競合は `2`。
- 通常の dotenv は `KEY=value`（キーは英数字と `_`）、任意の `export`、行頭と `=` 前後の空白、空行、`#` コメント行、CRLF に対応。単一・二重引用符はエスケープを飛ばして同じ行で閉じる場合のみ受理。閉じない引用、バッククォートで始まる値、先頭 BOM、NUL、不正な代入行は `2`。
