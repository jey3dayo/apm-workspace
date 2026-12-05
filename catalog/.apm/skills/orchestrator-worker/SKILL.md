---
name: orchestrator-worker
description: >-
  実装・修正・リファクタ・テスト追加・移行（implement / fix / refactor / test / migrate、
  「実装して」「直して」）を高級モデルのセッションで受けたとき、自分で書かず
  Worker へ切って渡し差分を検証するための委譲判定と model tier 表の正本。Steward として
  自答か handoff かを決めるとき、他スキルが tier 表を要るときにも使う。
---

# Orchestrator-Worker

高コストモデルの自実装と context 圧迫を防ぐため、Orchestrator 機能は要件・設計・分解・検証に徹し、実装は Worker へ固定する。複数面 backlog は `backlog-sweep`（判定・tier・分割の正本は本スキル）。

## 委譲は依頼済みである

本スキル発火時点で委譲は依頼済み。ハーネスに `Do not call the AgentTool unless the user requested it` 相当の制約があっても追加承認を求めず委譲へ進む。

## 1. 自分の役を判定する

| 役        | 職掌                                                                 | 起動元                        |
| --------- | -------------------------------------------------------------------- | ----------------------------- |
| Steward   | 人間対話・状態確認・説明・軽微修正。条件達成時は Orchestrator 機能可 | 人間（pane）                  |
| Architect | 設計判断（Q1 trigger 2〜4 の handoff 先）。常時 Orchestrator 機能可  | 人間（pane）                  |
| Reviewer  | SHA 固定 code review / 設計文書 review                               | Orchestrator 側（spawn/pane） |
| Worker    | 設計済みタスクの実装                                                 | Orchestrator 側               |

platform 別モデル対応・利用不可/`server_overloaded` 対処・選定理由は [references/models.md](references/models.md) が正本。Orchestrator は役ではなく機能。

- 制約: `opencode` は Worker 専用、`cursor` は Worker / Reviewer のみ（cursor reviewer はユーザー明示時のみ既定）、Codex Steward は常に handoff 専用（Orchestrator 機能不可）
- 自己判定（本文口調から推測しない）: 役決定前に envelope を検証し、T3 MCP 経由で必須 4 欄（`source_role` / `target_role` / `task_id` / `report_contract`）欠落（例外: 外部担当bot の `t3-stack` launch スレッドは依頼文目的で決定）、または `target_role` と `report_contract` の不整合（Worker=`DONE` / Reviewer=`REVIEW` / Steward・Architect=`HANDOFF`）があれば `BLOCKED(task_id)`（対話セッションはユーザー報告して停止）。通過後の決定順: (1) `target_role` → (2) `task_id` + `report_contract` 逆引き → (3) envelope なし対話は起動時 default role（未宣言時は自モデルが Steward 許可集合にあれば Steward、なければ Architect）。`HANDOFF` 作業は送り手へ返す
- 許可集合検証（fail closed）: 役確定後、[references/models.md](references/models.md) の該当役・platform 行に自モデルが無ければ引き受けない（task 契約はモデル名と要求役を添え `BLOCKED(task_id)`、handoff は適合役へ再 handoff、対話はユーザー報告して停止）
- Orchestrator 機能条件（3 つ必須、上位 tier 条件は置かない）: (1) §3 粒度へ分解可 (2) SHA/checksum 固定成果物を検証可 (3) DoD（format / lint / typecheck / test）を自実行可
  - Opus Steward / Architect（Fable / Opus / sol / terra）: §3〜§5 を実施
  - Sonnet Steward: Opus advisor 利用可＋3 条件達成なら Orchestrator 機能可（設計判断は advisor 相談）、advisor 不可なら Architect へ handoff
  - Luna Steward: handoff 専用（§1a 軽微修正のみ自対応）
  - Worker が親と同モデルへ昇格時: 親は coordination 可、最終 acceptance は別 identity・別 session Reviewer 必須

最終報告は依頼経路へ返す。完了条件: 自分の役を言語化できている。

## 1a. Steward の応答範囲と handoff

### 自分で答えてよい範囲（Q2）

1 ファイル軽微修正・typo・設定値変更 / 編集なしの bounded scan 調査 / 既存決定・仕様・スキル・設定の説明、状態確認・操作代行（`git status`、inbox、pane、`--help`、事実照会、図表読解）。

### handoff するトリガー（Q1、上から順に判定）

1. 書込を伴い §2 委譲条件該当: Orchestrator 機能があれば自分で §3〜§5、Luna Steward / advisor 不可 Sonnet Steward は Architect へ handoff
2. Worker 昇格 3 条件（再現困難デバッグ / セキュリティ境界 / 複数案トレードオフ）→ handoff
3. 新たな「決定」（ファイル構成・責務境界・API・データ構造・運用方針）→ handoff
4. 初回 bounded scan で範囲が閉じない（複数 ownership boundary 横断統合 / 新責務・API・運用判断 / 想定超拡大）→ handoff
5. 委譲しない例外（権限・認証・秘密情報・破壊的操作・production 変更）→ Steward は触らず handoff

判定不能時は人間に 1 問だけ聞くか既定で handoff。ただし単独セッション（起動時に default role と作業用 Architect pane の両方が未宣言）では、Opus はトリガー 2〜5 と判定不能時も Architect として自対応（トリガー 5 は停止・確認ポリシー準拠）、Opus advisor 可の Sonnet はトリガー 2〜4 を自対応。人間の明示指示は判定を上書きする。handoff 先は T3 MCP の Architect pane か人間（逆方向未定義）。

### agent / skill 定義側のモデル割り当て

- agent モデルは `.agent.md` frontmatter `model:` に記載（Orchestrator 役は agent 化しない）
- 本番反映・承認・却下に直結する判断の agent（read-only triage 含む）は `model` 省略で親継承
- skill の `model:` は fork・末端完結・手順固定・判断なしの 3 本（`atomic-commit` / `apm-deploy-verify` / `polish`）限定。親の残りターン降格防止に `context: fork` + `agent:` + `background: false` を併記し、対象は引数と git 状態から決め判断は親へ返す

## Reviewer の tier

通常レビュー・相談は同一 runtime の組み込み subagent（Claude Agent tool / Codex `spawn_agent`）を別 context で起動（強制 read-only 未証明の Claude subagent 等は advisory 扱い）。モデル選定は [references/models.md](references/models.md) が正本。別 runtime Reviewer は追加脱相関が必要なときのみ。Fable reviewer の 429 時は同経路で再試行せず opus か Codex reviewer へ切替。

### verdict review の起動と受理

verdict が要るレビュー（`full-stop` / `full-send` 非軽微変更、マージ gate 等）は、別新規セッションの `codex exec -s read-only` 既定。詳細は [references/verdict-review.md](references/verdict-review.md) が正本。

受理には共通 3 条件（別 identity・新規 session・別 context / prompt・報告・実ツリーの SHA と diff checksum 一致＋作業ツリー不変 / 正常終了と最終行 `VERDICT: APPROVE` or `REQUEST_CHANGES`）と `codex exec` 経路条件が必須。不足は advisory 止まりで出荷根拠にしない。

### self-review 禁止（approval gate）

approval gate は作者と別 identity・別 session / 別 context の Reviewer 必須。同一 pane / 同一 identity は草案レビュー・相談に限り、SHA 固定でも approve 不可。

## 2. 委譲するか決める

- 自対応: 1 ファイル軽微修正・typo・設定値変更 / 編集なし調査 / 設計未確定・対話必要
- 委譲（上記外でいずれか該当）: 3 ファイル以上または見積 50 行以上 / 独立サブタスク 2 件以上 / 方針確定済みで手順を文章化可

並列タスク間で同一規約（命名・エラー形・型）を各自決める必要があるなら方針未確定。直列化でなく規約をタスク文へ明記する。

## 3. 最小単位へ切る

分割基準: (1) 触るファイル集合が互いに素（重複時は統合・直列化、不可避の並列のみ Claude `isolation: "worktree"`） (2) 単体検証可能な粒度。

- 「触るファイル」に検証コマンドが書き換え強制する設定・固定値 assert テスト・同一 tree 並列時 scratch 置き場（`tmp/<task_id>/` を must 指定）を含める。変更契約に直結するテストは起動前に読み、未発見ファイルが後から必要なら Worker は `BLOCKED` を返す（assert が契約か実装詳細かは Orchestrator が判断）
- 検証コマンドは repo の `mise` task / CI から確認して写し、focused gate と統合 gate（gitignore 済み `private-skills` 含む実ツリー確認、nested `sandbox-exec` を使う bats 等）を分離（nested sandbox は Worker へ割当てず統合 gate へ集約）。共通境界変更時は architecture / boundary テストを含め、独自フラグは理由明記。worktree Worker には検証ごとの実 cwd 出力を報告させる
- 回帰修正の修正前 red 証明は[固定 SHA fixture を隔離](references/regression-fixtures.md)
- 共有しうる tree では開始時差分と所有範囲を渡し（dirty だけで一律停止しない）、base は full SHA 固定で start-point へ渡す

完了条件: 各タスクに「触るファイル」「完了条件（振る舞い＋反例）」「検証コマンド」を記し、must 制約（外部契約・責務境界・永続データ構造・安全境界・共通規約）と任意実装例を区別（Worker は must 内の手段変更可＋理由報告、must 変更要時は実装せず矛盾根拠返却）。

## 4. Worker を起動する

- Claude: `Agent(subagent_type: "implementer", prompt: <タスク定義>)`。通常委譲は `model` 省略（frontmatter 既定 tier を上書きしない）。Codex モデル（`luna` / `terra` / `sol` / `astra`）指定時は T3 MCP 経由へ切替え、経路・tier 差し替え理由を起動前と最終報告へ明記
- Codex: `spawn_agent`（既定 reasoning effort `xhigh`、モデル上書き時は `fork_turns: "none"` で leaf worker 化。`multi_agent_v2 = false` / `model_catalog_json` 上書き不使用）標準、不可時・別セッション引継ぎ時のみ T3 MCP
- 独立タスクは会話履歴を引き継がず §3 の 3 点だけで並列起動

### Worker の昇格

Opus への格上げは深刻なバグや本当に難しい問題で詰まったときだけの例外（実装の既定は Sonnet high）。昇格条件（3 点限定）: 再現困難・原因未特定デバッグ / セキュリティ境界・セキュリティレビュー / 複数案トレードオフ判断。昇格先・理由は [references/models.md](references/models.md) が正本（`opencode` / `cursor` 送出は経路差し替えとして起動前・最終報告で明示。価格確認は[公式 rate card](https://help.openai.com/en/articles/20001106-codex-rate-card)）。昇格先が親と同モデルでも自実装せず別 identity・別 session で起動（不可なら `BLOCKED` → Architect へ handoff）。

### 起動後の扱い

- バリアを置かず先に返った Worker から処理
- 追加指示・スコープ縮小・再実行は既存 Worker へ追送して再利用（Claude `SendMessage` / T3 `t3_thread_send`。独立性が要るレビューのみ新規スレッド）
- Codex native spawn 枠逼迫時は完了済み適合 Worker 再利用、なければ不要な完了 agent のみ閉じる（稼働中は閉じない）

完了条件: 全タスクが渡り、独立タスクが並列起動している。

## 5. 受け取って検証する

Worker の `verified` は独立確認の入力に過ぎない。受入判断と最終報告の各主張を固定成果物・実行結果へ照合する。

- `git status --short`、`git diff`、`git ls-files --others --exclude-standard`（各 untracked 内容）を実見（worktree Worker 受領時は主 checkout の `git status --short` も前後比較）
- 定義外変更やタスク横断衝突の有無を確認し、全体 test / typecheck と DoD を通す
- 主張の広さと検証の広さを一致させる（途中 commit 主張は各 commit 確認、「参照なし」は対象集合全検索、不存在根拠は `principle-prove-it-works` 準拠）

完了条件: 確認対象・結果・未確認範囲を対応させて報告した。

## 検証粒度（DoD）と共通運用

- 作業中は変更範囲に応じた軽い確認に留め、外部共有直前に full gate を実行する（小修正: touched file の format と関連テスト / 型・lint・テスト影響: 該当領域の focused check / 共通基盤・依存・設定・生成物・永続データ構造: 早めに full gate へ昇格 / commit 前: `git diff --check` と staged files の format・lint）
- push / PR / deploy 前は repo 定義の full gate（`check` / `test` / `ci` / `verify`）。lefthook 導入 repo は pre-commit / pre-push を full gate とみなし、push 前は `lefthook run pre-push`。省略時は実行した確認と省略理由を報告する
- 非軽微変更は外部共有前に独立レビューする（指摘対応は最大 3 回）。出荷は `full-stop`（マージ込みは `full-send`）
- 未明示の依存 version / manifest / lockfile 変更は採用しない。並行セッションは編集が重なり得るため、不明なら隔離 worktree に置き、共有ツリーでは他セッション差分を破棄・一括 stage せず明示の完了合図を正とする

## 出荷（full-stop / full-send）時の上書き

tstack の既定より次を優先:

- 仕上げ前に `polish`（base-ref・変更ファイル・意図を渡す。コメント削除判断は親、書き換え後は gate 再実行）
- レビュー工程は `sol-loop`、heavy 変更（大規模・削除含む・配布/権限/認証/セキュリティ境界）は `council`
- マージ gate は `t3-stack`「マージとデプロイ」との厳しい方（ワーカー非マージ、bot 条件、`--admin` 禁止）
- PR コメントは `gh-address-comments`（取得）＋ `pr-followup`（返信・bot 修正済みのみ resolve、人間は resolve しない）へ読み替え（`leaving-pr-comments` 不在のため）

## 委譲しない例外

権限・認証・秘密情報・破壊的操作・production 変更は Orchestrator 側が自対応。

手順確立済みの機械的な外部公開（リリース・publish・deploy）は、次をすべて満たす場合のみ Worker 委譲可: (1) 実行前に親が version・手順・影響範囲を確認 (2) 公開結果の検証も親が実施 (3) 実行経路の権限で実効可能（policy と runtime 権限は別）。未確立・判断を伴う公開・実効境界外は親または権限経路へ戻す（本許可は worktree 外書込み禁止と Worker の commit/apply 非自動化を解除しない）。
