---
name: cross-review
description: >-
  Cross-review gate for changes where the author is unsure: pass a real Opus review
  and a real Codex review (sol-loop or equivalent) until both report zero blocking
  findings. Defines the review split, what counts as blocking, bot/human thread
  discipline, the stricter rule for secrets-related changes, and what is left for the
  user to decide. Use when asked to cross-review, or when another skill requires this gate.
---

# Cross Review

判断に迷う変更を、作者とは別の実モデル 2 系統（Opus と Codex）のレビューで、どちらも blocking 0 になるまで通すゲートの方針。レビューの起動手順と受理条件は持たない。それらは `orchestrator-worker`（Reviewer の tier）と `sol-loop` が持つ。このスキルは、何を両方に通し、何を blocking とし、どこで本人に返すかを決める。

## 「実」の意味

作者と別の session・別の context で起動した、そのモデル自身のレビューを指す。次は「実」に含めない。

- 作者自身のレビュー（self-review）
- 別の Claude モデル（Sonnet など）や、他系統のモデルでの代替
- 片方の系統だけを 2 回回すこと

具体的なモデル ID と effort は `orchestrator-worker/references/models.md` が正本。ここには書かない。

## 使うとき

- 設計や仕様に複数案があり、自分では決めきれない変更
- 認証・認可・配布・永続データ・外部公開の境界に触れる変更
- 作者が「見落としているかもしれない」と感じる非軽微な変更

軽微で機械的な変更には使わない。通常の反復レビューは `sol-loop`、複数プロバイダでの合議は `council`。cross-review はそれらを置き換えず、「Opus と Codex の両方が必要」という方針を足す。

## 観点の分担

| レビュー | 主に見る観点                                                       |
| -------- | ------------------------------------------------------------------ |
| Opus     | 画面構成・UI・文書の構成、仕様と意図の整合、設計の筋               |
| Codex    | ロジック、境界条件、型・データの流れ、テストの妥当性、セキュリティ |

分担は重点であり、排他ではない。どちらにも変更全体の diff を渡し、相手の担当にも気づいたら指摘させる。UI を含まない変更では Opus 側の重点を設計と仕様の整合に置く。

## blocking の定義

次のどれかに当たる指摘を blocking とする。

- 変更が意図した振る舞いを満たさない、または既存の振る舞いを壊す
- データ損失、認可の抜け、秘密の漏出、本番への誤操作につながる
- 検証手段（テストや再現手順）が無く、直ったことを確かめられない
- 既存の規範（AGENTS.md・CLAUDE.md・共通ガイド）に明確に違反する

好みの問題、命名、将来の拡張への提案、別タスクにすべき改善は blocking にしない。non-blocking として記録し、対応するかどうかは作者が決める。reviewer が blocking と書いたものを作者が non-blocking に下げるときは、根拠を書いて reviewer に再確認させる。

## 進め方

1. 変更を固定する（SHA と diff）。Opus と Codex の両方に同じ対象を渡す。
2. 両方のレビューを受ける。Codex 側の起動は `sol-loop` または `orchestrator-worker` の verdict review に従う。
3. blocking を直し、固定し直して、指摘を出した側に再確認させる。もう一方の系統も、修正が入った diff には再度通す。
4. 両方が blocking 0 になったら通過。再レビューの回数上限は `sol-loop` と共通ガイドに従う。

## PR のレビュースレッド

bot のレビュースレッド（Codex bot など）は、修正して返信したあとに作成者が自分で resolve する。人間のレビュアーのスレッドは返信までで、resolve は人間に任せる。見送った bot のスレッドは返信だけで open のままにする。手順は `pr-followup` の §4 が正本。

## 秘密情報に関わる変更

秘密値の生成・保管・注入・ローテーション、資格情報や鍵を扱うコード、`.env*` の管理に触れる変更では、実 Opus と実 Codex の両方が blocking 0 であることを必須にする。代替の組み合わせは認めない。

- 片方が使えない（上限・障害など）ときは、別のモデルで補わず、ゲート未達として止め、状況を本人へ報告する
- reviewer へ渡す diff や prompt に、秘密の実値を含めない

## 決着しないものの扱い

2 系統の指摘が食い違う、または作者と reviewer の blocking 判定が合意に至らない場合は、双方の主張と根拠を並べ、推奨を 1 つ付けて本人の判断事項にする。本人が判断する対象はこの決着しないものだけで、blocking 0 に達した項目は報告に結果だけを書く。

## 報告

通過したら、対象の SHA、各系統の verdict（blocking 数）、non-blocking の扱い、本人の判断事項を書く。レビューを実行できなかった系統があれば、通過ではなく未達として書く。
