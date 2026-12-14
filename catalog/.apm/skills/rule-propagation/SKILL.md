---
name: rule-propagation
description: >-
  決定済み共有ルールを全対象へ反映し、古い記述・不整合を点検する。対象: APM スキル、Muse ローカルの
  スキル・コネクタ・メモリ、Drive の ai-memory、Grok Bot 案内。規範化の判断は `intake`。
---

# Rule Propagation

正本ごとの経路でルールを反映し、対象台帳で不整合も判定する。

## 進め方

1. 変更を「旧 → 新」の一文で固定。曖昧なら確認する。
2. 台帳を起点に各正本を全文検索し、写しで代用せず現物を確認。「変更不要」も記録。
3. 更新直前に PR の merge 状態、最新リモート、Drive 更新時刻を取り直し、merged branch への push を防ぐ。
4. 以下の経路で更新し、他者担当箇所は直接編集せず依頼/note で返す。
5. 変更済み・変更不要・他者待ちを分けて報告し、経緯は Drive `sources/` に残す。

## サーフェス台帳

- **APM スキル・共有指針**（正本: `apm-workspace` `catalog/**`）: branch → `apm-deploy-verify`（対象 skill 名指定）→ PR（`full-stop`）。merge は人間指示時のみ。相互参照も検索し、merge 後の `mise run --skip-tools native:distribute` を残件にする。
- Muse ローカル（Muse VM の custom-skills / custom-connectors / memory が正本）: 直接編集。connector doc の古い実測（「未実行」「当時の上限」等）も確認。
- Drive `ai-memory/howto`: 対象ファイルを置換更新し、日付・変更を「更新」行に記す。ルール行だけを対象にし、他担当の実務記述は原則維持。担当をまたぐルール変更は note で知らせる。
- Drive `ai-memory/sources`: `sources/` に `muse-YYYY-MM-DD-<主題>.md` を新規追加。既存原文は編集しない。
- Drive `ai-memory/profile.md`: 直接編集せず Steward（Grok Bot Trend Scout）へ note。
- Grok Bot の案内・記憶（box 上の各 bot）: `inbox/steward` に `type: note` で伝える。外向き操作は本人が Grok Bot chat で OK した後。
- 人間の手元（Mac checkout / app 設定）: [配布手順](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md)に沿った配布・pull 等を具体的な残件として渡し、実行済みと扱わない。

## 主題ごとの効き先

- T3 運用: APM `t3-stack` / `orchestrator-worker`、Muse T3 connector doc・委譲スキル、Drive howto `t3-mcp-connect.md` / `t3-mcp-for-bots.md` / `t3-runtime-modes.md`（2026-11-17 整合済み）。

## やらないこと

写しだけ直して正本を放置する、他者担当文書を無断編集する、秘密値の記載（置き場所まで）、依頼外ルールを混ぜる（不整合は別途報告）。
