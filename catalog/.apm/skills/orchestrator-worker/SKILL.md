---
name: orchestrator-worker
description: >-
  実装・修正・リファクタ・テスト追加・移行（implement / fix / refactor / test / migrate、
  「実装して」「直して」）を高級モデルのセッションで受けたとき、自分で書かず
  Worker へ切って渡し差分を検証するための委譲判定と model tier 表の正本。Steward として
  自答か handoff かを決めるとき、他スキルが tier 表を要るときにも使う。
---

# Orchestrator-Worker

高級モデルが直接実装すると単価の無駄になり、Orchestrator の context を実装詳細で埋める。Orchestrator 機能は要件・設計・分解・検証だけを担い、実装は Worker へ固定する。複数面の backlog 一括処理は `backlog-sweep`（判定・tier・分割基準は本スキルが正本）。

## 委譲は依頼済みである

このスキルが発火した時点で、ユーザーは委譲を依頼している。ハーネスの `Do not call the AgentTool unless the user requested it` 相当の制約がある場合も依頼済みとみなし、追加承認を求めず委譲へ進む。

## 1. 自分の役を判定する

| 役        | 職掌                                                                               | 起動元                                     |
| --------- | ---------------------------------------------------------------------------------- | ------------------------------------------ |
| Steward   | 人間との対話・状態確認・説明・軽微修正。許可条件を満たせば Orchestrator 機能も担う | 人間（pane）                               |
| Architect | 設計判断（Q1 trigger 2〜4 の handoff 先）。常に Orchestrator 機能を担える          | 人間（pane）                               |
| Reviewer  | SHA 固定 code review / 設計文書 review                                             | Orchestrator 機能側（spawn / pane 両方可） |
| Worker    | 設計済みタスクの実装                                                               | Orchestrator 機能側                        |

**各役割の platform 別モデル対応・利用不可時 / `server_overloaded` 時の対処・選定理由は [references/models.md](references/models.md) が正本。** 「Orchestrator」は役ではなく機能であり、下の条件を満たす Steward / Architect が担う。

### 制約

- `opencode`: Worker 専用
- `cursor`: Worker / Reviewer のみ（Orchestrator 機能不可）。cursor reviewer はユーザーが cursor 経路を明示したときだけ既定
- Codex Steward: 明示ポリシーとして常に Orchestrator 機能を持たない（handoff 専用）

### 自己判定規則（本文から推測しない）

役は受け取った envelope で決め、本文の口調から推測しない。役を決める前に envelope を検証し、次のいずれかなら `BLOCKED(task_id)`（対話セッションならユーザー報告して停止）:

- T3 Code（T3 MCP）経由で必須 4 欄（`source_role` / `target_role` / `task_id` / `report_contract`）が欠けている（例外: 外部担当bot が T3 で launch した `t3-stack` 形式のスレッドは対象外で、依頼文の目的から役を決める）
- `target_role` と `report_contract` が対応表（Worker=`DONE` / Reviewer=`REVIEW` / Steward・Architect=`HANDOFF`）に反する、または未定義

検証通過後の決定順: (1) envelope の `target_role` → (2) `task_id` + `report_contract` の逆引き → (3) envelope のない対話セッションは起動時の default role（未宣言なら自分のモデルが Steward 許可集合に入れば Steward、入らなければ Architect）。`HANDOFF` で受けた作業は完了後に送り手へ返す。

### 許可集合の検証（fail closed）

役確定後、自分のモデルが [references/models.md](references/models.md) の該当役割・platform 行にあるか確認し、無ければ引き受けない（task 契約はモデル名と要求役を添えて `BLOCKED(task_id)`、handoff は適合役へ再 handoff、対話セッションはユーザー報告して停止）。

### Orchestrator 機能を担う条件

次の 3 つをすべて満たすこと: (1) §3 の粒度（触るファイル / 完了条件 / 検証コマンド）へ分解できる (2) SHA / checksum で固定した成果物を検証できる (3) DoD（format / lint / typecheck / test）を自分で実行できる。「Worker より上の tier」を許可条件にしない（独立性は別 session・別 context で担保する）。

- Opus Steward / Architect（Fable / Opus / sol / terra）: 3 条件を満たし、実装依頼は §3 分割 → Worker 起動 → §5 検証 → 依頼元へ報告
- Sonnet Steward: Opus advisor 利用可かつ 3 条件を満たせば Orchestrator 機能を担える（設計判断は advisor へ相談）。advisor 不可なら Architect へ handoff
- Luna Steward: handoff 専用（§1a 軽微修正のみ自対応）
- Worker が親と同モデルへ昇格時: 親は coordination 可だが、最終 acceptance は作者と別 identity・別 session の Reviewer を必須とする

最終報告は依頼経路へ返す（人間直接は人間へ、handoff は送り手へ）。完了条件: 自分の役を言語化できている。

## 1a. Steward の応答範囲と handoff

### 自分で答えてよい範囲（Q2）

- 1 ファイルの軽微修正、typo、設定値変更
- 編集を伴わず下記トリガー 4 の bounded scan で閉じる調査・探索
- 既存の決定・仕様・スキル・設定の説明、状態確認・操作代行（`git status`、inbox、pane、`--help`、事実照会、図表読解）

### handoff するトリガー（Q1、上から順に判定）

1. 書込を伴い §2 の委譲条件に当たる: Orchestrator 機能を持てば自分で §3〜§5 を実施。Luna Steward または advisor 不可の Sonnet Steward は Architect へ handoff
2. 「Worker の昇格」3 条件のいずれか（再現困難なデバッグ / セキュリティ境界 / 複数案のトレードオフ）→ handoff
3. 成果物が新たな「決定」（ファイル構成・責務境界・API・データ構造・運用方針）→ handoff
4. 最初の bounded scan で範囲が閉じない（複数 ownership boundary 横断統合 / 新たな責務・API・運用判断が必要 / 想定より拡大）→ handoff
5. 委譲しない例外（権限・認証・秘密情報・破壊的操作・production 変更）→ Steward は触らず handoff（Orchestrator 機能側が対応）

判定不能時は人間に 1 問だけ聞くか既定で handoff（過小 handoff のコストが非対称に大きいため）。ただし **単独セッション**（起動時に default role と作業用 Architect pane の両方が宣言されていない場合）では、Opus はトリガー 2〜5 と判定不能時も Architect として自対応（トリガー 5 は停止・確認ポリシーに従い確認）、Opus advisor 利用可能な Sonnet はトリガー 2〜4 を自対応する。人間の明示指示（「執事で答えて」「アーキテクトへ」）は判定を上書きする。handoff は T3 MCP で Architect pane へ送るか人間へ返す（逆方向は未定義）。

### agent / skill 定義側のモデル割り当て

- agent のモデルは `.agent.md` frontmatter `model:` に書く。Orchestrator 役は agent 化しない
- 本番反映・承認・却下に直結する判断の agent（read-only triage 含む）は `model` を書かず親継承
- スキルの `model:` は fork 実行・末端完結・手順固定で判断を含まないもののみ（`atomic-commit` / `apm-deploy-verify` / `docs-manager` / `polish`）。親の残りターン降格を防ぐため `context: fork` + `agent:` + `background: false` を併記し、対象は引数と git 状態から決め判断は親へ返す

## Reviewer の tier

通常レビュー・相談は同一 runtime の組み込み subagent（Claude Agent tool / Codex `spawn_agent`）を作者と別 context で起動する（強制 read-only を証明できない Claude subagent 等は advisory 扱い）。**モデル選定は [references/models.md](references/models.md) が正本。** 差分作成 runtime と別 runtime の Reviewer は追加の脱相関が必要なときだけ選ぶ。Fable reviewer が 429 で失敗したら同経路で再試行せず opus か Codex reviewer へ切り替える。

### verdict review の起動と受理

verdict を要するレビュー（`full-stop` / `full-send` の非軽微変更、マージ gate 等）は、作者と別の新規セッションで起動する `codex exec -s read-only` を既定とする。**起動フラグ・diff 配置・境界検証の詳細は [references/verdict-review.md](references/verdict-review.md) が正本。**

受理には共通 3 条件（別 identity・新規 session・別 context / prompt・報告・実ツリーの SHA と diff checksum 一致＋作業ツリー不変 / 正常終了と最終行 `VERDICT: APPROVE` or `REQUEST_CHANGES`）と `codex exec` 経路条件をすべて満たす必要がある。条件不足は advisory 止まりで出荷根拠にしない。

### self-review 禁止（approval gate）

Architect / Worker の成果物の **approval gate は作者と別 identity・別 session / 別 context の Reviewer を必須** とする。同一 pane / 同一 identity での兼務は草案レビュー・相談に限り、SHA を固定しても approve を受理しない。

## 2. 委譲するか決める

次の順で判定し、根拠を宣言する。

- 自分で処理: 1 ファイル軽微修正・typo・設定値変更 / 編集なしの調査・探索 / 設計判断未確定またはユーザー対話が必要
- 委譲する（上記外でいずれか該当）: 3 ファイル以上または見積 50 行以上 / 独立サブタスク 2 件以上 / 設計方針確定済みで実装手順を文章化できる

並列タスク間で同じ規約（命名・エラー形・型設計）を各自が決める必要があるなら方針未確定。直列化でなく規約をタスク文に明記して渡す。

## 3. 最小単位へ切る

分割基準 2 点: **(1) 触るファイル集合が互いに素**（重複するなら統合か直列化、不可避の並列のみ Claude `isolation: "worktree"`） **(2) 単体で検証できる粒度**。

- 「触るファイル」には検証コマンドが書き換えを強制する設定・固定値 assert テスト、および同一 tree 並列時の scratch 置き場（`tmp/<task_id>/` を must 指定）を含める。変更契約に直結するテストは起動前に読み、未発見ファイルが後から必要なら Worker は `BLOCKED` を返す。assert が業務契約か実装詳細かは Orchestrator が判断する
- 検証コマンドは repo の `mise` task / CI 定義から確認して写し、focused gate と Orchestrator の統合 gate（gitignore 済み `private-skills` 等を含む実ツリー確認や、nested sandbox `sandbox-exec` を使う bats 等）を分ける。nested sandbox は Worker に割り当てず統合 gate へ集約する。共通境界変更時は architecture / boundary テストを含め、独自フラグは理由を記す。worktree Worker には検証ごとの実 cwd 出力を報告させる
- 回帰修正の修正前 red 証明は[固定 SHA fixture を隔離](references/regression-fixtures.md)する
- 並行セッションと共有しうる tree では開始時点の差分と所有範囲を渡し（dirty だけで一律停止しない）、base は full SHA で固定して start-point に渡す

完了条件: 各タスクに「触るファイル」「完了条件（振る舞い＋反例）」「検証コマンド」を書き、must 制約（外部契約・責務境界・永続データ構造・安全境界・共通規約）と任意実装例を区別している（Worker は must 内の手段変更可＋理由報告、must 変更が必要なら実装せず矛盾根拠を返す）。

## 4. Worker を起動する

- Claude: `Agent(subagent_type: "implementer", prompt: <タスク定義>)`。通常委譲では `model` を渡さない（agent frontmatter の既定 tier を上書きするため）。Codex モデル（`luna` / `terra` / `sol` / `astra`）指定時は T3 MCP 経由へ切替え、経路・tier 差し替えは起動前と最終報告に理由を明示する
- Codex: `spawn_agent`（既定 reasoning effort `xhigh`、モデル上書き時は `fork_turns: "none"` で leaf worker 化。`multi_agent_v2 = false` や `model_catalog_json` 上書き不使用）を標準とし、不可時・別セッション引継ぎ時のみ T3 MCP へ切替える
- 独立タスクは会話履歴を引き継がず §3 の 3 点だけ渡して並列起動する

### Worker の昇格

次のいずれかを含むタスクに限り既定 Worker から昇格させる: **再現困難・原因未特定のデバッグ / セキュリティ境界・セキュリティレビュー / 複数案のトレードオフ判断**。**昇格先と理由は [references/models.md](references/models.md) が正本**（難度 vs 長文脈で分岐。`opencode` / `cursor` の別経路送出は経路差し替えとして起動前・最終報告で明示。価格確認は[公式 rate card](https://help.openai.com/en/articles/20001106-codex-rate-card)）。昇格先が親と同モデルでも親は自実装せず別 identity・別 session で起動する（不可なら `BLOCKED` → Architect へ handoff）。

### 起動後の扱い

- バリアを置かず先に返った Worker から処理する
- 追加指示・スコープ縮小・再実行は既存 Worker へ追送して使い回す（Claude `SendMessage` / T3 `t3_thread_send`。独立性が要るレビューのみ新規スレッド）
- Codex native の spawn 枠逼迫時は完了済み適合 Worker を再利用、なければ不要な完了 agent のみ閉じる（稼働中 agent は閉じない）

完了条件: 全タスクが Worker へ渡り、独立タスクが並列起動している。

## 5. 受け取って検証する

Worker の `verified` は独立確認の入力に過ぎず、受入判断と最終報告の各主張を固定成果物・実行結果へ照合する。

- `git status --short`、`git diff`、`git ls-files --others --exclude-standard`（各 untracked 内容）を自分の目で確認する（worktree Worker 受領時は主 checkout の `git status --short` も前後比較）
- タスク定義外の変更やタスク横断の衝突がないか確認し、全体の test / typecheck と DoD を通す
- 主張の広さと検証の広さを一致させる（途中 commit も主張するなら各 commit を確認、「参照なし」なら対象集合全体を検索）。不存在根拠は共通ガイド「事実確認」に従う

完了条件: 確認対象・確認結果・未確認範囲を対応させて報告した。

## 出荷（full-stop / full-send）時の上書き

tstack の `full-stop`（PR まで）/ `full-send`（マージまで）の既定より次を優先する。

- 仕上げ前に `polish` を呼ぶ（base-ref・変更ファイル・意図を渡す。コメント削除判断は親、書き換え後は gate 再実行）
- レビュー工程は `sol-loop`、変更が heavy（大規模・削除含む・配布/権限/認証/セキュリティ境界）なときは `council` へ上げる
- マージ gate は `t3-stack`「マージとデプロイ」の gate との厳しい方に従う（ワーカー非マージ、bot 条件、`--admin` 禁止）
- PR コメントは `gh-address-comments`（取得）＋ `pr-followup`（返信・bot 修正済みのみ resolve、人間は resolve しない）へ読み替える（`leaving-pr-comments` 不在のため）

## 委譲しない例外

権限・認証・秘密情報・破壊的操作・production 変更は Orchestrator 機能側が自分で扱う。

手順が確立し機械実行できる外部公開（リリース・publish・deploy）は、次をすべて満たす場合のみ Worker へ委譲可: (1) 実行前に親が対象 version・手順・影響範囲を確認 (2) 公開結果の検証も親が実施 (3) 選ぶ実行経路の権限で実効可能（policy と runtime 権限は別）。手順未確立・判断を伴う公開・実効境界外は親または権限経路へ戻す。なお本許可は worktree 外書込み禁止と Worker の commit / apply 非自動化を解除しない。
