---
description: Keep the global collaboration guide generic and maintainable
applyTo: "**/catalog/.apm/instructions/*.instructions.md"
---

# Global Guide Design Principles

全 repo で常時読む `ai-collaboration.instructions.md` の編集に適用。配布先は apm-workspace の `docs/native-distribution.md`「native と手動の境界」を参照。

- 共通ガイドに残す: 姿勢、安全・停止、言語・コミュニケーション、ツール選択順位、スキル発火条件と正本参照、repo 固有ルールの置き場、「正本スキル」を転記しない注意。
- ツール固有の実装・手順、コマンド一覧、変動情報（スキル数・モデル ID 等）は各スキルへ置き、共通ガイドに写さない。
- repo 固有の規約・実装詳細は各 repo の `AGENTS.md` / `CLAUDE.md` / steering に置く（本指針の対象外）。
