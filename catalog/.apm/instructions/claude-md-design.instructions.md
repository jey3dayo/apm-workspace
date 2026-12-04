---
description: Keep the global collaboration guide generic and maintainable
applyTo: "**/catalog/.apm/instructions/*.instructions.md"
---

# Global Guide Design Principles

全リポジトリへ常時ロードされる `catalog/.apm/instructions/ai-collaboration.instructions.md`（配布先: `~/.claude/rules/ai-collaboration.md`、Codex / Cursor / Antigravity の `AGENTS.md`）を汎用的かつ軽量に保つための設計原則。各 repo 固有の `AGENTS.md` / `CLAUDE.md` には適用しない。

## 責務の分離

- 共通ガイド: 全プロジェクト共通の姿勢・安全境界・選択規則・発火トリガー・正本ポインタのみ
- スキル: ツールや機能固有の詳細手順・コマンド一覧・変動しやすい対応表
- 各 repo の AGENTS.md / steering: プロジェクト固有の規約

## 置かないもの

- スキルが正本を持つ詳細手順・コマンド一覧・変動しやすい一覧（スキル数・モデル ID 等）
- 特定プロジェクトや特定ツール内部の実装詳細（ただし「どのツールを選ぶか」の優先規則は常時ロードに置いてよい）

## 維持するもの

- 各 repo 固有ルールの置き場案内、安全・停止境界、検証・事実確認の基本姿勢、言語・コミュニケーションの基本設定、正本スキルへの転記禁止の但し書き
