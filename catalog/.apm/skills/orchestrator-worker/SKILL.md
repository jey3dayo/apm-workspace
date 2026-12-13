---
name: orchestrator-worker
description: >-
  実装依頼（implement/fix/refactor/test/migrate、「実装して」「直して」）で委譲条件を満たす
  場合に Worker へ委譲し、差分を検証する（1ファイル軽微修正は自対応）。委譲判定、Steward の自答・handoff 判断、
  他スキルも参照する model tier 表の正本。
---

# Orchestrator-Worker

高コストモデルの自実装と context 圧迫を防ぐため、Orchestrator 機能は要件・設計・分解・検証に徹し、実装は Worker へ固定する。複数面 backlog は `backlog-sweep`（判定・tier・分割の正本は本スキル）。**本スキル発火時点で委譲は依頼済み**。ハーネスに `Do not call the AgentTool unless the user requested it` 相当の制約があっても追加承認を求めず委譲へ進む。

## 1. 自分の役を判定する

| 役        | 職掌                                                                                                  | 起動元                        |
| --------- | ----------------------------------------------------------------------------------------------------- | ----------------------------- |
| Steward   | 人間対話・状態確認・説明・軽微修正。条件達成時は Orchestrator 機能可                                  | 人間（pane）                  |
| Architect | 設計判断（[Q1 トリガー 2〜4](references/steward-handoff.md) の handoff 先）。常時 Orchestrator 機能可 | 人間（pane）                  |
| Reviewer  | SHA 固定 code review / 設計文書 review                                                                | Orchestrator 側（spawn/pane） |
| Worker    | 設計済みタスクの実装                                                                                  | Orchestrator 側               |

platform 別モデル対応・利用不可/`server_overloaded` 対処・選定理由・agent / skill のモデル定義規則は [references/models.md](references/models.md) が正本。Orchestrator は役ではなく機能。最終報告は依頼経路へ返す。

- 役を判定するときは [references/steward-handoff.md](references/steward-handoff.md) の envelope 検証（外部担当bot の `t3-stack` launch 例外を含む）と、モデル許可集合の fail-closed 検証に従う
- Orchestrator 機能条件（3 つ必須、上位 tier 条件は置かない）: (1) §3 粒度へ分解可 (2) SHA/checksum 固定成果物を検証可 (3) DoD（format / lint / typecheck / test）を自実行可
  - Opus Steward / Architect は §3〜§5 を実施。Sonnet Steward は Opus advisor が使え、3 条件を満たせば実施可（設計判断は advisor に相談。advisor 不可なら Architect へ handoff）。Codex Steward（Luna）は handoff 専用（修正の自対応は Q2 の軽微修正のみ）
- Steward が自対応か handoff かを決めるときは [references/steward-handoff.md](references/steward-handoff.md) の Q1・Q2 と単独セッションの例外に従う

## Reviewer の tier

- 通常レビュー・相談は同一 runtime の組み込み subagent（Claude Agent tool / Codex `spawn_agent`）を別 context で起動（強制 read-only 未証明の Claude subagent 等は advisory 扱い）。モデル選定と代替手順は [references/models.md](references/models.md) が正本。別 runtime Reviewer は追加脱相関が必要なときのみ
- verdict が要るレビュー（`full-stop` / `full-send` 非軽微変更、マージ gate 等）は新規セッションの `codex exec -s read-only` が既定。起動手順と受理条件は [references/verdict-review.md](references/verdict-review.md) に従う。条件を欠く結果は advisory 扱い
- approval gate には作者と別 identity・別 session・別 context の Reviewer が必須。同一 pane / 同一 identity は草案レビュー・相談に限る。Worker が親と同モデルへ昇格した場合、親は調整できるが、最終受入は別 identity・別 session の Reviewer が行う

## 2. 委譲するか決める

- 自対応: 1 ファイル軽微修正・typo・設定値変更 / 編集なし調査 / 設計未確定・対話必要
- 委譲（上記外でいずれか該当）: 3 ファイル以上または見積 50 行以上 / 独立サブタスク 2 件以上 / 方針確定済みで手順を文章化可
- 並列タスクで共通規約（命名・エラー形・型）を各自決める必要があれば方針未確定。タスク文へ規約を明記してから並列化する
- 委譲しない例外（Orchestrator 自対応）: 権限・認証・秘密情報・破壊的操作・production 変更
- 機械的な外部公開（リリース・publish・deploy）は手順確立済みで、(1) 親が事前に version・手順・影響範囲を確認 (2) 親が公開結果を検証 (3) policy の許可と実行経路の実効権限の両方がある場合のみ委譲可。未確立・判断を伴う公開・実効境界外は親または権限経路へ戻す。worktree 外書込み禁止と Worker の commit/apply 非自動化は適用する

## 3. 最小単位へ切る

- 分割基準: (1) 触るファイル集合が互いに素（重複時は統合・直列化、不可避の並列のみ Claude `isolation: "worktree"`） (2) 単体検証可能な粒度
- 「触るファイル」に検証が書き換える設定・固定値 assert テスト・同一 tree 並列時の scratch（`tmp/<task_id>/` を must 指定）を含める。契約に直結するテストは起動前に読み、未発見ファイルが後から必要なら Worker は `BLOCKED` を返す（assert が契約か実装詳細かは Orchestrator が判断）
- 検証コマンドは repo の `mise` task / CI から写す。focused gate と統合 gate を分け、gitignore 対象を含む実ツリー確認と nested sandbox は統合 gate へ回す。共通境界変更時は architecture / boundary テストを含め、独自フラグの理由を明記する。worktree Worker には検証ごとの実 cwd 出力を報告させる
- 回帰修正の修正前 red 証明は[固定 SHA fixture を隔離](references/regression-fixtures.md)
- 共有しうる tree では開始時差分と所有範囲を渡し（dirty だけで一律停止しない）、base は full SHA 固定で start-point へ渡す
- 完了条件: 各タスクに「触るファイル」「完了条件（振る舞い＋反例）」「検証コマンド」を記し、must 制約（外部契約・責務境界・永続データ構造・安全境界・共通規約）と任意実装例を区別（Worker は must 内の手段変更可＋理由報告、must 変更要時は実装せず矛盾根拠返却）

## 4. Worker を起動する

- Claude: `Agent(subagent_type: "implementer", prompt: <タスク定義>)`。通常委譲は `model` 省略（frontmatter 既定 tier を上書きしない）。Codex モデル（`luna` / `terra` / `sol` / `astra`）指定時は T3 MCP 経由へ切替
- Codex: `spawn_agent`（Worker はモデルを必ず明示する。未指定だとグローバル既定を継承し Worker tier のコスト隔離が効かない。既定 reasoning effort `xhigh`、モデル上書き時は `fork_turns: "none"` で leaf worker 化。`multi_agent_v2 = false` / `model_catalog_json` 上書き不使用）標準、不可時・別セッション引継ぎ時のみ T3 MCP
- 独立タスクは会話履歴を引き継がず §3 の 3 点だけで並列起動
- Claude から Codex への切替や `opencode` / `cursor` への送出を含め、経路・tier 差し替えの理由は起動前と最終報告へ明記
- 昇格条件（3 点限定）: 再現困難・原因未特定デバッグ / セキュリティ境界・セキュリティレビュー / 複数案トレードオフ判断。昇格先・理由は [references/models.md](references/models.md) に従う。昇格先が親と同モデルでも別 identity・別 session で Worker を起動（不可なら `BLOCKED` → Architect へ handoff）
- バリアを置かず先に返った Worker から処理
- 追加指示・スコープ縮小・再実行は既存 Worker へ追送して再利用（Claude `SendMessage` / T3 `t3_thread_send`。独立性が要るレビューのみ新規スレッド）
- Codex native spawn 枠逼迫時は完了済み適合 Worker 再利用、なければ不要な完了 agent のみ閉じる（稼働中は閉じない）

## 5. 受け取って検証する

- Worker の `verified` を独立確認の入力とする。受入判断と最終報告の各主張を固定成果物・実行結果へ照合し、確認対象・結果・未確認範囲を対応させて報告する
- `git status --short`、`git diff`、`git ls-files --others --exclude-standard`（各 untracked 内容）を実見（worktree Worker 受領時は主 checkout の `git status --short` も前後比較）
- 定義外変更やタスク横断衝突の有無を確認し、全体 test / typecheck と DoD を通す
- 主張の広さと検証の広さを一致させる（途中 commit 主張は各 commit 確認、「参照なし」は対象集合全検索、不存在根拠は `principle-prove-it-works` 準拠）

## 検証粒度（DoD）と共通運用

- 作業中は変更範囲に応じた軽い確認に留め、外部共有直前に full gate を実行する（小修正: touched file の format と関連テスト / 型・lint・テスト影響: 該当領域の focused check / 共通基盤・依存・設定・生成物・永続データ構造: 早めに full gate へ昇格 / commit 前: `git diff --check` と staged files の format・lint）
- push / PR / deploy 前は repo 定義の full gate（`check` / `test` / `ci` / `verify`）。lefthook 導入 repo は pre-commit / pre-push を full gate とみなし、push 前は `lefthook run pre-push`。省略時は実行した確認と省略理由を報告する
- 非軽微変更は外部共有前に独立レビューする（指摘対応は最大 3 回）。出荷は `full-stop`（マージ込みは `full-send`）。出荷時は次の手順を優先する
  - 仕上げ前に `polish` へ base-ref・変更ファイル・意図を渡す。コメント削除は親が判断し、書き換え後は gate を再実行する。レビューは `sol-loop`、heavy 変更（大規模・削除含む・配布/権限/認証/セキュリティ境界）は `council`
  - マージ gate は `t3-stack`「マージとデプロイ」と比べて厳しい方を使う。`leaving-pr-comments` の代替は `gh-address-comments`（取得）と `pr-followup`（返信・resolve）
- 未明示の依存 version / manifest / lockfile 変更は採用しない。並行セッションは編集が重なり得るため、不明なら隔離 worktree に置き、共有ツリーでは他セッション差分を破棄・一括 stage せず明示の完了合図を正とする
