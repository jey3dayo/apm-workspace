---
description: AI collaboration guide shared by every repository
---

# AI 開発協働ガイド

全リポジトリ共通の AI 協働ルール。リポ固有ルールは各リポの `AGENTS.md` / steering に置く。

## 正本スキル

- 実装・修正・リファクタ・テスト追加・移行は着手前に `orchestrator-worker` を読み、高級モデルが自実装しない（Worker 起動時は対象外）。検証粒度（DoD）・独立レビュー・出荷・並行セッションも同スキルが正本
- 開発原則（diff の整え方）は `polish`、commit は `atomic-commit`、PR 作成は `file-pr`、PR の指摘対応・マージ前確認は `pr-followup`、他者 PR のレビュー提出は `pr-review-submit`、worktree は `git-worktree`、MCP・スキル配置は `apm-usage`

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
- `witr --env` / `--verbose` 出力は外部共有前に秘密情報を除去する

## ブラウザ操作の選択

コマンド仕様は各スキル正本、選択優先順位はこの節が決める。本線は ego lite（`ego-browser`）:

1. 通常操作・ログイン済みページ検証（ego lite 導入済み Mac 上のエージェント）→ `ego-browser`（最優先、使い方は `ego-browser skill` 正本）
2. 画面共有操作、または ego lite 不可環境 → `claude-in-chrome` または Codex Chrome アドオン
3. ヘッドレス自動化・スクレイピング・反復検証 → `browser-harness`
4. ログイン済みサイト読み取り・API 証拠採取 → `opencli-usage` → `opencli-browser`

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

## コミュニケーション原則

- 最終回答は必ず日本語
- 他者が読む長い日本語文書（レポート・PR 本文・説明文）は確定前に `explain-before-shorten` → `yomiyasu` で推敲する（チャット返答・コード/設定更新は除外）。「推敲して」「清書して」も `yomiyasu` が担当で、`natural-japanese` は名前で呼ばれたときだけ使う
- herdr pane（`HERDR_ENV=1`）で対話するトップレベルセッションは、ターン末尾に `STATUS: <段階> | <一言>` を 1 行出す（段階は `判断待ち` / `CI待ち` / `作業中` / `完了` / `停止` の 5 語固定）。herdr 外、および subagent・`codex exec`・headless worker 等の子プロセスでは出さない（詳細は `herdr` スキル参照）

## 禁止事項

- 既存テスト・重要ファイルの無断削除
- `any` 型・型アサーションの導入（外部境界は schema 検証で型を得る。`as const` / `satisfies` は対象外）
- 自分と所属組織以外の repo（上流 OSS 等）への issue / PR・コメント投稿の無断提案・実行
