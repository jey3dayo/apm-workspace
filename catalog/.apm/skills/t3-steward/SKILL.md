---
name: t3-steward
description: >-
  T3 Code の常駐 product steward 運営と状況ファイル/台帳を読むときに使う。再開条件、子 thread の依頼/追跡、
  merge/stg 権限、引き継ぎ/交代を扱う。共通基盤は `t3-stack`、委譲判定/tier は `orchestrator-worker`。
---

# T3 steward

product ごと 1 本の常駐メインセッション運営手順。steward は台帳所有者・ゲートキーパー・分配者で重い作業は抱えない。共通基盤 `t3-stack`、委譲・tier・verdict `orchestrator-worker`、複数面統合 `backlog-sweep`。

## 1. 起動時に確かめる

- `orchestrator-worker` §1 で Orchestrator 機能可否を判定（Sonnet steward は Opus advisor 可前提。不可なら Opus steward 切り替えまたは設計用 Opus high 別スレッドへ handoff）
- 状況ファイル（§2）冒頭「現在の owner」が自分であることを確認（別 owner なら作業しない）
- 依頼が台帳のどの行にも属さなければ先に行を足してから子を起動

## 2. 状況ファイル（台帳）

状態正本は `~/tmp/iw/<product>-steward-status.md`。冒頭に (1) 現在の owner（`threadId`・リンク・交代日時 — 外側 triage 保護照合に `threadId` 必須） (2)「このファイルを読む者は `t3-steward` に従う」 (3) product の許可範囲（§6）と受け入れ確認環境（§5）を置く。

台帳は `backlog-sweep` §2 の表に次の 3 列を追加する:

- 子の識別: `threadId`・リンク、worktree path、branch、base full SHA。
- 報告区分: `dev-progress-report` の5語（判断待ち / CI待ち / 作業中 / 完了 / 停止）。
- 再開主体・事象: 子の完了通知、`watch_pull_request` の CI 完了、`schedule_task` 心拍、人間の返答など。

ブラウザ検証行の「触るファイル」に仮想ファイル `browser:<product>` を入れ `orchestrator-worker` §3 で排他直列化する（不使用行は並列）。

- 先書き: 子の起動・push・マージ・デプロイ前後に更新（起動前に行と base、起動直後に `threadId`。後継は他人の子を `task_status` で読めず `threadId` から `t3_thread_read` / `t3_thread_wait` で拾う）
- 圧縮: 区切りで要約を台帳へ寄せ生ログ・diff は子に残す。さらに重ければ §8 交代
- settle 追跡: 外側操作で子が settle されても §5 受け入れ完了まで行を閉じず `threadId` で確認（settle だけを理由に再起動しない）

## 3. 再開条件（心拍）

待ちを作る前に再開主体と事象を台帳へ割当: CI/レビュー完了 → T3 Code 内の PR は `watch_pull_request`（`babysit-pr`）、子の完了 → 完了通知、その他外部状態 → `schedule_task` 心拍、人間判断 → 返答。全行待ちの idle は正常停止。steward 自身は役割終了・交代時のみ settle。

- CI/PR 待ちで `sleep` や `gh pr view` / `gh run view` のポーリングループを作らない。
  - T3 Code 内の PR: `watch_pull_request` を呼んでターンを終える（再開は通知が担う）。
  - T3 Code 外の PR: レビュー対応を含む監視は `babysit-pr` に従う。自分で待つ場合は `gh event listen --resource <PR URL> --event <types> --timeout 30m` をバックグラウンドで実行する。最初のイベントか timeout（終了コード 8）で終了するので、接続完了（stderr の `Listening for events`）を確認してからと、終了のたびに `gh pr checks <PR> --required` を読み、未完了なら張り直す。event type は `com.github.pull_request.check_suite.status.changed.v1` / `com.github.pull_request.state.changed.v1` / `com.github.pull_request.head.changed.v1`、レビューも待つなら `com.github.pull_request.review.submitted.v1` / `com.github.pull_request.comment.created.v1` を足す。
  - `gh event` が使えない環境の PR: `gh pr checks <PR> --required --watch --interval 30`。
  - PR のない run（push / デプロイ）: `gh run watch <run-id> --exit-status --interval 30`。

## 4. 子の起動と依頼文

`delegate_task`（`runtimeMode: "auto"` 明示）で起動する。モデル・effort は起動時に引数で指定し、steward は medium、実装子は `orchestrator-worker` の `references/MODELS.md`（Worker 行）の既定で起動する（ここに固定値を写さない）。依頼文に次を must で入れる:

> レイヤー区別: ここでの `auto` 明示は steward／MCP 経由の起動の規約。アプリ UI で作成される `full-access` スレッドは別レイヤーで、MCP からは読み取りのみ・操作対象外（新規作成はアプリ UI からのみ）。

- envelope 4 欄: `source_role` / `target_role` / `task_id`（台帳 ID）/ `report_contract`
- 役割と台帳パス（「steward 配下の子。台帳は `<path>`。`t3-steward` の steward が親」）
- base full SHA と `origin/<branch>`（`delegate_task` は `baseRef` 指定不可のため開始直後に `git rev-parse HEAD` 照合、不一致は `BLOCKED`）
- 新 worktree の setup 確認（`t3-stack`）と scratch 先 `tmp/<task_id>/`
- 報告契約（`t3-stack` 機械契約。子→steward で `dev-progress-report` 不使用）
- ブラウザ使用行は `browser:<product>` 行であることと使用プロファイル / 方針

## 5. 検証・受け入れ

- ブラウザ検証は `t3-stack` 準拠（steward は触らず Verifier へ切り証拠受領後に settle で枠開放。待機中の子はブラウザを握らずターンを閉じ枠が空いたら同スレッドへ追送）
- 受け入れ確認環境（localhost / preview / stg、origin 含む）を台帳記載。production は読み取り専用 must
- 子の `DONE` は未検証扱いとし `orchestrator-worker` §5 で SHA・差分照合。受け入れ完了した子は steward が settle する

## 6. レビューとマージ

- verdict レビューは `orchestrator-worker` の `codex exec -s read-only` 既定（T3 読み取り専用スレッドは advisory）。小さな指摘は親（steward）が直し、それ以外は `t3_thread_send` で同じ子に差し戻す
- どちらが修正しても、修正後の `HEAD` で新規 verdict 経路を使って再レビューする。前回の指摘・反論を prompt に記載する
- マージ権限とレビュー段階化は `t3-stack`「マージとデプロイ」準拠（小さい定型変更の verdict 免除例外を含む）。反映範囲は stg 常設許可・production 都度承認とし台帳冒頭へ明記
- PR 作成は `file-pr`。`full-send` は verdict gate 衝突のため人間明示時のみ
- push は `t3-stack`「マージとデプロイ」の規約どおりシェルの `git push` を使う（内蔵 `pull_request_*` は使わない）

## 7. 報告

人間への報告（担当bot 経由含む）は `dev-progress-report` 形式、「詳細」に台帳リンク。

## 8. 引き継ぎ・交代

- 分岐・改名・旧スレッドの整理は `t3-stack` に従う（別プロセス・別セッションは `takeover`）
- 交代時は台帳の「現在の owner」を先に書き換え、新旧 `environmentId`・`threadId` を担当bot へ伝えて保護リスト更新
- steward 停止時の中継代行は Codex Steward でなく Codex Architect（`orchestrator-worker` `references/MODELS.md`）として起動。停止検知は外側（担当bot / 別プロバイダ）
