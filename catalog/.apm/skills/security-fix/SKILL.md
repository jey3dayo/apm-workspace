---
name: security-fix
description: >-
  Triage, fix and verify security findings raised by scanners or code review: classify
  validity and severity, fix by category (authentication/authorization, injection, SSRF,
  secret leakage, dependencies), and gate secrets-related changes on cross-review. Secret
  values themselves go to 1password / dotenvx. Use when asked to fix, triage or verify
  security findings.
---

# Security Fix

診断ツール・レビューのセキュリティ指摘を「仕分け → 修正 → 検証 → ゲート」で進める。修正依頼時は確認待ちせず進め、停止条件該当時のみ止まる。秘密値自体（検索・作成・更新・ローテーション）は `1password` / `dotenvx` の管轄で、本手順はコード・設定修正に限る。

## 1. 仕分け

診断出力は検証前仮説とし、1 件ずつ真偽（確定 / 誤検知〔根拠記載〕/ 要確認〔確認手段記載〕）・深刻度（ツール重大度を鵜呑みにせず悪用前提・CIA 影響・到達性で決定）・重複統合を行う。仕分け表列: 指摘 / 真偽 / 深刻度 / 根拠 / 対応方針。

## 2. 修正

根本原因を最小差分で直し、同原因箇所を横展開して同時修正する（症状隠し・検出回避のみは不可）。

| 観点       | 確認・修正の要点                                                                                      |
| ---------- | ----------------------------------------------------------------------------------------------------- |
| 認証・認可 | サーバ側で毎回リソース所有・権限を検査し、クライアント値を信用しない                                  |
| 注入       | SQL / コマンド / テンプレート / パス / ヘッダへの入力連結を廃しパラメータ化・許可リスト・エスケープ化 |
| SSRF       | サーバ取得 URL を許可リスト制限し、内部アドレス・メタデータ・リダイレクト先も検査                     |
| 秘密漏出   | ログ・エラー・レスポンス・クライアント成果物・VCS へ出さない（漏出済みは失効が先）                    |
| 依存関係   | 影響版・修正版を一次情報で確認し最小更新。到達不能な脆弱性は理由を残して判断                          |

## 3. 検証・ゲート・停止条件

- 検証: 修正前再現 → 修正後非再現を確認し、回帰テスト・full gate（`orchestrator-worker` の検証粒度準拠）・診断ツール再実行で指摘解消と新規指摘 0 を確認する
- ゲート: 秘密情報関連変更は `cross-review`「秘密情報に関わる変更」に従い実 Opus + 実 Codex 両方で blocking 0 までマージ・公開禁止（認可モデル・外部境界で迷う場合も使用）。未修正脆弱性の詳細は公開 repo の issue / PR へ書かず本人へ直接渡す
- 停止条件（共通ガイドに加え）: (1) 本番環境・データ接触 (2) 実資格情報が必要、または漏出済み秘密の失効・ローテーション要（実行は本人、`1password` / `dotenvx` 準拠で値露出禁止） (3) 認可モデル変更・破壊的修正・機能削除等の仕様判断
