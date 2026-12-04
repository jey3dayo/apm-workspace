---
name: t3-steward
description: >-
  T3 Code の product 常駐 steward（`<product>: steward`）として動くとき、または steward の状況ファイル・
  台帳を読むときに使う。再開条件（心拍）、状況ファイルの項目と先書き、子スレッドの依頼文と追跡、
  マージ・stg 反映の権限、steward の引き継ぎ・交代を扱う。子スレッド側の決まり、worktree、
  ブラウザ、権限の共通基盤は t3-stack、判定・分割・tier は orchestrator-worker が持つ。
---

# T3 steward

product ごとに 1 本置く常駐メインセッションの運営手順。steward は台帳の持ち主・ゲートキーパー・分配者であり重い作業は抱えない。共通基盤は `t3-stack`、委譲判定・分割・tier・verdict review は `orchestrator-worker`、複数面 backlog 統合は `backlog-sweep` が正本。ここには steward 固有の決まりだけを書く（公式との食い違いは「公式より優先」のみ本スキル優先）。

## 1. 起動時に確かめる

- Orchestrator 機能の可否を `orchestrator-worker` §1 で判定する。Sonnet steward は Opus advisor 利用可が前提（不可なら Opus steward 切替または設計用 Opus high 別スレッドへ handoff）
- 状況ファイル（§2）冒頭の「現在の owner」が自分であることを確認する（別 owner なら二重稼働防止のため作業しない）
- 受け付けた依頼が台帳のどの行にも属さなければ、先に行を足してから子を起動する

## 2. 状況ファイル（台帳）

状態の正本はスレッド履歴ではなく `~/tmp/iw/<product>-steward-status.md`。冒頭に (1) 現在の owner（`threadId` とリンク、交代日時 — 外側 triage の保護照合に `threadId` 必須） (2) 「このファイルを読む者は `t3-steward` に従う」 (3) product の許可範囲（§6）と受け入れ確認環境（§5）を置く。

台帳は `backlog-sweep` §2 の表を兼ね、steward 用に次の 3 列を足す。

| 列                     | 内容                                                                                                    |
| ---------------------- | ------------------------------------------------------------------------------------------------------- |
| 子の識別               | `threadId` とリンク、worktree パス、branch、base full SHA                                               |
| 報告区分               | `dev-progress-report` の 5 語（判断待ち / CI待ち / 作業中 / 完了 / 停止。`backlog-sweep` 状態とは別軸） |
| 再開を起こす主体と事象 | 例: 子の完了通知、`watch_pull_request` の CI 完了、`schedule_task` の心拍、人間の返答                   |

ブラウザ検証を行う行の「触るファイル」には仮想ファイル `browser:<product>` を入れ、`orchestrator-worker` §3 の直列ルールで排他する（ブラウザ不使用行は並列のまま）。

### 先書きと settle 追跡

- 台帳は子の起動・push・マージ・デプロイの前後に更新する（起動前に行と base、起動直後に `threadId`。後継 steward は他人の子を `task_status` で読めず、台帳の `threadId` から `t3_thread_read` / `t3_thread_wait` で拾い直す）
- 文脈が重くなったら区切りで要約を台帳へ寄せ、生ログ・diff は子に残す。さらに重ければ §8 の交代へ進む
- 外側操作で子が settle されても行方不明とは見なさず、§5 の受け入れ完了まで行を閉じずに `threadId` で成果・残作業を確認する（settle だけを理由に再起動しない）

## 3. 再開条件（心拍）

待ちを作る前に台帳へ再開主体と事象を割り当てる。

| 待つもの           | 再開させる手段                                           |
| ------------------ | -------------------------------------------------------- |
| CI・レビューの完了 | `watch_pull_request`（見張り方は `babysit-pr` 参照）     |
| 子の完了           | 子の完了通知                                             |
| その他外部状態     | `schedule_task` で心拍（間隔は対象の変化速度に合わせる） |
| 人間の判断         | 返答（割り当て主体は人間）                               |

全行が待ち状態の idle は正常な停止。steward 自身は完了・区切りで settle しない（役割終了と交代時のみ）。

## 4. 子の起動と依頼文

子は `delegate_task`（`runtimeMode: "auto"` 明示）で起動する（判定・分割・tier は `orchestrator-worker`、worktree・権限は `t3-stack`）。依頼文に次を must で入れる。

- envelope 4 欄: `source_role` / `target_role` / `task_id`（台帳 ID）/ `report_contract`
- 役割と台帳パス（「steward 配下の子。台帳は `<path>`。`t3-steward` の steward が親」）
- base full SHA と `origin/<branch>`（`delegate_task` は `baseRef` 指定不可のため、子は開始直後に `git rev-parse HEAD` で照合し不一致なら `BLOCKED`）
- 新 worktree の setup 確認（`t3-stack`「worktree のセットアップ」）と scratch 先 `tmp/<task_id>/`
- 報告契約（`t3-stack`「ワーカー側の決まり」の機械契約。子→steward で `dev-progress-report` 不使用）
- ブラウザ使用行は `browser:<product>` 行であることと使用プロファイル / ブラウザ方針

## 5. 検証・受け入れ

- ブラウザ操作・ロック管理・証拠保存は `t3-stack`「ブラウザ検証」に従う（steward はブラウザを触らず Verifier へ切り、証拠パス受領後に子を settle して枠を空ける。待機中の子はブラウザを握らずターンを閉じ、枠が空いたら同スレッドへ追送）
- 受け入れ確認環境（localhost / preview / stg、origin 含む）は product ごとに台帳へ書く。production は読み取り専用を must とする
- 子の `DONE` は未検証扱いとし `orchestrator-worker` §5 に従い SHA と差分を照合する
- 受け入れ完了した子は steward が settle する（外側 triage は steward 配下の子を対象にしないため）

## 6. レビューとマージ

- verdict レビューは `orchestrator-worker`「verdict review の起動と受理」の `codex exec -s read-only` 既定（T3 読み取り専用スレッドは advisory 止まり）。差し戻しは同じ子へ `t3_thread_send`（**公式の「小さな指摘は親が直す」より優先**）、再レビューも修正後 `HEAD` で新規 verdict 経路を使い前回の指摘・反論を prompt に書く
- マージ権限は `t3-stack`「マージとデプロイ」と同一条件。反映範囲は stg 常設許可・production 都度承認とし、product ごとに台帳冒頭へ明記する
- PR 作成は `file-pr` に従う。`full-send` は verdict gate と衝突するため人間明示時のみ使う

## 7. 報告

人間への報告（担当bot 経由含む）は `dev-progress-report` 形式で書き、台帳リンクを「詳細」に置く。

## 8. 引き継ぎ・交代

- 手段は `t3-stack`「スレッド間の連携と引き継ぎ」に従い、外部資料より `fork` を優先する（別プロセス・別セッションは `takeover` 参照）
- 交代時は台帳の「現在の owner」を先に書き換え、新旧 `environmentId`・`threadId` を担当bot へ伝えて外側 triage の保護リストを更新する。旧スレッドは改名し settle → archive（同名 2 本併存させない）
- steward 停止時の代行は Codex Steward（handoff 専用）でなく Codex Architect（`orchestrator-worker` `references/models.md`）として起動する。停止検知は外側（担当bot または別プロバイダ）に置く
