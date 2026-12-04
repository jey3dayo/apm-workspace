# Skill Overlaps

役割の近いスキルの使い分けと検証中の競合スキル一覧。配置レーンは [`skill-inventory.md`](skill-inventory.md)、採用・撤去判断は [`package-decisions.md`](package-decisions.md) を参照。

## デザイン / UI・UX / 監査系

経緯: [デザイン / UI・UX / レビュー系スキルの棲み分け](package-decisions-skill-reorganization.md#デザイン--uiux--レビュー系スキルの棲み分け2026-07-16)。

| 役割                                               | スキル                                                                                                                                                            |
| -------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0→1 デザイン選定（スタイル・色・フォント）         | `ui-ux-pro-max`（本体のみ）                                                                                                                                       |
| AI っぽい UI の改善・再設計                        | `unslop-ui`（heydamir/unslop）                                                                                                                                    |
| アクセシビリティ修正                               | `fixing-accessibility`（ibelick）                                                                                                                                 |
| UI ポリッシュ・モーション設計/レビュー/監査/性能   | `emil-design-eng` / `apple-design` / `review-animations` / `improve-animations` / `find-animation-opportunities` / `animation-performance`（emilkowalski/skills） |
| 最悪データでの UI ストレス検証                     | `break-ui`（emilkowalski/skills）                                                                                                                                 |
| モーション実装スニペット                           | `transitions-dev`                                                                                                                                                 |
| UI・フォーム・a11y・デザインシステム準拠レーン選択 | `review-board`（optional、自作。lane 1 がデザインシステム準拠）                                                                                                   |
| デザインドキュメント                               | `design-md-workflow`（catalog 自作）                                                                                                                              |
| コードベース監査→計画（汎用・非実装）              | `improve`（shadcn）                                                                                                                                               |
| React 診断                                         | `react-doctor`（millionco）                                                                                                                                       |
| React hook 選択・Effect 要否・React 19 非同期 hook | `react-hooks-refactoring`（catalog 自作。性能規則は `react-best-practices`）                                                                                      |

## コードレビュー・仕上げ / 日本語推敲

- **コードレビュー・仕上げ**: diff 仕上げ → `polish` / コメント要不要 → `no-comments`（pstack）/ 影響範囲実証 → `blast-radius`（pstack）/ 反復・合議レビュー → `sol-loop` / `council`（heavy 変更）/ コード品質全般 → `/code-review`・`thermo-nuclear-code-quality-review` / 人間 TUI レビュー → `tuicr`
- **日本語推敲**（実行順正本は [`ai-collaboration.instructions.md`](../catalog/.apm/instructions/ai-collaboration.instructions.md)「コミュニケーション原則」、経緯: [2026-11-06 `yomiyasu` 集約](package-decisions-distribution-and-maintenance.md#2026-11-06-日本語の推敲を-yomiyasu-に寄せた)）: `explain-before-shorten`（口頭構成・短縮）/ `natural-japanese`（構成・冗長さ）/ `japanese-tech-writing`（技術文書段落・論証）/ `yomiyasu`（最終仕上げ）

## 検証中の競合スキル

期限・完了条件は `todo.txt`、結論は [`package-decisions.md`](package-decisions.md) に記録して確定後に表から外す。明示起動（`/skill`）中心のため発火 0 は撤去理由にしない（自動選択は `skillOverrides` と `disable-model-invocation` で制御）。

| 組み合わせ     | スキル                                                | 重なる依頼       | 現状                                                                            | 撤去基準                                   |
| -------------- | ----------------------------------------------------- | ---------------- | ------------------------------------------------------------------------------- | ------------------------------------------ |
| コードレビュー | `thermo-nuclear-code-quality-review` / `/code-review` | 「レビューして」 | 自動起動なし。正確性バグと構造・保守性監査で軸が異なる（2026-10-08 共存様子見） | 指摘が `/code-review` と重なりすぎたら撤去 |
