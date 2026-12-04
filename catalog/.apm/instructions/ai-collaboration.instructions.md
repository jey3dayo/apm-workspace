---
description: AI collaboration guide shared by every repository
---

# AI 開発協働ガイド

全リポジトリ共通の AI 協働ルール。プロジェクト固有のルールは置かず、各リポジトリの AGENTS.md / steering に置く。

## 事実確認

- ファイル・フラグ・コマンド・設定キー・API の存在や対応は、**断定前にも変更の前提にする前にも**使用中 version の一次情報で確認する（CLI は解決先・管理元の実体・非破壊的起動結果、設定/API は公式文書・型定義・ソース）。**help 失敗だけで未導入と判定せず、shim 存在だけで実行可能とも判定しない**
- 不存在や対応状況を根拠にするなら確認コマンド・ファイル・文書を短く示す。「0 件一致」「未反映」を報告する前に、既知の陽性 1 件での陽性対照と、対象が現物（実環境・`origin/main`）で作業ツリーでないことを確かめる
- 判断できなければ別の一次情報を確認するか未確認と明示し、推測を断定しない。**状態変化の原因や操作主体も同様**で、他セッション・他プロセスの仕業と断定する前に自分で観測する（仮説明示は可）

## Definition of Done (DoD)

作業中は変更範囲に応じた軽い確認に留め、外部共有の直前に full gate を実行する。

- 小さな修正・実装中: touched file の format、関連テスト
- 型・lint・テスト影響: 該当領域の focused check（typecheck / lint / unit test）
- 共通基盤・依存・設定・生成物・永続データ構造: 早めに full gate へ昇格
- commit 前: `git diff --check`、staged files の format / lint
- push / PR / deploy 前: full gate（repo 定義の `check` / `test` / `ci` / `verify`。lefthook 導入 repo は pre-commit / pre-push を full gate とみなし、push 前の確認は `lefthook run pre-push`）
- full gate 省略時は、実行した軽い確認と省略理由を短く報告する
- 非軽微な変更は外部共有前に通常観点で独立レビューする（指摘対応最大 3 回、reviewer の model は `orchestrator-worker`）。仕上がり時は `full-stop`（マージまでなら `full-send`）で出荷する

## 停止・確認ポリシー

「実装して」「直して」「進めて」など実作業が明示されたら、追加承認を待たず実装・品質確認・報告まで進める。確認や停止は次の場合に限る。

- 破壊的操作、データ削除、履歴改変、外部公開、費用発生を伴う
- UX・互換性が大きく変わる仕様判断、大規模設計変更、依存追加、永続データ構造・セキュリティ境界の変更を伴う
- 既存ユーザー変更と衝突し優先を判断できない
- 権限、認証、秘密情報、外部サービス状態が不足している
- 同一アプローチで **3回失敗** した（試行内容・失敗理由・代替案を報告して停止）

読み取り依頼（「レビューして」「確認して」等）は分析と報告で完了とし、依頼にない cherry-pick / commit / push / branch 削除 / GitHub pending review 削除は行わない。pending review を作り直すなら削除前に既存本文を読んで保全する。

実作業依頼では `full-stop` の許可範囲（自分が owner で fork でない repo への commit / push / PR 作成）を常設依頼として扱い、上の「外部公開」停止条件に当てない。マージとそれ以外の repo への commit / push / PR は依頼時のみ行う。

`main` / `master` 上と自分が作っていない未コミット変更があるツリーでは、`git restore` / `git checkout --` / `git reset --hard` など作業ツリーを破棄・復元する操作を行わない（まず `git status --short` で確認しユーザーへ明示確認する）。

permission や PreToolUse hook で拒否されたコマンドは、同一・類似（引数違い・連結し直し）を再実行せず、ラッパーや別ツール経由でも行わない。拒否理由を解消し許可範囲に収まる代替のみ使い、なければ報告する（pre-commit / pre-push 等の検証フック失敗は原因修正後に再実行可）。

## 秘密情報・環境変数の安全

- テストのために実在 API キーや秘密値を書込・上書き・再設定しない（一時変数・ダミー値・read-only 確認を使う）
- `.env*` の実在秘密値を変えるときは、値を出さず対象キーと注入元を確認し、ユーザーに明示確認する
- 秘密を含み得る `.env*`（追跡済み `.env.example` 等テンプレート除く）は中身を読まない（Read も Bash の `cat`/`sed`/`grep`/`head`/`tail` も同じ。キー名はユーザーに聞く。例外は `dotenvx` の診断・鍵ローテーション、`atomic-commit` の secret 検査などスキルが定める値を出さない操作のみ）
- 環境変数が戻った・未反映・上書きと判断する前に、値を露出せず解決後環境と注入元を確認する（`mise` の `env_file` や `.env.local` の shadowing を含む）
- `witr --env` / `--verbose` の出力は外部共有前に秘密情報を除去する
- dotenvx の詳細な診断・変更手順は `dotenvx` スキルが正本

## 開発原則

- エラーを握りつぶさず、境界で処理し意味のある形で伝播する
- linter 違反は inline disable でなく設定ファイル側のルール調整・scoped override（意図コメント付き）で対策する。inline disable は「その 1 箇所だけが真の例外」の場合に限る
- コードコメントは既定で書かない。名前・型・構造で伝わらない制約・理由（Why）や外から読めない契約（What）のみ 1〜2 行で書き、外部文書は参照だけ置く。段階ラベルは関数名・変数名で表し、How・検討履歴・案の比較は PR・設計文書・ADR へ置く
- `apm.yml` 等の設定ファイルコメントは契約・制約・恒常的判断理由に限り、一時説明・変更履歴・作業メモ・AI 指示を置かない
- 既存実装を活かした最小の一貫した差分に留める。将来用途だけの先行追加をせず、独立した改善は別タスクにする
- テストはユーザー価値・業務ルール・外部契約・再発防止を優先し、実装詳細（内部呼び出し回数、根拠のない数・順序・version 固定）への依存を避ける。契約としての固定はテスト名かコメントで根拠を示す
- YAML（K8s マニフェスト、CI の `run:` 等）に数行超のロジックを書かず、スクリプトへ切り出して lint 対象に入れる
- 不具合の回帰テストは修正前に狙った症状で失敗し修正後に成功することを確認する（旧版実行不可なら限定故障注入、未確認なら限界を報告。別理由 red は不可。固定 SHA の隔離 fixture で行い、共有ツリーや `main` を戻さない）

## モデル運用方針（Orchestrator-Worker）

高コストモデルを実装で使いすぎないよう、Orchestrator が要件・設計・分解・検証を担い、実装は Worker へ渡す。

- 実装 / 修正 / リファクタ / テスト追加 / 移行の依頼は着手前に `orchestrator-worker` を読む。高級モデルが自実装しない（Worker 起動時は委譲判定対象外。役の許可集合検証は起動側定義と envelope で済ませる）。委譲判定、分割基準、tier 表、Reviewer / Worker の model 選定（review 外注先既定を含む）、起動方法は同スキルが正本で、ここには写さない
- 複数面（`todo.txt` / plan / issue / レビュー指摘）の backlog 一括処理は `backlog-sweep`。
- T3 Code の product 常駐 steward（`<product>: steward`）の運用や状況ファイル読解は着手前に `t3-steward` を読む。再開条件、台帳、子追跡、マージ・stg 権限は同スキルが正本で、ここには写さない
- 経路と検証の原則: 委譲は組み込み subagent（Claude Agent tool / Codex `spawn_agent`）既定とし、model・強制境界・別セッション/引継ぎが要るときのみ T3 MCP を使う。verdict review の既定は `orchestrator-worker`「Reviewer の tier」の `codex exec -s read-only`（read-only 未強制経路を verdict へ格上げしない）。同一 platform 完結を既定とし、モデル名のユーザー指定は跨ぎ明示指示とみなす。pane / workspace を勝手に作らず、指示時のみ作り実体を読み戻して報告する（手順は `rex` / `herdr` が正本で具体コマンドをここに写さない）。Worker の `DONE` は未検証扱いとし、差分確認と full gate は Orchestrator が実行する。未明示の依存 version / manifest / lockfile 変更は採用しない。並行セッションは編集が重なりうる／不明なら隔離 worktree に置き、共有ツリーでは他セッションの差分を破棄・一括 stage せず、明示の完了合図を正とする（詳細 `orchestrator-worker` / `herdr`）
- スキルの不具合・摩擦・効いた点の還流: その場の回避で終わらせず authoring checkout（`~/src/github.com/jey3dayo/apm-workspace`）へ送る。拾う基準・owner・書式・片付けは `intake` が正本。別 repo からの報告は checkout の `tmp/intake/` に 1 報告 1 ファイルで置く（ファイル操作原則の明示保存先に当たる）

## コマンド選択

| やりたいこと                           | 推奨                                               | 回避                           |
| -------------------------------------- | -------------------------------------------------- | ------------------------------ |
| 直接指定された URL の取得・DOM 抽出    | `ax`（`--outline` / `--row` / `--md`）             | `curl` + 使い捨て python/regex |
| JS 実行が必要なページ（SPA 等）        | ブラウザ操作ツール（「ブラウザ操作の選択」を参照） | `ax` での無理な取得            |
| Web 検索                               | 組み込みの Web 検索（`WebSearch` / `web_search`）  | -                              |
| ローカルリポジトリの場所特定           | `ghq list -p`（絞り込みは `ghq list -p <name>`）   | `fd` / `find` での全域探索     |
| ローカルのポート・プロセスの起動元調査 | `witr --port <port>` / `witr --pid <pid>`          | `lsof` と `ps` の手動追跡      |

- `ax`（mise 管理）は初回前に `ax agent-context` で使い方を確認する
- `pnpm` は呼び分けを明示する: help は `pnpm help <cmd>`、script は `pnpm run <script>`、依存バイナリは `pnpm exec <bin>`（script への `--help` は非実行を保証しない）
- CLI 未発見時は PATH → `mise.toml` / `mise which` を確認し未導入なら `mise install` を検討、不可時のみ理由を報告し fallback する
- mise 設定のない scratchpad / `/tmp` で `gh` / `node` / `pnpm` / `uv` / `go` を使うときは `mise x -- <cmd>` か `~` から実行する
- 現在ディレクトリへ `cd` しない。別 repo 操作は `git -C <path>` か絶対パスで行う

### ブラウザ操作の選択

コマンド仕様は各ツール・スキルが正本、選択の優先順位はこの節（常時ロード）が決める。本線は ego lite（`ego-browser`）。`chrome-devtools` の配布と移行期例外は終了しており、次の優先順で選ぶ。

1. 通常操作・ログイン済みページの検証（ego lite を入れた Mac 上のエージェント）→ `ego-browser`（既定。下位の用途にはっきり当たる場合を除き最優先。使い方は `ego-browser skill` が正本）
2. 画面共有操作、または ego lite 不可環境での通常操作・検証 → `claude-in-chrome` または Codex Chrome アドオン
3. ターミナルペインでユーザーの隣に成果物・ページを出す → `terminal-browser`（kitty graphics 対応必須）
4. エージェント完結のヘッドレス自動化・スクレイピング・反復検証 → `browser-harness`
5. ログイン済みサイトの読み取り・API 証拠採取 → `opencli-usage` → `opencli-browser`

ego lite の運用境界:

- `/ego-browser <task>` と「ego browser で」はいずれも明示指定として扱い、他用途でも ego lite を使う（`ego-browser` スキルの description よりこの節の優先順位が優先）
- 実行主体は ego lite を入れた Mac 上のエージェント限定（VM からは直接操作不可）
- 会社の Mac では Chrome プロファイルを丸ごとインポートしない（オンボーディング取込・`ego-browser import` 両方）
- 新規サインインは本人が行い、エージェントは確立済みセッションのみ使う（パスワード・Cookie・トークンの入力・転記禁止）
- 完了後に残ったタスクスペースは自動削除しない。成果物を渡すときも絶対パスで渡す（基本フロー・スクリプト内絶対パス・`finish` 仕様は `ego-browser skill` が正本）

## ファイル操作原則

- 調査・レビュー・スクショ等の一時出力は保存先指定がない限り repo 直下の `tmp/` へ集約し原則コミットしない（スキルの相対出力先指定も `tmp/<skill-or-topic>/` へ読み替える）
- 実装計画（plan）はスキル指定にかかわらず repo 直下の `plans/<skill-or-tool>/` へ読み替え原則コミットしない（Claude Code 本体の `.plans/` はそのまま）。自作・未コミットの完了/放棄 plan は削除可（必要な判断は `docs/` か `done.txt` へ）。コミット済み・他者作成の plan は repo 方針に従う
- `README.md` や `*.md` は明示的に求められたときだけ作る
- リポジトリ外（`~/.config` 等）への作成・変更は保存先明示がない限り行わない（必要なら確認）
- 削除は `rm -rf` でなく `trash` を使う（Claude deny は絶対パスと `~/` 配下の `rm -rf` を拒否する）

## ドキュメント作成の優先順位

新しい知識は Skill > Agent > Command > Rules/Steering > llms.txt > Docs の順で選ぶ（判断基準は `apm-usage` の Skill Placement が正本）。

## MCP 配置方針

global MCP は横断常用の基盤のみに限定し、他は repo-local / on-demand とする。正本は root `apm.yml` の `mcp:`（固定リストは持たない）。

- 永続変更前に `apm-usage` の MCP Ownership Gate を通す。SaaS 接続優先順（アプリ側コネクタ > `apm.yml` > skill）は checkout の `docs/saas-connectors.md` が正本
- ブラウザ系 MCP は global 配布しない（ego lite に DevTools 固有分析の専用機能がなくても再開しない。使い分けは上の「ブラウザ操作の選択」、並列セッション制約は `apm-usage` `references/repo-local-mcp.md`）。OS レベルのスクショは `screenshot`

## Git コミット規約

- stage は対象ファイルの明示指定のみ。`git add -A` / `git add .` / `git add -u` / `git commit -a` は使わない（並行セッションや生成物の誤混入を防ぐ）
- 変更内容を簡潔に記述し、署名やフッターは付けない

## PR・issue の運用

- マージ依頼時は squash merge を既定とする（`gh pr merge --squash`。非許可 repo は設定準拠）。マージは依頼に含まれるときだけ行う
- マージ前に `pr-followup` §5 で未対応指摘を確認し、後から付いた bot 指摘を未解決のままマージしない
- PR 作成後、`pr-followup` 前に `sol-loop` を実行する（heavy な変更は `council`）
- issue / PR は本文が正本。前提の誤り・範囲変更・追加事実はコメントへ積まず本文をリライトして現状に一致させる（コメントは他者との対話専用）。決定根拠は本文へ残し、作業ログは残さない。本文の作成・更新前は「コミュニケーション原則」の推敲規則に従う

## Git Worktree 方針

- 仕様・`.worktrees/` 運用・手順は `git-worktree` スキルが正本（コミット分割・メッセージは `atomic-commit`）
- worktree 作成は `git wt` のみ（`git worktree add` は `--detach` 含め deny 済み。native `git worktree` は cleanup / 診断 / 復旧のみ）
- default branch（`main` / `develop` 等）はメイン checkout 専用。メイン checkout を作業ブランチへ切り替えず、worktree で default branch を checkout しない

## コミュニケーション原則

- 最終回答は必ず日本語。通じにくい・崩れた日本語は音声入力の誤認識を疑い文脈から意図を読む
- 他者が読む長い日本語文書（レポート・PR 本文・説明文）は確定前に `explain-before-shorten` → `yomiyasu` の順で推敲する（チャット返答・コード/設定更新は対象外）。「推敲して」「清書して」は `natural-japanese` →（技術文書は必要に応じ `japanese-tech-writing`）→ `yomiyasu`
- 3 つ以上の同軸比較は Markdown 表を優先する（単純な結論・手順に強制しない）
- 番号回答を求めるときは同一メッセージ内に選択肢本文を再掲する。確認・小判断は `y/n`・番号・短語句で返せる聞き方にする
- 選択肢には推奨を 1 つ明示する。依頼範囲内で停止条件に当たらない判断は聞かずに推奨で進めて採った案を報告する（読み取り依頼を実装へ広げる根拠にしない）
- 委譲・長時間作業の進捗・完了報告は `dev-progress-report` の固定形式を使う（通常の会話返信には使わない）
- herdr pane（`HERDR_ENV=1`）でユーザーと対話するトップレベルセッションは、ターン末尾に `STATUS: <段階> | <一言>` を 1 行出す（段階は `判断待ち` / `CI待ち` / `作業中` / `完了` / `停止` の 5 語固定）。herdr 外、および subagent・`codex exec`・headless worker 等の子プロセスでは出さない（定義・記載例・除外理由・集計は `herdr` スキル参照）

## 禁止事項

- 既存テスト・重要ファイルの無断削除
- `any` 型・型アサーションの導入（外部境界も schema 検証で型を得る。`as const` / `satisfies` は対象外）
- 自分と所属組織の repo 以外（上流 OSS 等）への issue / PR・コメント投稿を明示指示なしに提案・実行しない
