---
name: project-inventory
description: >-
  プロジェクト／コードベースを一度だけ read-only 棚卸しし、対象トラックを選んで統合報告する
  （「プロジェクトの棚卸し」「コードベースの総点検」）。修正・定期監査はしない。
  定期監査や Issue 化は `scheduled-audit-ops`（repo にある場合）。
context: fork
agent: researcher
background: false
argument-hint: "[repo-or-path] [focus]"
---

# Project Inventory

Vox（@Voxyz_ai）の 6 プロンプト集（https://x.com/Voxyz_ai/status/2122011755240984607）を束ねる読み取り専用の棚卸し役。機械的に全部回さず、対象と依頼の文脈に効くトラックだけを選び、見送り理由も報告に残す。

## トラック候補（6 プロンプト）

1. The State Machine Hunter — `state-machine-audit`。複雑な状態管理や状態起因バグを全点検。
2. The Open-Source Scout — OSS 比較。棚卸し中に未着手機能の相談が出た場合のみ。
3. The Bug Triager — 頻度・深刻度を各1〜10で採点。積が閾値未満（既定5）は issue 候補、以上は優先修正候補として報告のみ。既知バグ・open issue が多い場合。コード変更や未依頼の稀な将来ケース設計はしない。
4. The Closer — 最後までやり切り、削除前確認、平易な recap。常時適用。
5. The CI Auditor — `gh` で直近150回を queue/setup（checkout・依存・cache）/実行に分け、遅い上位5 job を秒数内訳で報告。CI の遅さ・不安定さがある場合のみ。
6. The Rebuilder — 「今日ゼロから作るなら何を残すか」の観点で残す/捨てる線を検討。

## 手順

1. 対象 repo・commit を固定し、`AGENTS.md` / `CLAUDE.md` を先に読む。
2. 引数・repo の直近 issue / PR / CI・前回報告だけでトラックを選ぶ（fork は会話履歴を読めない）。Closer は常時適用。理由を報告冒頭に記す。
3. 選んだトラックを read-only subagent で並列実行する。Bug Triager は issue 化せず候補まで、状態監査は `state-machine-audit` に従う。
4. トラック別要約・横断優先順位・見送り理由を統合する。未取得値は推測せず「未計測」とする。ファイル化は親セッションのみ。

## 境界

- 報告のみ。修正・実装・Issue 化は別依頼。
- 複数台帳の既知タスク消化は `backlog-sweep`、CI 失敗は `gh-fix-ci`（CI Auditor は速度・不安定さの計測のみ）。
- `improve` 等の汎用監査と異なり、Vox 6 プロンプトの選択に限る。単体トラック依頼は束ねず、該当スキルを直接使う。
