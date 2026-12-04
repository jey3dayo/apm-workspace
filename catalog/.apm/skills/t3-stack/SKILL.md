---
name: t3-stack
description: >-
  T3 Code 経由で Mac 上の Claude Code / Codex スレッドへコーディングを委任するときに使う。
  スレッド間の引き継ぎ・文脈の受け渡し、スレッドの作り直しもここで扱う
  （steward の運営・交代は t3-steward）。
  外部の担当bot（Muse、Grok Bot）が T3 MCP でスレッドを直接起動する側と、起動された Mac 側の
  ワーカーが作業する側の共通ルール。通常セッション内の委譲判定と model tier は
  orchestrator-worker が正本で、本スキルは T3 という基盤に固有の決まりだけを持つ。
---

# T3 stack

運用は2形: 単発委任（外部担当bot が T3 MCP でワーカースレッドを直接起動し完了報告）と、常駐 steward（product ごとに1本、運営は `t3-steward`）。公式 orchestration instructions に従い、ここには公式にない決まりだけを書く（食い違いは「公式より優先」と明記した箇所のみ本スキル優先）。

## 役割

- 担当bot: T3 外の窓口（Muse、リポ別 Grok Bot 等）。受付・優先度づけ・起動・追跡・報告・承認伝達を担い、重い作業は Mac 側へ渡す。担当範囲スレッドを外側から triage する（steward 配下の子は対象外）
- steward: product ごと常駐の T3 内側メインセッション（計画・委譲・検証・報告、運営は `t3-steward`）
- ワーカー: Mac 上の T3 スレッド。1 タスク 1 スレッド・自 worktree 内で実装・検証・PR 作成を担う
- 人間: 画面で承認・進捗を確認（直接立てたスレッドもワーカー規約は同じ）。agent 間連絡は T3 経由が既定

## 起動する側（担当bot）の流れ

1. `orchestrator_capabilities` でトークン上限の `runtimeMode` を確認（不足時は起動せず人間へ報告）
2. `t3_thread_launch` で起動（依頼ごとのスレッド作成は**公式より優先**）。`modelSelection` と `runtimeMode: "auto"`（上限未満なら上限値）を明示し、`workspaceStrategy` に `{type: "worktree", baseRef: "origin/<対象ブランチ>", startFromOrigin: true}` を渡す（未 push commit 依存時はローカル base + `startFromOrigin: false`）
3. タイトルとリンクを記録（サイドバーは手動順で新着が浮上しないため）
4. 直後に `t3_thread_read` で着火確認。空のまま idle なら `t3_thread_send` で初回プロンプトを再送
5. 完了は `t3_thread_wait` / `t3_thread_read` で受ける（wait 切断時は二重起動せず再接続、launch 応答喪失時は同じ `clientRequestId` で再試行）
6. 続き作業（push / PR / 指摘修正）は同じスレッドへ `t3_thread_send`（レビューのみ新規スレッド）

外部担当bot は `create_threads` / `delegate_task` 不可（`launch` が正路）。T3 内側セッションが子を立てるときは逆に `delegate_task`（`runtimeMode: "auto"` 明示）を使い `t3_thread_launch` は使わない。`t3` CLI（`t3 thread start` / `send`）は full access 実行実績があるため使わない。

## スレッド間の連携と引き継ぎ

引き継ぎ資料を別途作る前に T3 標準手段を使う。スレッド同士は自動会話しないため送る側が操作する。

- 内側セッションの手段: `t3_thread_read`（他スレッドの文脈を自分で読む）、`t3_thread_send`（`mode: "auto"` で起動/steer/queue、`freshContext` でリセット、送り先は自分より広いモード不可）、`t3_thread_transfer`（`fork` で複製、`merge_back` で同一プロジェクト内統合、`status` で確認）、`delegate_task`（`task` 文のみ渡る、`isolation`: `worktree`/`shared`、`task_status` で受取）、`t3_thread_search`、`t3_thread_configure`
- 外側との非対称: 外部担当bot は使える操作が異なる（例: Muse は `t3_thread_transfer` 不可）。外部からの文脈渡しは原則 `read` → `send` の手動 relay。内側前提・外側前提を混同しない
- 引き継ぎ方針: (1) 同一プロジェクト内の作り直し・分岐・後継は `fork` 既定（資料不要） (2) `delegate_task` の子へは `task` 文に自己完結で書く (3) 要約資料は履歴圧縮・T3 外への受け渡し・人間判断材料が必要なときだけ (4) 続き作業は同じスレッドへ `t3_thread_send`
- スレッド作り直し（MCP 変更等）: まずセッション入れ替え・開き直しで足りるか確認（窓口接続先や予約等の外部紐付けがスレッド単位のため）。作り直すなら `fork` → 新スレッドに同名継承 → 旧スレッドを改名し settle → archive → 外部紐付けを一つずつ付け替え確認

## スレッド名

- 常駐 steward は product ごと 1 本で `<product>: steward`（小文字の短いリポ名。日付・`T3`・（常駐管理）を付けない）。交代時は同名継承し旧を settle → archive（同名 2 本併存させない）
- ワーカー（子）も同じ接頭辞（例: `<product>: #123 <タスク名>`）

## 依頼文と分担

- 対象リポ・ゴール・検証可能な完了条件・求める証拠（変更ファイル一覧、commit、検証結果）・制約を書く（合意済み相手は対象・作業・effort の短形式可）。外部担当bot の launch 経路は `orchestrator-worker` の envelope 不要（ワーカーは不在で止まらない）。steward の `delegate_task` 子は例外で 4 欄必須（`t3-steward` §4）
- 大きな作業は設計（Claude Opus high 読み取り専用）と実装（Sonnet 別スレッド）を分ける。レビューは新規スレッドへ読み取り専用で Claude Opus か Codex sol に頼む（T3 経路では tier 表既定より優先。ただし読み取り専用指定は依頼文にすぎず advisory 止まりで、verdict が要るときは `orchestrator-worker` の `codex exec -s read-only` を使う）。具体モデル ID は `orchestrator-worker` `references/models.md` が正本
- push / PR 作成は常設許可か同一依頼での指示がない限り別途 OK 後と明記する

## リポの範囲と境界

- 既定は個人リポ（`jey3dayo/*`）。会社リポは人間の明示指示、または担当bot の常設担当範囲に限る（自発的に触らない）
- 会社コードを外部クラウド AI や担当bot 環境へ持ち出さない。会社リポの報告は変更ファイル一覧・PR リンク・要約に限りコード本文や diff を返させないと明記し、担当bot は `read` 結果を外部転記しない

## 権限

- 外部 MCP トークン上限は Supervised（`approval-required`）〜 Auto（`auto`）。MCP 経由で `full-access` は要求しない（full access は VM / コンテナ隔離時のみ）。内側の子も `runtimeMode: "auto"` を明示し作成後に実モードを確認する
- T3 MCP の Supervised 以上は全プロジェクトに効くため、リポ範囲は運用で守る
- UI 表示モードと実モードがずれることがある（pingdotgg/t3code#29632: 画面変更後 composer から 1 通送るまで反映されない）。実モードは `t3_thread_configure` か `read` の `runtimeMode` で確認する
- 子の承認要求は画面に出るため担当bot が人間へ伝達する。権限・購入・予算・ログイン切れ・仕様分岐はワーカーが止まって報告し、担当bot が要対応を 1 つにまとめて伝える

## worktree のセットアップ

- T3 は worktree 作成時に `t3.json`（`runOnWorktreeCreate: true`、先頭 1 件）を `T3CODE_PROJECT_ROOT` / `T3CODE_WORKTREE_PATH` 付きで実行するが、**MCP リンク経由かつ full access 未満のスレッドでは自動スキップされる**（`skipped-for-link`）。自動実行済みを前提にせず、新しい worktree の開始直後に未実行なら手動実行する（両環境変数を自分で設定）
- T3 に組み込み dotenv 同期はない（Issue #764 not_planned）。標準の受け渡しは次の 2 層:
  - 個人環境 `post-checkout` フック（恒久対策）: `~/.config/git/hooks/post-checkout` を `init.templateDir` 経由で `.git/hooks` へ配布（全域 `core.hooksPath` は lefthook と競合するため不使用。既存 clone は `git init` 再初期化、husky 等がある repo は既存フックから呼ぶ）。新規リンク worktree のみ・メインに `.env.keys` あり・worktree に `.env.keys` なしの 3 条件で gitignore 対象 `.env*`（バックアップ除く）を symlink（実ファイル非上書き・中身非読取・常時 exit 0）。mise trust は現行版で継承されるため通常不要（聞かれたら `trusted_config_paths` に `~/.t3/worktrees` 追加）
  - リポ側 `t3.json` setup スクリプト（フォールバック）: 個人パスや秘密を書かず `T3CODE_PROJECT_ROOT` 経由で同等の symlink 配布（未信頼の mise install はスキップし fail-closed、常時 exit 0）

## ワーカー側の決まり

- 自 worktree の外を触らない・他スレッドと混ぜない。新 worktree は開始前に setup 済みを確かめる
- 他スレッド文脈は `t3_thread_read` / `t3_thread_search` で自分で読む
- 完了点は依頼に応じた PR または commit＋報告（デプロイ・マージしない）。レビュー指摘修正は担当bot の同スレッド差し戻しを待つ（**公式の「小さな指摘は自分で直す」より優先**）。触らなかった範囲と理由は分けて報告する

### 報告契約（子 → 担当bot / steward）

機械契約とし `dev-progress-report` は使わない（人間向け報告専用）。1 行目に結果を置く。

- 実装・Verifier（`report_contract: DONE`）: `DONE`（最終 commit full SHA・変更ファイル・検証コマンドと worktree の実 cwd・未接触範囲）または `BLOCKED(<task_id>)`（理由と再開に要る判断 1 つ）。Verifier は証拠収集専任 Worker（合否判定しない、証拠は `tmp/<task_id>/`）
- レビュー（`report_contract: REVIEW`）: 対象 SHA を固定・明記し最終行 `VERDICT: APPROVE` または `REQUEST_CHANGES`（blocking 1 件以上で後者）。T3 スレッドは read-only 非強制のため advisory 扱い（verdict は `orchestrator-worker` の `codex exec -s read-only`）

## マージとデプロイ

- ワーカーはマージしない
- 担当bot / steward のマージ条件: 人間の常設許可または条件付き許可 ＋ verdict（`codex exec -s read-only`、advisory 不可）で blocking 0 ＋ bot 含む全レビューコメント確認済み ＋ CI 緑 ＋ CLEAN。`--admin` 禁止
- 指摘対応後、bot の修正済みスレッドのみ対応側が resolve（人間スレッドは resolve しない）
- デプロイと本番リリースは毎回人間の OK（steward の stg 反映は `t3-steward` の常設許可範囲に従う）

## ブラウザ検証

選択優先順位と ego lite 運用境界は共通ガイド「ブラウザ操作の選択」、並列セッションでのブラウザ MCP 制約・認証境界（SingletonLock、`claude-in-chrome` / Codex Chrome アドオンが headless 運用に向かない理由、パスワード管理拡張 autofill / passkey と人間サインインの線引き）は `apm-usage` `references/repo-local-mcp.md` が正本。

- Mac 上の本線: ego lite（`ego-browser`）を既定とする（`chrome-devtools-mcp` の global 配布と製品別プロファイル運用は退役済み）。repo-local 例外としてブラウザ MCP を置くリポでは、Claude / Codex 双方の配布先で有効であることと、意図した専用プロファイルを掴んでいることを開始前に確認する（不一致なら `BLOCKED(profile mismatch)`）
- steward とロック管理: steward 自身はブラウザを操作せず Verifier（Worker）へ切り、証拠を読んで判定だけする。排他が必要なブラウザ資源を掴めないときは待機・再試行・`--isolated` 切替をせず `BLOCKED(browser busy)` で返し、占有中の子を settle して枠を空けてから追送する
- 証拠の保存と範囲: 専用タブを新しく開き、スクリーンショット・ネットワーク・コンソール等の証拠はすぐ `tmp/<task_id>/` へ保存してパスで報告する（画面内容を文章再現しない）。production 確認は読み取り専用
- ツール欠落時: セッションのツール構成異常として新規セッション作成や開き直しを手配して報告する（人間に普段の Chrome で開かせて代替しない）

## Rex / herdr との併用

- Rex / herdr は人間向け端末であり、bot 開発の連絡・作業は T3 に寄せる
- ペインを閉じる前は毎回人間に確認する（review / runner ペインも例外なし）
