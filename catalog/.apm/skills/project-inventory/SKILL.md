---
name: project-inventory
description: >-
  プロジェクト／コードベースの一回限りの read-only 棚卸しを複数監査でまとめて報告するときに使う
  （「プロジェクトの棚卸し」「コードベースの総点検」）。対象に合う監査トラックだけを選び、修正はしない。
  定期監査や Issue 化は `scheduled-audit-ops`（repo にある場合）。
context: fork
agent: researcher
background: false
argument-hint: "[repo-or-path] [focus]"
---

# Project Inventory

Vox（@Voxyz_ai）の 6 プロンプト集（https://x.com/Voxyz_ai/status/2122011755240984607）を束ねる読み取り専用の棚卸し役。機械的に全部回さず、対象と依頼の文脈に効くトラックだけを選び、見送り理由も報告に残す。

## トラック候補（6 プロンプト）

1. The State Machine Hunter — `state-machine-audit` の手順で状態まわりの総点検。複雑な状態管理・状態起因バグがあるときに効く
2. The Open-Source Scout — 着手前に OSS を比較する型。棚卸し中に「これから作る機能」の相談が混ざったときだけ拾う
3. The Bug Triager — 頻度×深刻度（各 1〜10）で採点し、積が閾値（既定 5、案件に応じ調整）未満は issue 化候補として報告に留め、閾値以上を優先修正候補として報告（コードは触らず、未依頼の稀な将来ケースは設計しない）。open issue / 既知バグが溜まっているときに拾う
4. The Closer — 最後までやり切る・削除前確認・平易な recap を行う実施スタイル。選定対象外で常時適用
5. The CI Auditor — `gh` で直近 150 回の CI runs をキュー待ち / setup（checkout・依存・キャッシュ）/ 実行に分解し、遅い上位 5 ジョブを秒数内訳付きで報告（変更なし）。CI の遅さ・不安定さがあるときに拾う
6. The Rebuilder — 「今日ゼロから作り直すなら何を残すか」。残す／捨てる線引きや締めのレンズとして拾う

## 手順

1. 範囲確定: 対象リポとコミットを固定し、`AGENTS.md` / `CLAUDE.md` を先に読む
2. 選定: 引数・リポ近況（直近 issue / PR / CI）・前回報告書だけから今回回すトラックを選ぶ（fork は会話履歴を見られない。The Closer は常時適用）。選定理由は報告書冒頭へ書く
3. 実行: 選んだトラックごとに読み取り専用 subagent を並列実行（Bug Triager は issue 化せず候補報告まで、状態トラックは `state-machine-audit` 手順そのまま）
4. 統合報告: トラック別要約＋横断の優先順位＋見送り理由に畳む。未取得計測（権限・履歴不足等）は「未計測」とし推測補完しない。ファイル化は親セッションが行う

## 境界

- 報告まで。修正・実装・Issue 化は別作業
- 既知の残作業を複数の台帳から集めて消化する場合は `backlog-sweep`
- CI 失敗デバッグは `gh-fix-ci`（CI Auditor は遅さ・不安定さの計測のみ）
- 汎用コードベース監査（`improve` 等）とは別で、Vox 6 プロンプト選定に限る
- 単体トラック依頼は束ねない（例: 状態だけなら `state-machine-audit` を直接使う）
