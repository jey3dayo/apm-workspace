---
name: linear-task-ops
description: "JEY workspace 固有の Linear 運用ルール: issue のプロジェクト自動ルーティング、ラベル/取引ログの書式、issue 上限と archive、ガードレール。CRUD 自体は Linear MCP tools を使い、MCP が使えない環境や MCP に無い操作のみ GraphQL スクリプトへフォールバックする。Use when creating or editing Linear tasks, choosing a project or label, archiving issues to free the plan's issue limit, or appending transaction logs (date/payment/price) to an existing issue."
---

# Linear Task Ops

開発作業の進捗・完了報告を書く場合は `dev-progress-report`。

## 役割分担と MCP 信頼性

- 読み取り: Linear MCP tools（`list_issues`, `get_issue`, `list_projects` 等）。MCP 利用可能時はスクリプトで再実装しない。
- 書き込み: APM 管理の `linear` MCP（`https://mcp.linear.app/mcp`）を優先し、`save_issue` / `save_comment` 直後に必ず `get_issue` で対象フィールド（project / labels / state / dueDate / 本文）を再取得・照合する。未反映フィールドだけ `scripts/linear_task.py`（GraphQL）で再実行し、未反映操作をユーザーへ報告する（アプリ側コネクタは挙動差あり）。
- MCP 未認証時: `mcp__linear__*` に `authenticate` しかないときは GraphQL へ逃げず、ユーザーに `/mcp` で `linear` を Authenticate してもらう（再起動不要で tool 出現。`mcp__linear__authenticate` 直接経路は不安定。claude.ai 側認証は実行中 Claude Code に反映されない）。
- GraphQL フォールバック（`scripts/linear_task.py`）: MCP 未接続・MCP に無い操作（archive / customView）・MCP 書込未反映時のみ使用。トークンは `LINEAR_API_KEY` / `LINEAR_TOKEN` / `LINEAR_ENV_FILE`（`~/.config` は `dotenvx run -q -f .env.secrets -- python3 <script>`）。

## Project Routing（team `JEY`）

プロジェクト ID 一覧は `references/linear-projects-jey.md`。判定順: (1) リポジトリ名明示 → 対応プロジェクト（会社 repo は `list_projects` 確認） (2) 下表で明確一致 → そのプロジェクト (3) 複数該当/不明 → 候補提示し確認 (4) 非該当 → `workbench` を既定提案し確認。

- `finance`: 決済・サブスク・固定費・ポイ活・請求（支出・決済手段そのものが主題）
- `household`: 住宅・保険・税・育児・光熱・車・通信契約（生活基盤の意思決定・手続きが主題）
- `labs`: 学習・調査・技術検証・個人開発実験・homelab / k3s
- `GBF`: ゲーム・グラブル全般
- `workbench`: 会社雑務・その他個人タスク

## ラベル・ビュー・書式

- ラベル（実在一覧は `references/linear-labels-jey.md`）: `term:*`（周期）と `Bug` / `Feature` / `Improvement`（開発種別）のみ。緊急度・重要度は Priority を使い（未確定は No priority のまま着手前に確定）、`retiredAt` ラベルは付け直さない。新規ラベルは絞込用途の明示時のみ。
- 共有ビュー: `code`/`work`/`life`（同名 project label）、今月のルーティーン（`term:monthly` 未完了）、期限が近いもの（7 日以内・超過含む未完了）、お金の損が出るもの（`finance` × Priority High 以上未完了）、開発の Bug（`code` × `Bug` 未完了）、Priority 未判定（未設定未完了）、Inbox（Done/Canceled 以外）。作成・編集は GraphQL `customViewCreate` / `customViewUpdate`（`filterData` / `projectFilterData`、`teamId`、`shared: true`、`icon` 省略、作成後読み戻し）。
- 書式: 取引ログは 1 行 1 レコード（`YYYY-MM-DD | 支払い手段 | 金額`）。本文の散文期限は `dueDate` へ反映。PR は完全 URL `[owner/repo#NN](https://github.com/owner/repo/pull/NN)`（`#NN` 単独は別 repo 誤リンク恐れ）。`get_issue` の `<pull-request>`/`<issue>` 表示タグを patch anchor に使わず平文で `replace_range` する。

## issue 上限と archive

Free プランは非アーカイブ 250 件上限。常設（In Progress）プロジェクトは auto-archive が効かないため、完了・Canceled を `scripts/linear_task.py archive --team KEY --closed-older-than DAYS` で手動 archive する（復元: `unarchive --issue JEY-NNN`）。

- 先に `--dry-run` で件数・一覧を提示しユーザー了承後に実行する。
- 親 archive は未完了子を巻き込むため、未完了子を持つ親は除外し実行後に「未完了かつ archived」を照会・巻き込みは `unarchive` で戻す。GraphQL 書込直後の再取得は数秒待つ。
- 未完了の整理候補は更新停止日数や完了条件欠如など根拠を添える（メモ・読書リストという種別だけで候補にしない）。

## Guardrails

- 書込前にチームの state 名を解決し、細かい書込を繰り返さず 1 回の update / comment にまとめる。トークンを出力しない。
- GitHub 連携: branch 名・PR タイトルの issue ID や `Fixes JEY-NNN` でマージ時自動 Done になる。一部のみ片付ける PR は ID を branch/タイトルに入れず本文へ `Part of JEY-NNN` 等の non-closing magic word を使い、マージ後は `get_issue` で state を確認する。
- 書込後は必ず再取得して反映を確認してから完了報告する。
