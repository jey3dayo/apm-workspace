---
name: backlog-sweep
description: >-
  未着手 task が todo.txt / plans / issue / PR review / CI など2面以上に散り、全体を捌く依頼
  （「溜まってるタスクを消化」「backlog を回して」）に使う。台帳を一表にし、通常は組み込み worker、指示時のみ常駐 pane pool へ振り分ける。
  単一 task は `orchestrator-worker`。
---

# Backlog Sweep

1タスクの委譲は `orchestrator-worker`、本スキルは残作業全体を対象に、散らばった台帳を 1 つの表へ畳んで Worker プールへ流し続ける運用を定義する。tier 表・委譲判定・分割基準・受領後検証の正本は `orchestrator-worker` に置き、本スキルは台帳統合・プール編成・振り分けループ・終了条件の 4 点だけを持つ。

プロジェクトを調査して新たに見つかった課題を報告する場合は `project-inventory`。

## 1. 発火するか判定する

未着手タスクが 2 面以上（`todo.txt`、`plans/`、GitHub issue、PR レビュー指摘、CI 失敗一覧、APM workspace authoring checkout `~/src/github.com/jey3dayo/apm-workspace` の `tmp/intake/` など）に散っているときだけ使う。1 面だけなら `orchestrator-worker` で普通に委譲する。件数は判定に使わない。

完了条件: 対象の面を列挙し、2 面以上あることを示した。

## 2. 台帳を1つの表に畳む

各面の未着手項目を 1 つの表へ集める。1 行 = Worker へ渡す 1 タスクとし、`orchestrator-worker` §3 の 3 点（触るファイル / 完了条件 / 検証コマンド）が書ける粒度にする（書けない行は分割または調査タスクとして分離）。

| 列           | 内容                                               |
| ------------ | -------------------------------------------------- |
| ID           | 通し番号                                           |
| 出典         | どの面から来たか（重複検出と消化後の元の面更新用） |
| 触るファイル | 他行と互いに素か判定する集合                       |
| 完了条件     | Worker の停止条件                                  |
| 検証コマンド | その行だけで通せる test / typecheck / lint         |
| 割当         | プール内の担当 member                              |
| 状態         | 未着手 / 実行中 / 検証待ち / 完了                  |

- 触るファイルが重なる行は統合または直列化（並列化するなら worktree 分離）
- 長時間セッションで context 圧縮が見込まれる場合は `tmp/backlog-sweep/<topic>.md` へ永続化する（再送・取りこぼし防止）

完了条件: 全行の全列が埋まり、触るファイルの重なりが解消されている。

## 3. Worker プールを組む

既定は組み込み subagent（Claude: Agent tool / `SendMessage`、Codex: `spawn_agent`）。並列 Worker を T3 スレッドで立てる場合は `t3-stack` を使う。並列起動・再利用・完了 agent の扱いは `orchestrator-worker` §4 に従う。

- tier は編成時に固定し、実行中に組み替えない（既定 Worker N 枚 + 昇格先 1 枚）:
  - `luna`×N + `opus`×1（Claude orchestrator + Codex Worker の混成。ユーザーのモデル指定は platform 横断の明示指示にあたる）
  - `sonnet`×N + `opus`×1（Claude 完結）
  - `luna`×N + `sol`×1（Codex 完結）
- 昇格先へ回すのは `orchestrator-worker` の昇格 3 条件（難しいデバッグ / セキュリティ境界 / 複数案のトレードオフ判断）該当行のみ

完了条件: 編成（tier と枚数）を提示した。

## 4. 振り分ける

- バリアを置かず、返った Worker から順に処理して次の行を送る
- 1 行返るたびに `orchestrator-worker` §5 の検証（`git diff` 実見 / 定義外変更の有無 / 検証コマンド通過）を終えてから表を更新し、検証前に次を送らない
- 報告から出た派生タスクはその場で実装させず表へ新行追加し、表経由でのみ流す
- 消化した行は出典の面（`todo.txt` / plan / issue）へ結果を反映する

完了条件: 全行が完了か明示的な見送りとして記録されている。

## 5. 終わる

全行完了または人間の停止指示で終了する。中断時は表の現在状態を `tmp/backlog-sweep/<topic>.md` へ書き出し、組み込み subagent は `orchestrator-worker` §4 のとおり不要な完了 agent だけ閉じる。

完了条件: 表の最終状態と出典の面への反映済みを報告した。
