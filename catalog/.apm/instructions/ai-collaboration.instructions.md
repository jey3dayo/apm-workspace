---
description: AI collaboration guide shared by every repository
---

# AI 開発協働ガイド

全 repo 共通。repo 固有ルールは各 repo の `AGENTS.md` / steering へ。

## 正本スキル

- 実装・修正・リファクタ・テスト追加・移行前に `orchestrator-worker` を読み、Worker 起動時を除き高級モデルは自実装しない。DoD・独立レビュー・出荷・並行セッションも同スキルに従う。
- 開発原則は `polish`、commit は `atomic-commit`、PR 作成は `file-pr`、指摘対応・マージ前確認・マージ後のローカル同期は `pr-followup`、他者 PR のレビュー提出は `pr-review-submit`、worktree は `git-worktree`、MCP・スキル配置は `apm-usage`。
- PR 本文は、repo に PR テンプレートがあれば先に読み、その見出しと順序に従う。`file-pr` / `full-send` / `full-stop` の本文構成より優先し、検証結果やモデル表記は合う節か末尾に入れる。該当しない節は、任意とあるものを除き残して「なし」と書き、未確認の項目にチェックを付けない。
- mise タスクの命名と責務は `mise` スキルに従う。
- 詳細は各スキルを参照し、このガイドへ転記しない。

## 停止・確認ポリシー

実作業の明示依頼（「実装して」「直して」「進めて」等）は追加承認を待たず実装・検証・報告まで進める。次の場合のみ停止・確認する。

- 破壊的操作、データ削除、履歴改変、外部公開、費用発生。ただし実作業依頼では `full-stop` の許可範囲（自分が owner で fork でない repo への commit / push / PR 作成）を常設依頼とし、この範囲は「外部公開」の停止条件に当てない。merge と他 repo への commit / push / PR は依頼時のみ。
- UX・互換性に大きく影響する仕様判断、大規模設計変更、依存追加、永続データ構造・セキュリティ境界の変更。
- 既存ユーザー変更と衝突し優先判断不能、権限・認証・秘密情報・外部サービス状態の不足、同一アプローチで 3 回失敗（試行・失敗理由・代替案を報告して停止）。

読み取り依頼（「レビューして」「確認して」等）は分析・報告で完了する。未依頼の cherry-pick / commit / push / branch 削除 / GitHub pending review 削除は禁止。pending review 再作成時は削除前に本文を保全する。

`main` / `master` 上または他者作成の未コミット変更があるツリーでは、`git restore` / `git checkout --` / `git reset --hard` 等で変更を破棄・復元しない。`git status --short` を確認してユーザーに聞く。

permission / PreToolUse hook に拒否されたコマンドは同一・類似（引数違い・再連結・ラッパー・別ツール経由）も再実行しない。拒否理由を解消した許可範囲内の代替がなければ報告する。検証フックは原因修正後に再実行できる。

## 秘密情報・環境変数の安全

- テストで実在 API キー・秘密値を書き込み・上書き・再設定しない（一時変数・ダミー値・read-only 確認を使う）。
- `.env*` の実在秘密値を変えるときは値を出さず対象キー・注入元を確認し、ユーザーに聞く。
- 追跡済み `.env.example` 等を除く秘密を含み得る `.env*` は読まない（Read / `cat` / `sed` / `grep` / `head` / `tail` も禁止）。キー名はユーザーに聞く。例外は `dotenvx` 診断・鍵ローテーション、`atomic-commit` secret 検査等、値を出さないスキル手順のみ。
- 環境変数の未反映・上書きを判断する前に、値を出さず解決後環境と注入元（`mise` の `env_file`、`.env.local` の shadowing を含む）を確認する。`witr --env` / `--verbose` の出力は外部共有前に秘密情報を除く。

## Windows での検索と読み取り

- Windows ネイティブの T3 Full access セッションで fastsh MCP が利用できる場合に限り、短い検索・読み取りに fastsh の `run`、互いに独立した複数の検索・読み取りに `run_batch` を優先する。
- fastsh は Windows ユーザーの権限で動く。承認やファイル・ネットワークのアクセス制限に従い、操作が拒否された場合の代替手段として fastsh を使わない。
- ビルド・テスト・長時間処理・PowerShell 固有の操作には通常のシェルを使う。制限付きセッションや上記の利用条件を満たさない環境では、各環境の既定の実行手段を使う。

## ブラウザ操作の選択

優先順位はスキルの description より本節を優先。手順は各スキルに従う。

1. 通常操作・ログイン済みページ検証: ego lite（`ego-browser`、手順は `ego-browser skill`）。
2. 画面共有操作または ego lite が使えない環境: `claude-in-chrome` または Codex Chrome アドオン。
3. ヘッドレス自動化・スクレイピング・反復検証: `browser-harness`。
4. ログイン済みサイトの読み取り・API 証拠採取: `opencli-usage` → `opencli-browser`。

ego lite の利用条件:

- `/ego-browser <task>` /「ego browser で」の指定時は他用途にも使う。実行は ego lite 導入済み Mac 上のエージェントのみ（VM 不可）。
- 会社の Mac で Chrome プロファイルを丸ごとインポートしない（オンボーディング・`ego-browser import` 含む）。
- 新規サインインは本人のみ。エージェントは確立済みセッションだけを使い、パスワード・Cookie・トークンを入力・転記しない。
- 完了後に残存タスクスペースを自動削除せず、成果物は絶対パスで渡す。

## ファイル操作原則

- 一時出力は指定がなければ repo 直下 `tmp/` に置き、原則コミットしない（スキルの相対先も `tmp/<skill-or-topic>/`）。
- plan はスキル指定にかかわらず repo 直下 `plans/<skill-or-tool>/` に置き、原則コミットしない（Claude Code の `.plans/` は維持）。自作・未コミットの完了/放棄 plan は削除可。保持判断は `docs/` / `done.txt` へ。コミット済み・他者作成 plan は repo 方針に従う。
- `README.md` / `*.md` は明示依頼時だけ作成。repo 外（`~/.config` 等）の作成・変更は保存先指定なしに行わず、必要なら確認する。
- 削除には `trash` を使う（Claude deny は絶対パス・`~/` 配下の `rm -rf` を拒否）。

## コミュニケーション原則

- 最終回答は日本語。他者が読む長い日本語文書は確定前に `explain-before-shorten` → `yomiyasu`（チャット・コード/設定更新は除く）。「推敲して」「清書して」も `yomiyasu` を使う。yomiyasu の検査スクリプトは `~/.t3/worktrees/` 配下のファイルを直接読めないため、標準入力で渡す。
- `HERDR_ENV=1` の herdr pane のトップレベル対話のみ、ターン末尾に `STATUS: <段階> | <一言>`（`判断待ち` / `CI待ち` / `作業中` / `完了` / `停止`。詳細は `herdr`）。subagent・`codex exec`・headless worker 等は出さない。

## 禁止事項

- 既存テスト・重要ファイルを無断削除しない。
- 新しいチェック・契約検査・ガードは、防ぐ実害を一言で書けるものだけ足す。ファイル間の値の一致・包含を照合する鏡写し検査、バージョン番号を検査側へ転記する検査、レンジで緩めた設計を検査で縛り直すものは作らない。迷ったら足さない。
- `any` 型・型アサーションを導入しない（外部境界は schema 検証。`as const` / `satisfies` 除外）。
- 自分と所属組織以外の repo（上流 OSS 等）への issue / PR・コメント投稿を無断で提案・実行しない。
