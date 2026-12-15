---
name: memory-audit
description: >-
  Claude Code only, user-invoked (`/memory-audit`). Review `MEMORY.md` and auto-memory for stale claims,
  organization issues, or broken indexes and links（「メモリの棚卸し・見直し」「現状との食い違い」）.
disable-model-invocation: true
---

# Memory Audit

メモリは観測時点の記録。主張を一次情報で確かめ、残す・直す・消すを決める。

## 手順

1. `"${CLAUDE_SKILL_DIR}/scripts/lint-memory.sh" <memory-dir>` を実行（`memory-dir` は Memory 節の絶対パス。repo にスクリプトがなければ絶対パスで呼ぶ）。検査は読み取り専用。exit 2 は引数不備。exit 1 の指摘（frontmatter・索引の参照切れや登録漏れ）を直し、exit 0 を確認する。未作成メモリへの `[[link]]` は執筆候補なので `note:` のみ。
2. 古い日付・コード/設定から一次情報を照合する。repo docs / skill / `AGENTS.md` が正本なら `pointer` 化か削除（repo から読めない理由・経緯・運用の癖は残す）。コード・設定・issue / PR は `gh issue view` / `git log -S` 等で確認し、確認不能なら日付付き「未検証」。各項目に `keep` / `rewrite` / `delete` / `pointer` と根拠（file:line・コマンド・issue 番号）を付ける。
3. 時系列記録は現状を先頭に圧縮し例外・反例を残す。全称主張は全称根拠で支え、根拠未確認なら「未検証（日付）」。
4. `MEMORY.md` を description と一致する 1 行で索引化し、lint を再実行して exit 0 を確認する。
5. 削除・書直し・残置を根拠と対で報告し、未検証一覧を添える。

## 境界

新規メモリ作成前に既存項目への追記で足りるか確認する。未作成メモリへのリンクは作成するか削除するか決める。同時編集に備え、ディスク上の差分は意図的なものとして編集前に読む。
