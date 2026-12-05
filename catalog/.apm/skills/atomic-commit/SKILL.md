---
name: atomic-commit
model: sonnet
context: fork
agent: general-purpose
background: false
description: >
  ユーザーがコミット実行を依頼したとき（`commit`、「コミット」、「最小単位でコミット」、`atomic commit`）、
  未コミットで残った変更をまとめるよう依頼したとき、コミットと push をあわせて依頼したとき、
  または dotenvx-managed `.env*` を含むコミット計画を依頼したときに使用する。
  push 単独、PR 作成、ブランチ作成は扱わず、コミット分割とメッセージ作成に範囲を絞る。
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
~/.agents/skills/atomic-commit/scripts/check-env-secrets.sh
```

- `exit 0`: 平文 secret 候補なし → コミット可
- `exit 1`: 候補あり → stage せず `<file>: <KEY>` を報告して停止
- `exit 2`: 検査未完 / 未対応形式 → stage せず理由を報告して停止

重要契約: 空出力を安全の根拠にしない（`0` と `2` を必ず終了コードで区別する）。helper は index・working tree・untracked を独立にファイル全文解析する（`DOTENV_PUBLIC_KEY*` と `encrypted:` 値は除外）。受理・拒否形式の正本は helper の header コメント（`tests/check-env-secrets.bats` で固定）にあり、ここには写さない。
