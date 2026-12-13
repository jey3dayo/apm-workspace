---
description: Keep the global collaboration guide generic and maintainable
applyTo: "**/catalog/.apm/instructions/*.instructions.md"
---

# Global Guide Design Principles

全 repo で常時読む `ai-collaboration.instructions.md` の編集に適用。配布先は apm-workspace の `docs/native-distribution.md`「native と手動の境界」を参照。

- 共通ガイドには姿勢、安全・停止条件、言語・コミュニケーション、ツール選択順位、スキルの発火条件と正本参照、repo 固有ルールの置き場を残す。「正本スキル」の転記禁止の注意書きも残す。
- ツール固有の実装・手順、コマンド一覧、スキル数・モデル ID などの変動情報はスキルに置き、共通ガイドへ写さない。
- repo 固有の規約・実装詳細は各 repo の `AGENTS.md` / `CLAUDE.md` / steering に置き、本指針を適用しない。
