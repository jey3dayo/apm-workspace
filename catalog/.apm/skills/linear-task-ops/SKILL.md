---
name: linear-task-ops
description: >-
  Linear の issue/task 作成・編集、project/label 選択、プラン上限に応じた archive、
  transaction log 記録。CRUD は Linear MCP 優先。未認証なら迂回せず認証を依頼し、GraphQL 条件は本文に従う。
---

# Linear Task Ops

開発作業の進捗・完了報告を書く場合は `dev-progress-report`。

## 役割分担と MCP 信頼性

- 読み取り: Linear MCP tools（`list_issues`, `get_issue`, `list_projects` 等）。MCP 利用可能時はスクリプトで再実装しない。
- 書き込み: APM 管理の `linear` MCP（`https://mcp.linear.app/mcp`）を優先し、`save_issue` / `save_comment` 直後に必ず `get_issue` で対象フィールド（project / labels / state / dueDate / 本文）を再取得・照合する。未反映フィールドだけ `scripts/linear_task.py`（GraphQL）で再実行し、未反映操作をユーザーへ報告する（アプリ側コネクタは挙動差あり）。
- MCP 未認証時: `mcp__linear__*` に `authenticate` しかないときは GraphQL へ逃げず、ユーザーに `/mcp` で `linear` を Authenticate してもらう（再起動不要で tool 出現。`mcp__linear__authenticate` 直接経路は不安定。claude.ai 側認証は実行中 Claude Code に反映されない）。
- GraphQL フォールバック（`scripts/linear_task.py`）: MCP 未接続・MCP に無い操作（archive / customView）・MCP 書き込み未反映時のみ使用。認証情報は利用者の環境で管理する。

## Project Routing

プロジェクト・ラベルの対応表は利用者の非公開の環境（例: ローカルの `references/`）に置く。対応表がなければ Linear のプロジェクト一覧（`list_projects`）とラベル一覧を直接確認する。

1. リポジトリ名が明示されていれば、対応するプロジェクトを優先する。
2. それ以外は課題の主題とプロジェクトの用途を照合し、明確に一致するものを選ぶ。
3. 複数該当する場合や判断できない場合は候補を提示して確認する。該当なしの場合はチームの既定のプロジェクトがあれば提案し、登録先を確認する。

## ラベル・ビュー・書式

- ラベル: 対象チームの一覧と対応表を確認し、用途に合う既存ラベルを使う。緊急度・重要度は Priority で表し、未確定なら No priority のまま着手前に確定する。新規ラベルは絞り込み用途が明示された場合のみ作成する。
- 共有ビュー: 対象チームのプロジェクト、ラベル、状態、期限などから絞り込み条件を決める。作成・編集は GraphQL `customViewCreate` / `customViewUpdate`（`filterData` / `projectFilterData`、`teamId`、`shared: true`、`icon` 省略、作成後読み戻し）。
- 書式: 取引ログは 1 行 1 レコード（`YYYY-MM-DD | 支払い手段 | 金額`）。本文の散文期限は `dueDate` へ反映。PR は完全 URL `[owner/repo#NN](https://github.com/owner/repo/pull/NN)`（`#NN` 単独は別 repo 誤リンク恐れ）。`get_issue` の `<pull-request>`/`<issue>` 表示タグを patch anchor に使わず平文で `replace_range` する。

## issue 上限と archive

Free プランは非アーカイブ 250 件上限。常設（In Progress）プロジェクトは auto-archive が効かないため、完了・Canceled を `scripts/linear_task.py archive --team KEY --closed-older-than DAYS` で手動 archive する（復元: `unarchive --issue ABC-123`）。

- 先に `--dry-run` で件数・一覧を提示しユーザー了承後に実行する。
- 親 archive は未完了子を巻き込むため、未完了子を持つ親は除外し実行後に「未完了かつ archived」を照会・巻き込みは `unarchive` で戻す。GraphQL 書き込み直後の再取得は数秒待つ。
- 未完了の整理候補は更新停止日数や完了条件欠如など根拠を添える（メモ・読書リストという種別だけで候補にしない）。

## Guardrails

- 書き込み前にチームの state 名を解決し、細かい書き込みを繰り返さず 1 回の update / comment にまとめる。トークンを出力しない。
- GitHub 連携: branch 名・PR タイトルの issue ID や `Fixes ABC-123` でマージ時自動 Done になる。一部のみ片付ける PR は ID を branch/タイトルに入れず本文へ `Part of ABC-123` 等の non-closing magic word を使い、マージ後は `get_issue` で state を確認する。
- 書き込み後は必ず再取得して反映を確認してから完了報告する。
