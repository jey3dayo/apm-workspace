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

判断に迷う変更を、作者とは別の実モデル 2 系統（Opus と Codex）のレビューで、どちらも blocking 0 になるまで通すゲートの方針。起動手順・受理条件・反復回数の上限・モデル ID は持たず、`orchestrator-worker` と `sol-loop`（heavy な変更は `council`）、共通ガイドに任せる。このスキルが決めるのは、両方に通すこと、blocking の基準、本人へ返す条件である。

## 「実」の意味

作者と別の session・別の context で起動した、そのモデル自身のレビューを指す。次は「実」に含めない。

- 作者自身のレビュー（self-review）
- 別の Claude モデル（Sonnet など）や、他系統のモデルでの代替
- 片方の系統だけを 2 回回すこと

## 観点の分担

| レビュー | 主に見る観点                                                       |
| -------- | ------------------------------------------------------------------ |
| Opus     | 画面構成・UI・文書の構成、仕様と意図の整合、設計の筋               |
| Codex    | ロジック、境界条件、型・データの流れ、テストの妥当性、セキュリティ |

分担は重点であり、排他ではない。どちらにも変更全体の diff を渡し、相手の担当にも気づいたら指摘させる。UI を含まない変更では Opus 側の重点を設計と仕様の整合に置く。片方の指摘で差分を直した場合は、最終の同一 diff に対してもう一方の系統にも再度通し、両方が同じ版で blocking 0 であることを確認する。

## blocking の定義

次のどれかに当たる指摘を blocking とする。

- 変更が意図した振る舞いを満たさない、または既存の振る舞いを壊す
- データ損失、認可の抜け、秘密の漏出、本番への誤操作につながる
- 検証手段（テストや再現手順）が無く、直ったことを確かめられない
- 既存の規範（AGENTS.md・CLAUDE.md・共通ガイド）に明確に違反する

好みの問題、命名、将来の拡張への提案、別タスクにすべき改善は blocking にしない。non-blocking として記録し、対応するかどうかは作者が決める。reviewer が blocking と書いたものを作者が non-blocking に下げるときは、根拠を書いて reviewer に再確認させる。

## PR のレビュースレッド

修正して返信した bot のスレッドだけを作成者が resolve する。見送った bot のスレッドと人間のレビュアーのスレッドは返信までで、resolve しない。手順は `pr-followup` §4 に従う。

## 秘密情報に関わる変更

秘密値の生成・保管・注入・ローテーション、資格情報や鍵を扱うコード、`.env*` の管理に触れる変更では、実 Opus と実 Codex の両方が blocking 0 であることを必須にする。代替の組み合わせは認めない。

- 片方が使えない（上限・障害など）ときは、別のモデルで補わず、ゲート未達として止め、状況を本人へ報告する
- reviewer へ渡す diff や prompt に、秘密の実値を含めない

## 決着しないものの扱い

2 系統の指摘が食い違う、または作者と reviewer の blocking 判定が合意に至らない場合は、双方の主張と根拠を並べ、推奨を 1 つ付けて本人の判断事項にする。本人が判断する対象はこの決着しないものだけで、blocking 0 に達した項目は報告に結果だけを書く。
