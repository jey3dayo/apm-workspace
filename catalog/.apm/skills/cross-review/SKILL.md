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

判断に迷う変更を、作者と別の実モデル 2 系統（Opus と Codex）で両方 blocking 0 まで通すゲート方針。起動手順・受理条件・上限・モデル ID は `orchestrator-worker` / `sol-loop`（heavy は `council`）が正本。

Out of scope: 他人の PR へのレビュー提出・pending review の作成や追記は `pr-review-submit`。自分の PR に付いた指摘への対応は `pr-followup`。

## 「実」の定義と観点分担

「実」は作者と別 session・別 context で起動した当該モデル自身のレビューを指し、self-review・他モデル代替（Sonnet 等）・片系統 2 回は不可。

| レビュー | 主な重点（非排他・全 diff を渡し相手領域も指摘可）                            |
| -------- | ----------------------------------------------------------------------------- |
| Opus     | 画面・UI・文書構成、仕様と意図の整合、設計の筋（UI なしは設計・仕様整合重視） |
| Codex    | ロジック、境界条件、型・データ流、テスト妥当性、セキュリティ                  |

片方の指摘で修正したら、最終同一 diff へもう一方も再通し、両系統が同じ版で blocking 0 であることを確認する。

## blocking 基準・PR スレッド

- blocking: 意図未達/既存破壊 / データ損失・認可抜け・秘密漏出・本番誤操作 / 検証手段欠如 / 既存規範（AGENTS.md・CLAUDE.md・共通ガイド）への明確な違反
- non-blocking: 好み・命名・将来拡張・別タスク改善（記録のみ、対応は作者判断）。reviewer が blocking とした項目を下げる場合は根拠を添えて再確認させる
- PR スレッド: 修正返信済みの bot スレッドのみ作成者が resolve。見送り bot と人間スレッドは返信まで（`pr-followup` §4 準拠）

## 秘密情報に関わる変更・決着しない項目

- 秘密値の生成・保管・注入・ローテーション、資格情報・鍵コード、`.env*` 管理変更は実 Opus + 実 Codex 両方 blocking 0 必須（代替禁止）。片方利用不可（上限・障害）時は補わずゲート未達で停止報告。diff / prompt に秘密実値を含めない
- 2 系統の食い違いや blocking 判定未合意のみ、双方の主張・根拠＋推奨 1 つを添えて本人判断へ渡す（blocking 0 項目は結果のみ報告）
