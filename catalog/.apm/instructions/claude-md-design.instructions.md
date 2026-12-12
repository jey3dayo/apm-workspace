---
description: Keep the global collaboration guide generic and maintainable
applyTo: "**/catalog/.apm/instructions/*.instructions.md"
---

# Global Guide Design Principles

全 repo で常時読む `ai-collaboration.instructions.md` の編集に適用する。配布先は apm-workspace の `docs/native-distribution.md`「native と手動の境界」を参照。

- 共通ガイドには共通の姿勢、安全・停止条件、言語・コミュニケーションの基本、ツールの選択順位、スキルの発火条件と正本への参照、repo 固有ルールの置き場を残す。正本スキルへの転記禁止の但し書きも維持する。
- ツール固有の実装・手順、コマンド一覧、スキル数やモデル ID など変動する情報はスキルに置き、共通ガイドに写さない。
- プロジェクト固有の規約や実装詳細は各 repo の `AGENTS.md` / `CLAUDE.md` / steering に置く。これらには本指針を適用しない。
