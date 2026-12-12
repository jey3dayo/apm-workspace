---
name: memory-audit
description: >-
  User-invoked only (`/memory-audit`). Review `MEMORY.md` and auto-memory notes for stale
  claims, organization issues, or broken indexes/links（「メモリの棚卸し・見直し」
  「現状との食い違い」）.
disable-model-invocation: true
---

# Memory Audit

メモリは観測時点の記録であり現状ではない。棚卸しは各主張が今も真か一次情報で確かめて残す・直す・消すを決める作業。

## 手順

1. lint 実行: `"${CLAUDE_SKILL_DIR}/scripts/lint-memory.sh" <memory-dir>`（作業中 repo には無いため絶対パスで呼ぶ。`memory-dir` はシステムプロンプト Memory 節の絶対パス）。構造指摘（frontmatter・索引）を exit 0 まで直す。未作成メモリへの `[[link]]` は `note:` 表示で非エラー（手順 2 で書くかリンク削除かを決める）
2. 一次情報照合（古い日付・コード/設定挙動の主張から優先）:
   - repo の docs / skill / `AGENTS.md` に記録済みなら指し先だけにするか削除（残すのは repo から読めない理由・経緯・運用の癖）
   - コード・設定・issue / PR の状態は `gh issue view` / `git log -S` 等で現物確認
   - 確認不能な主張は日付付き「未検証」で残す
   - 完了条件: 全メモリに `keep` / `rewrite` / `delete` / `pointer` と一次情報根拠（file:line・コマンド・issue 番号）が対応
3. 書直し: 時系列追記は現状を先頭に圧縮し、例外・反例を落とさない（全称主張には全称根拠が要る）。一次情報に対応しない主張は「未検証（日付）」と書く
4. `MEMORY.md` 更新: 1 メモリ 1 行で description と一致させ、lint 再実行で exit 0 確認
5. 報告: 削除・書直し・残置を根拠と対で示し、未検証一覧を添える

境界: 新規作成前に既存メモリの追記・更新で済むか確認する。他セッションが同時編集し得るためディスク上の変更は意図的とみなし読み直してから触る。
