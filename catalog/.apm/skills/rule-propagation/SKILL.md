---
name: rule-propagation
description: >-
  共有ルール（運用ルール、境界、手順）が変わったとき、そのルールが効いている全サーフェスへ
  伝播させて整合を取る手順。「ルールを変えたので全部に反映して」「文書の整合を取って」
  「古いルールが残っていないか全部見て」のような依頼で使う。対象は apm-workspace の
  スキル群、Muse ローカルのスキル・コネクタ・メモリ、Google Drive の ai-memory
  （howto / sources / profile）、Grok Bot 側の案内で、正本の置き場と更新経路は
  サーフェスごとに違う。学びを規範へ落とす intake が入口側で、本スキルは
  決まった規範を配る伝播側。
---

# Rule Propagation

決まった規範変更を、効いている全サーフェスへ正本ごとの正しい経路で届ける手順と台帳（不整合判定はその場で行う）。

## 進め方

1. 変更を 1 文で固定する（旧ルール → 新ルール。曖昧なら確認）。
2. 下の台帳を起点に各正本を全文検索し、実物で古い記述の有無を判定する（ローカル写しで代用しない。「変更不要」も結果として記録）。
3. 更新直前に最新を取り直す（PR マージ状態・リモート最新・Drive 更新時刻 — マージ済み PR ブランチへの追加 push 防止）。
4. サーフェスごとの更新経路で反映する（他者担当領域は直接触らず依頼・note で回す）。
5. 変更済み・変更不要・他者待ち残件を分けて報告し、経緯を Drive `sources/` に記録する。

## サーフェス台帳

- **apm スキル・共有指針**（正本 `apm-workspace` `catalog/**`）: ブランチ → `apm-deploy-verify`（変更スキル名指定）→ PR（`full-stop`）。マージは人間指示時のみ。相互参照も検索し、マージ後の `native:sync` を残件明記。
- Muse ローカル（正本 Muse VM の custom-skills / custom-connectors / メモリ）: 直接編集。コネクタ doc に古い実測記述（「未実行」「当時の上限」等）が残りやすい。
- Drive `ai-memory/howto`（Google Drive 対象ファイル）: 置換更新し「更新」行に日付・変更を残す。ルール行のみ対象（他担当の実務記述は原則非変更、担当跨ぎのルール行更新は note で周知）。
- Drive `ai-memory/sources`（Google Drive `sources/`）: `muse-YYYY-MM-DD-<主題>.md` の新規追加のみ（既存原文は書き換えない）。
- Drive `ai-memory/profile.md`: 直接触らず Steward へ note 連絡（担当は Grok Bot Trend Scout）。
- Grok Bot 側の案内・記憶（box 上各 bot）: `inbox/steward` へ `type: note` で周知（外向き操作は Grok Bot チャットでの本人 OK 前提）。
- 人間の手元（Mac チェックアウト・アプリ設定）: `native:sync` や pull 等、具体的な残件として人間に渡す（やったことにしない）。

## 主題ごとの効き先

- T3 運用: apm `t3-stack` / `orchestrator-worker`、Muse T3 コネクタ doc・委譲スキル、Drive howto `t3-mcp-connect.md` / `t3-mcp-for-bots.md` / `t3-runtime-modes.md`（2026-11-17 整合済み）。

## やらないこと

写しだけ直して正本放置 / 他者担当文書の無断編集 / 秘密値の記載（置き場所まで）/ 依頼外のルール変更混入（気づいた不整合は報告に分ける）。
