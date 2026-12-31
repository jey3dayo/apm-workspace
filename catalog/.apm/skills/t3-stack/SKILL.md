---
name: t3-stack
description: >-
  T3 Code で Mac 上の Claude Code / Codex thread に coding task を委譲し、文脈連携・引き継ぎ・再作成する手順。
  外部担当bot の T3 MCP 起動と worker 共通規則。steward 運営は `t3-steward`、委譲判定/tier は `orchestrator-worker`。
---

# T3 stack

運用は単発委任（外部担当bot が T3 MCP で直接起動）と常駐 steward（product ごと 1 本、運営は `t3-steward`）。公式 instructions に準拠し、独自規則のうち「公式より優先」と明記した箇所だけ上書きする。

## 役割

- 担当bot: T3 外窓口（Muse、リポ別 Grok Bot 等）。受け付け・優先度づけ・起動・追跡・報告・承認伝達・外側 triage（steward 配下の子は対象外）
- steward: product 常駐の T3 内側メインセッション（計画・委譲・検証・報告、`t3-steward`）
- ワーカー: Mac 上 T3 スレッド。1 タスク 1 スレッド・自 worktree 内で実装・検証・PR 作成
- 人間: 画面承認・進捗確認（直接立てたスレッドもワーカー規約同一）。agent 間連絡は T3 既定

## 起動手段の使い分け

- 外部担当bot のみ `t3_thread_launch` を使う。`create_threads` / `delegate_task` は使えない。
- T3 内側のセッション（steward など）が子を起動するときは、`t3_thread_launch` ではなく `delegate_task`（`runtimeMode: "auto"` 明示）を使う。
- レイヤー区別: 本節の `auto` 明示は MCP 経由・内側セッションからの起動の話。アプリ UI で人間が作成する `full-access` スレッドは別レイヤーで、本節の起動手段の対象外（「権限」節参照）。
- 共通: `t3` CLI（`t3 thread start` / `send`）は full access 実行実績があり不使用。

### 外部担当bot 専用の起動手順

1. `orchestrator_capabilities` でトークン上限 `runtimeMode` 確認（不足時は起動せず報告）
2. `t3_thread_launch` で起動（依頼ごとのスレッド作成は**公式より優先**）。`modelSelection`・`runtimeMode: "auto"`（上限未満は上限値）・`workspaceStrategy: {type: "worktree", baseRef: "origin/<対象ブランチ>", startFromOrigin: true}` を明示（未 push commit 依存時はローカル base + `startFromOrigin: false`）
3. タイトルとリンクを記録する。
4. 直後に `t3_thread_read` で着火確認。空 idle なら `t3_thread_send` で初回プロンプト再送
5. `t3_thread_wait` / `t3_thread_read` で完了受け取り（wait 切断時は二重起動せず再接続、launch 応答喪失時は同一 `clientRequestId` で再試行）
6. 続き作業（push / PR / 指摘修正）は同スレッドへ `t3_thread_send`（レビューのみ新規スレッド）

## スレッド間の連携と引き継ぎ

- 内側手段: `t3_thread_read`、`t3_thread_send`（`mode: "auto"`、`freshContext` リセット、自分より広いモード不可）、`t3_thread_transfer`（`fork` / 同一プロジェクト内 `merge_back` / `status`）、`delegate_task`（`task` 文のみ渡る、`isolation`: `worktree`/`shared`、`task_status` 受け取り）、`t3_thread_search`、`t3_thread_configure`
- 外側との非対称: 外部担当bot は使える操作が異なる（例: Muse は `t3_thread_transfer` 不可 → 原則 `read` → `send` 手動 relay）。内側/外側前提を混同しない
- 引き継ぎ方針: (1) 同一プロジェクト内の作り直し・分岐・後継は `fork` 既定 (2) `delegate_task` 子へは `task` 文に自己完結記載 (3) 要約資料は履歴圧縮・T3 外受け渡し・人間判断材料のみ (4) 続き作業は同スレッドへ `t3_thread_send`
- 作り直し（MCP 変更等）: まずセッション入替・開き直しで足りるか確認（外部紐付けがスレッド単位）。作り直すなら `fork` → 新スレッドに同名継承 → 旧を改名し settle → archive → 外部紐付けを 1 件ずつ付け替え確認
- バックグラウンド待機: `t3_background_wait` は `taskIds`（文字列 ID の配列、1〜20 件、必須）を渡す。`waiting: false` で解除、人間の対応待ちは `needsUserAction: true`。対象は background shell / Monitor（subagent・dev server は対象外）

## スレッド名

- 常駐 steward: `<product>: steward`（小文字の短いリポ名。日付・`T3`・（常駐管理）不要）。交代時は同名継承し旧を settle → archive（同名 2 本併存禁止）
- ワーカー（子）: 同じ接頭辞（例: `<product>: #123 <タスク名>`）

## 依頼文と分担

- 対象リポ・ゴール・検証可能な完了条件・求める証拠（変更ファイル・commit・検証結果）・制約を記載（合意済み相手は短形式可）。外部担当bot launch は `orchestrator-worker` envelope 不要。steward の `delegate_task` 子は 4 欄必須（`t3-steward` §4）
- 大作業は設計（Opus high 読み取り専用）と実装（Sonnet 別スレッド）を分離。レビューは新規スレッドへ読み取り専用で Opus か Codex sol（T3 経路では tier 表既定より優先。ただし read-only 非強制のため advisory 止まりで verdict は `orchestrator-worker` の `codex exec -s read-only`）。モデル ID 正本は `orchestrator-worker` `references/MODELS.md`
- push / PR 作成は常設許可か同一依頼指示がない限り別途 OK 後と明記

## リポの範囲と境界

- 既定は個人リポ（`jey3dayo/*`）。会社リポは人間明示指示か担当bot 常設担当範囲のみ
- 会社コードを外部クラウド AI や担当bot 環境へ持ち出さない。会社リポ報告は変更ファイル一覧・PR リンク・要約に限りコード本文/diff 返却禁止、担当bot は `read` 結果を外部転記しない

## 権限

- 外部 MCP トークン上限は Supervised（`approval-required`）〜 Auto（`auto`）。MCP 経由 `full-access` 要求禁止（VM/コンテナ隔離時のみ）。内側の子も `runtimeMode: "auto"` 明示＋作成後に実モード確認
- レイヤー区別: 上記の `auto` 上限は外部 MCP 経由・内側セッションからの起動・送信・操作の規約。アプリ UI で作成される `full-access` スレッドは別レイヤーで、MCP からは読み取りのみ（送信・organize 不可）の操作対象外。新規作成・差し戻し・整理（改名・settle・archive）はアプリ UI 上で人間が行う
- Supervised 以上は全プロジェクトに効くためリポ範囲は運用で守る
- UI 表示と実モードがずれることがある（pingdotgg/t3code#29632: 画面変更後 composer 1 通送信まで未反映）。実モードは `t3_thread_configure` / `read` の `runtimeMode` で確認
- 子の承認要求は画面に出るため担当bot が人間へ伝達。権限・購入・予算・ログイン切れ・仕様分岐はワーカーが止まり、担当bot が要対応を 1 つにまとめる
- 承認で止まったコマンドの回収と allow 候補への集約は `references/approval-harvest.md` の手順に従う（autoMode の切り分け指針も同所）

## Windows の fastsh MCP

- `fastsh` は Windows の短い検索・読み取りをまとめる環境単位の MCP。導入する版は [公式リリース](https://github.com/QwinkleTee/fastsh/releases) で選び、公開 SHA-256、署名状態、Defender の検査結果を確認する。
- T3 への登録は `t3_mcp_server_update` を使う。登録名は `fastsh`、コマンドは `%LOCALAPPDATA%\fastsh\fastsh.exe` の実パス、引数は `mcp`。Windows 環境全体に登録すると、対応する複数のプロバイダーに配布される。外部コマンドは MCP の起動元である Windows ユーザーの権限で動く。
- 登録が権限不足で拒否された場合は、ユーザーが設定担当スレッドを一時的に `Full access` に切り替えてから再試行する。登録後は `t3_mcp_servers_read` で有効化を確認し、そのスレッドを `Auto` に戻す。
- Claude Glimmer の既存スレッドでは `Restart agent session` を実行し、`fastsh` の `run` で `pwd` などの読み取りを 1 回呼ぶ。MCP 単体の疎通と、Glimmer の実セッションでの呼び出しはそれぞれ結果を確認する。
- 解除は `t3_mcp_server_update` に `server: null` を渡し、環境の一覧から `fastsh` が消えたことを確認する。

## worktree のセットアップ

- APM workspace の primary checkout と feature worktree の使い分けは root [AGENTS.md](https://github.com/jey3dayo/apm-workspace/blob/main/AGENTS.md#authoring-checkout-and-worktrees) を正本とする
- `t3.json`（`runOnWorktreeCreate: true`、先頭 1 件、`T3CODE_PROJECT_ROOT` / `T3CODE_WORKTREE_PATH` 付き）は **MCP リンク経由かつ full access 未満では自動スキップされる**（`skipped-for-link`）。新 worktree 開始直後に未実行なら両環境変数を設定して手動実行する
- 組み込み dotenv 同期なし（Issue #764 not_planned）。標準 2 層:
  - 個人 `post-checkout` フック（恒久）: `~/.config/git/hooks/post-checkout` を `init.templateDir` 経由で `.git/hooks` 配布（`core.hooksPath` は lefthook 競合のため不使用。既存 clone は `git init`、husky 等は既存フックから呼出）。新規リンク worktree のみ・メインに `.env.keys` あり・worktree に `.env.keys` なしの 3 条件で gitignore 対象 `.env*`（バックアップ除く）を symlink（非上書き・非読取・常時 exit 0）。mise trust は現行版継承（聞かれたら `trusted_config_paths` に `~/.t3/worktrees` 追加）
  - リポ側 `t3.json` setup（フォールバック）: 個人パス/秘密を書かず `T3CODE_PROJECT_ROOT` 経由で同等 symlink（未信頼 mise install は fail-closed スキップ、常時 exit 0）

## ワーカー側の決まり

- 自 worktree 外を触らない・他スレッドと混ぜない。新 worktree は開始前に setup 済み確認
- 他スレッド文脈は `t3_thread_read` / `t3_thread_search` で自読
- 完了点は PR または commit＋報告（デプロイ・マージ禁止）。指摘修正は担当bot の同スレッド差し戻し待ち（**公式の「小さな指摘は自分で直す」より優先**）。未接触範囲と理由を分けて報告

### 報告契約（子 → 担当bot / steward）

機械契約とし `dev-progress-report` 不使用。1 行目に結果:

- 実装・Verifier（`report_contract: DONE`）: `DONE`（最終 commit full SHA・変更ファイル・検証コマンドと worktree 実 cwd・未接触範囲）または `BLOCKED(<task_id>)`（理由＋再開判断 1 つ）。Verifier は証拠収集専任（合否判定しない、証拠は `tmp/<task_id>/`）
- レビュー（`report_contract: REVIEW`）: 対象 SHA 固定明記＋最終行 `VERDICT: APPROVE` / `REQUEST_CHANGES`（blocking 1 件以上で後者）。T3 スレッドは read-only 非強制のため advisory（verdict は `codex exec -s read-only`）

## マージとデプロイ

- push はシェルの `git push` を使い、T3 内蔵 `pull_request_*` は使わない（毎回 pre-push hook の承認で止まるため）。runtime instructions より本規約を優先する。
- PR の作成・マージもシェルの `gh` で行う（作成は `file-pr` の手順に従う）
- ワーカーはマージしない
- 担当bot / steward マージ条件: 人間の常設/条件付き許可 ＋ 次項「ゲートの段階化」のレビュー条件を満たす ＋ bot 含む全レビューコメント確認済み ＋ CI 緑 ＋ CLEAN。`--admin` 禁止
- ゲートの段階化（`orchestrator-worker` の厳格側優先に対する明示例外）: 小さい定型変更は verdict 免除とし、Codex レビュー1回（blocking のみ修正し、修正後の最終 SHA で CI 緑を確認すれば再レビューは省略可）＋ CI 緑でマージまで進めてよい。verdict（`codex exec -s read-only`、advisory 不可、blocking 0）が必須なのは設計変更・secrets・認証の振る舞いの変更・大きな仕様判断
- 指摘対応後、bot の修正済みスレッドのみ resolve（人間スレッドは resolve しない）
- デプロイ・本番リリースは毎回人間 OK（steward の stg 反映は `t3-steward` 常設許可準拠）

## ブラウザ検証

選択優先順位と ego lite 境界は共通ガイド「ブラウザ操作の選択」、並列セッション制約・認証境界は `apm-usage` `references/repo-local-mcp.md` が正本。

- repo-local のブラウザ MCP を例外利用する場合は、開始前に Claude / Codex 双方の有効化と専用プロファイルの一致を確認する（不一致は `BLOCKED(profile mismatch)`）
- steward とロック: steward は操作せず Verifier へ切り証拠で判定のみ。排他資源を掴めないときは待機・再試行・`--isolated` 切り替えせず `BLOCKED(browser busy)` を返し、占有中の子を settle して枠を空けてから追送
- 証拠: 専用タブ新規作成、スクショ・ネットワーク・コンソールは即 `tmp/<task_id>/` へ保存してパス報告（文章再現しない）。production 確認は読み取り専用
- ツール欠落時: 構成異常として新規セッション作成/開き直しを手配報告（普段の Chrome 代替不可）

## Rex / herdr との併用

Rex / herdr は人間向け端末、bot 開発は T3 へ寄せる。ペインを閉じる前は毎回人間に確認（review / runner ペイン含む）。
