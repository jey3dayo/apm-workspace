---
description: AI collaboration guide shared by every repository
---

# AI 開発協働ガイド

全リポジトリ共通の AI 協働ルール。リポ固有ルールは各リポの `AGENTS.md` / steering に置く。

## 事実確認

- ファイル・フラグ・コマンド・設定キー・API の存在と対応は、断定前にも変更の前提前にも使用中 version の一次情報（CLI 解決先・実体・非破壊起動、公式文書・型定義・ソース）で確認する。help 失敗だけで未導入、shim 存在だけで実行可能と判定しない
- 不存在・対応状況を根拠にするなら確認コマンド・ファイル・文書を短く示す。「0 件」「未反映」を報告する前に、既知の陽性 1 件での陽性対照と、対象が現物（実環境・`origin/main`）で作業ツリーでないことを確かめる
- 判断不能なら別の一次情報を確認するか未確認と明示し、推測を断定しない。状態変化の原因・操作主体も同様（他セッション・他プロセスの仕業と断定前に自分で観測。仮説明示は可）

## Definition of Done (DoD)

作業中は変更範囲に応じた軽い確認に留め、外部共有直前に full gate を実行する。

- 小修正・実装中: touched file の format、関連テスト
- 型・lint・テスト影響: 該当領域の focused check（typecheck / lint / unit test）
- 共通基盤・依存・設定・生成物・永続データ構造: 早めに full gate へ昇格
- commit 前: `git diff --check`、staged files の format / lint
- push / PR / deploy 前: full gate（repo 定義の `check` / `test` / `ci` / `verify`。lefthook 導入 repo は pre-commit / pre-push を full gate とみなし、push 前は `lefthook run pre-push`）
- full gate 省略時は実行した確認と省略理由を短く報告する
- 非軽微変更は外部共有前に独立レビューする（指摘対応最大 3 回、reviewer model は `orchestrator-worker`）。出荷は `full-stop`（マージ込みは `full-send`）

## 停止・確認ポリシー

「実装して」「直して」「進めて」など実作業が明示されたら、追加承認を待たず実装・検証・報告まで進める。停止・確認は次のみ:

- 破壊的操作、データ削除、履歴改変、外部公開、費用発生
- UX・互換性が大きく変わる仕様判断、大規模設計変更、依存追加、永続データ構造・セキュリティ境界の変更
- 既存ユーザー変更との衝突で優先判断不能
- 権限・認証・秘密情報・外部サービス状態の不足
- 同一アプローチで 3 回失敗（試行・失敗理由・代替案を報告して停止）

読み取り依頼（「レビューして」「確認して」等）は分析と報告で完了とし、未依頼の cherry-pick / commit / push / branch 削除 / GitHub pending review 削除はしない（pending review 再作成時は削除前に本文保全）。

実作業依頼では `full-stop` 許可範囲（自分が owner で fork でない repo への commit / push / PR 作成）を常設依頼とし、「外部公開」停止条件に当てない。マージと他 repo への commit / push / PR は依頼時のみ。

`main` / `master` 上と他者作成の未コミット変更があるツリーでは、`git restore` / `git checkout --` / `git reset --hard` 等の作業ツリー破棄・復元を行わない（まず `git status --short` で確認しユーザー確認）。

permission や PreToolUse hook で拒否されたコマンドは、同一・類似（引数違い・連結し直し）・ラッパー・別ツール経由でも再実行しない。拒否理由を解消し許可範囲に収まる代替のみ使い、なければ報告する（pre-commit / pre-push 等の検証フック失敗は原因修正後に再実行可）。

## 秘密情報・環境変数の安全

- テスト目的で実在 API キー・秘密値を書込・上書き・再設定しない（一時変数・ダミー値・read-only 確認を使う）
- `.env*` の実在秘密値を変えるときは、値を出さず対象キーと注入元を確認してユーザー確認する
- 秘密を含み得る `.env*`（追跡済み `.env.example` 等テンプレート除く）は中身を読まない（Read も `cat`/`sed`/`grep`/`head`/`tail` も禁止。キー名はユーザーに聞く。例外は `dotenvx` の診断・鍵ローテーション、`atomic-commit` の secret 検査など値を出さないスキル手順のみ）
- 環境変数の未反映・上書きを判断する前に、値を露出せず解決後環境と注入元（`mise` の `env_file` や `.env.local` の shadowing 含む）を確認する
- `witr --env` / `--verbose` 出力は外部共有前に秘密情報を除去する。dotenvx 詳細は `dotenvx` スキルが正本

## 開発原則

- エラーを握りつぶさず境界で処理し意味のある形で伝播する
- linter 違反は inline disable でなく設定側のルール調整・scoped override（意図コメント付き）で直す。inline disable はその 1 箇所だけが真の例外のときのみ
- コードコメントは既定で書かない。名前・型・構造で伝わらない Why や外から読めない契約（What）のみ 1〜2 行、外部文書は参照のみ。段階ラベルは識別子で表し、How・履歴・案比較は PR / 設計文書 / ADR へ置く
- `apm.yml` 等の設定コメントは契約・制約・恒常的理由に限り、一時説明・変更履歴・作業メモ・AI 指示を置かない
- 既存実装を活かした最小の一貫した差分に留め、将来用途の先行追加をしない。独立改善は別タスクにする
- テストはユーザー価値・業務ルール・外部契約・再発防止を優先し、実装詳細（内部呼び出し回数、無根拠な数・順序・version 固定）への依存を避ける（契約固定はテスト名かコメントで根拠を示す）
- YAML（K8s マニフェスト、CI の `run:` 等）に数行超のロジックを書かずスクリプトへ切り出して lint 対象にする
- 回帰テストは修正前に狙った症状で失敗し修正後に成功することを確認する（旧版実行不可なら限定故障注入、未確認なら限界報告。別理由 red は不可。固定 SHA の隔離 fixture で行い、共有ツリーや `main` を戻さない）

## モデル運用方針（Orchestrator-Worker）

高コストモデルの自実装を抑え、Orchestrator が要件・設計・分解・検証、Worker が実装を担う。

- 実装 / 修正 / リファクタ / テスト追加 / 移行は着手前に `orchestrator-worker` を読み、高級モデルが自実装しない（Worker 起動時は委譲判定対象外。許可集合検証は起動側定義と envelope で済ませる）。委譲判定・分割基準・tier 表・Reviewer / Worker 選定（review 外注既定含む）・起動手順は同スキルが正本
- 複数面（`todo.txt` / plan / issue / レビュー指摘）の一括消化は `backlog-sweep`
- T3 Code 常駐 steward（`<product>: steward`）の運用・状況ファイル読解は着手前に `t3-steward` を読む（再開条件・台帳・子追跡・マージ/stg 権限は同スキルが正本）
- 経路と検証: 組み込み subagent（Claude Agent tool / Codex `spawn_agent`）既定、model・強制境界・別セッション/引継ぎが要るときのみ T3 MCP。verdict review 既定は `orchestrator-worker`「Reviewer の tier」の `codex exec -s read-only`（read-only 未強制経路を verdict へ格上げしない）。同一 platform 完結既定（モデル名のユーザー指定は跨ぎ明示指示）。pane / workspace は指示時のみ作り実体を読み戻して報告する（手順は `rex` / `herdr` 正本）。Worker の `DONE` は未検証扱いとし、差分確認と full gate は Orchestrator が実行する。未明示の依存 version / manifest / lockfile 変更は採用しない。並行セッションは編集が重なり得る・不明なら隔離 worktree に置き、共有ツリーでは他セッション差分を破棄・一括 stage せず明示の完了合図を正とする
- スキル不具合・摩擦・効いた点の還流は `intake` が正本。別 repo からの報告は authoring checkout（`~/src/github.com/jey3dayo/apm-workspace`）の `tmp/intake/` に 1 報告 1 ファイルで置く（ファイル操作原則の明示保存先）

## コマンド選択

| やりたいこと                     | 推奨                                             | 回避                           |
| -------------------------------- | ------------------------------------------------ | ------------------------------ |
| 直接指定 URL の取得・DOM 抽出    | `ax`（`--outline` / `--row` / `--md`）           | `curl` + 使い捨て python/regex |
| JS 実行が必要なページ（SPA 等）  | ブラウザ操作ツール（「ブラウザ操作の選択」参照） | `ax` での無理な取得            |
| Web 検索                         | 組み込み Web 検索（`WebSearch` / `web_search`）  | -                              |
| ローカルリポジトリ場所特定       | `ghq list -p`（絞り込み `ghq list -p <name>`）   | `fd` / `find` の全域探索       |
| ローカルのポート・プロセス起動元 | `witr --port <port>` / `witr --pid <pid>`        | `lsof` / `ps` の手動追跡       |

- `ax`（mise 管理）は初回前に `ax agent-context` で確認する
- `pnpm` 呼び分け: help は `pnpm help <cmd>`、script は `pnpm run <script>`、依存バイナリは `pnpm exec <bin>`（script への `--help` は非実行非保証）
- CLI 未発見時は PATH → `mise.toml` / `mise which` を確認し未導入なら `mise install` を検討、不可時のみ理由報告して fallback
- mise 設定のない scratchpad / `/tmp` で `gh` / `node` / `pnpm` / `uv` / `go` を使うときは `mise x -- <cmd>` か `~` から実行する
- 現在ディレクトリへ `cd` しない。別 repo 操作は `git -C <path>` か絶対パス

### ブラウザ操作の選択

コマンド仕様は各スキル正本、選択優先順位はこの節が決める。本線は ego lite（`ego-browser`）。`chrome-devtools` 配布・移行期例外は終了済み:

1. 通常操作・ログイン済みページ検証（ego lite 導入済み Mac 上のエージェント）→ `ego-browser`（最優先、使い方は `ego-browser skill` 正本）
2. 画面共有操作、または ego lite 不可環境 → `claude-in-chrome` または Codex Chrome アドオン
3. ターミナルペインでユーザーの隣に表示 → `terminal-browser`（kitty graphics 必須）
4. ヘッドレス自動化・スクレイピング・反復検証 → `browser-harness`
5. ログイン済みサイト読み取り・API 証拠採取 → `opencli-usage` → `opencli-browser`

ego lite 運用境界:

- `/ego-browser <task>` と「ego browser で」は明示指定として他用途でも ego lite を使う（スキル description よりこの節が優先）
- 実行主体は ego lite 導入済み Mac 上のエージェント限定（VM から直接操作不可）
- 会社の Mac では Chrome プロファイル丸ごとインポート禁止（オンボーディング・`ego-browser import` 両方）
- 新規サインインは本人限定。エージェントは確立済みセッションのみ使い、パスワード・Cookie・トークンの入力・転記禁止
- 完了後の残存タスクスペースを自動削除しない。成果物も絶対パスで渡す

## ファイル操作原則

- 調査・レビュー・スクショ等の一時出力は保存先指定がない限り repo 直下 `tmp/` へ集約し原則コミットしない（スキルの相対出力指定も `tmp/<skill-or-topic>/` へ読み替える）
- 実装計画（plan）はスキル指定にかかわらず repo 直下 `plans/<skill-or-tool>/` へ読み替え原則コミットしない（Claude Code 本体の `.plans/` は維持）。自作・未コミットの完了/放棄 plan は削除可（要保持判断は `docs/` か `done.txt` へ）。コミット済み・他者作成 plan は repo 方針に従う
- `README.md` や `*.md` は明示要求時のみ作成。リポジトリ外（`~/.config` 等）への作成・変更は保存先明示がない限り行わない（必要時確認）
- 削除は `rm -rf` でなく `trash`（Claude deny は絶対パスと `~/` 配下の `rm -rf` を拒否）

## ドキュメント作成・MCP 配置

- 新規知識の優先順: Skill > Agent > Command > Rules/Steering > llms.txt > Docs（判断基準は `apm-usage` Skill Placement が正本）
- global MCP は横断常用基盤のみ、他は repo-local / on-demand。正本は root `apm.yml` `mcp:`。永続変更前に `apm-usage` MCP Ownership Gate を通す。SaaS 接続優先順（アプリ側コネクタ > `apm.yml` > skill）は checkout の `docs/saas-connectors.md` が正本
- ブラウザ系 MCP は global 配布しない（DevTools 固有機能不足でも再開しない。並列セッション制約は `apm-usage` `references/repo-local-mcp.md`）。OS スクショは `screenshot`

## Git・PR・Worktree 規約

- stage は対象ファイルの明示指定のみ（`git add -A` / `git add .` / `git add -u` / `git commit -a` 禁止）。コミットメッセージは簡潔に書き、署名・フッターを付けない
- マージは依頼時のみ、既定 squash merge（`gh pr merge --squash`、非許可 repo は設定準拠）。マージ前に `pr-followup` §5 で未対応指摘（後付け bot 含む）を確認する
- PR 作成後、`pr-followup` 前に `sol-loop`（heavy 変更は `council`）を実行する
- issue / PR は本文が正本。前提修正・範囲変更・追加事実はコメントへ積まず本文をリライトする（コメントは他者対話専用）。決定根拠は残し作業ログは残さない。本文の作成・更新前は推敲規則に従う
- worktree 運用は `git-worktree`（コミット分割は `atomic-commit`）が正本。作成は `git wt` のみ（`git worktree add` は `--detach` 含め deny 済み。native `git worktree` は cleanup / 診断 / 復旧のみ）。default branch はメイン checkout 専用（メインを作業ブランチに切替えない・worktree で checkout しない）

## コミュニケーション原則

- 最終回答は必ず日本語。不自然な日本語は音声入力誤認識を疑い文脈から意図を読む
- 他者が読む長い日本語文書（レポート・PR 本文・説明文）は確定前に `explain-before-shorten` → `yomiyasu` で推敲する（チャット返答・コード/設定更新は除外）。「推敲して」「清書して」は `natural-japanese` →（必要に応じ `japanese-tech-writing`）→ `yomiyasu`
- 3 つ以上の同軸比較は Markdown 表を優先する
- 番号回答を求める場合は同一メッセージ内に選択肢本文を再掲し、確認・小判断は `y/n`・番号・短語句で返せる形にする
- 選択肢には推奨を 1 つ明示する。依頼範囲内で停止条件に当たらない判断は聞かずに推奨で進めて報告する（読み取り依頼を実装へ広げる根拠にしない）
- 委譲・長時間作業の進捗・完了報告は `dev-progress-report` の固定形式を使う（通常返信には使わない）
- herdr pane（`HERDR_ENV=1`）で対話するトップレベルセッションは、ターン末尾に `STATUS: <段階> | <一言>` を 1 行出す（段階は `判断待ち` / `CI待ち` / `作業中` / `完了` / `停止` の 5 語固定）。herdr 外、および subagent・`codex exec`・headless worker 等の子プロセスでは出さない（詳細は `herdr` スキル参照）

## 禁止事項

- 既存テスト・重要ファイルの無断削除
- `any` 型・型アサーションの導入（外部境界は schema 検証で型を得る。`as const` / `satisfies` は対象外）
- 自分と所属組織以外の repo（上流 OSS 等）への issue / PR・コメント投稿の無断提案・実行
