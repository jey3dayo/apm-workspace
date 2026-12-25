# Skill Overlaps

役割の近いスキルの使い分けと検証中の競合スキル一覧。配置レーンは [`skill-inventory.md`](skill-inventory.md)、採用・撤去判断は [`package-decisions.md`](package-decisions.md) を参照。

## デザイン / UI・UX / 監査系

経緯: [デザイン / UI・UX / レビュー系スキルの棲み分け](package-decisions-skill-reorganization.md#デザイン--uiux--レビュー系スキルの棲み分け2026-07-16)。表の内容は後続の [2026-10-31 の間引き](package-decisions-distribution-and-maintenance.md#2026-10-31-重なっているスキルを間引いた)・[2026-11-10 の重複スキル除外](package-decisions-distribution-and-maintenance.md#2026-11-10-ibelickui-skills-の重複スキルを外した)と、[`package-decisions-skill-reorganization.md`](package-decisions-skill-reorganization.md) の「`docs-manager` 降格・`terminal-browser` / `drawio` 撤去・`cccc` 復元（2026-12-04）」で更新済み。

| 役割                                               | スキル                                                                                                                     |
| -------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| 0→1 デザイン選定（スタイル・色・フォント）         | `ui-ux-pro-max`（プロジェクト単位で導入）                                                                                  |
| AI っぽい UI の改善・再設計                        | `unslop-ui`（`refactoring` で必要なときに改善候補を探す）                                                                  |
| アクセシビリティ修正                               | `fixing-accessibility`（プロジェクト単位で導入）                                                                           |
| UI ポリッシュ・モーション設計/レビュー/監査/性能   | `emil-design-eng` / `improve-animations` / `find-animation-opportunities` / `animation-performance`（emilkowalski/skills） |
| Apple 向け UI 設計                                 | `apple-design`（プロジェクト単位で導入）                                                                                   |
| 最悪データでの UI ストレス検証                     | `break-ui`（emilkowalski/skills）                                                                                          |
| モーション実装スニペット                           | `transitions-dev`                                                                                                          |
| UI・フォーム・a11y・デザインシステム準拠レーン選択 | `review-board`（optional、自作。lane 1 がデザインシステム準拠）                                                            |
| デザインドキュメント                               | `design-md-workflow`（catalog 自作）                                                                                       |
| コードベース監査→計画（汎用・非実装）              | `improve`（shadcn）                                                                                                        |
| React 診断                                         | `react-doctor`（millionco）                                                                                                |
| React hook 選択・Effect 要否・React 19 非同期 hook | `react-hooks-refactoring`（catalog 自作。性能規則は `react-best-practices`）                                               |

## 設計案の比較と可視化

- 前例のない設計案を試作して比較する場合は `principle-exhaust-the-design-space` を使う。
- 要件を質問で掘り下げる `grilling` と構成図を描く `archify` は[プロジェクト単位で導入する](package-decisions-distribution-and-maintenance.md#2026-12-19-試作の方針とプロジェクト単位で導入するスキル)。

## コードレビュー・仕上げ / 日本語推敲

- **コードレビュー・仕上げ**: diff 仕上げ → `polish` / コメント要不要 → `no-comments`（pstack）/ 影響範囲実証 → `blast-radius`（pstack）/ 反復・合議レビュー → `sol-loop` / `council`（heavy 変更）/ コード品質全般 → `/code-review` / 人間 TUI レビュー → `tuicr`
- **独立レビュー**: 変更に不確実な点がある、明示依頼がある、または他のスキルが要求する場合 → [`cross-review`](../catalog/.apm/skills/cross-review/SKILL.md)（同じ差分を Opus と Codex が独立にレビュー）
- **コードの診断・分割・共通化**: 関数の複雑度を測る → [`cccc`](../catalog/.apm/skills/cccc/SKILL.md) / TS/JS の重複を検出して共通化候補を絞る → [`similarity`](../catalog/.apm/skills/similarity/SKILL.md) / 診断結果をもとに TS/JS・React で分割・共通化を実装する → [`refactoring`](../catalog/.apm/skills/refactoring/SKILL.md)
- **日本語推敲**（実行順正本は [`ai-collaboration.instructions.md`](../catalog/.apm/instructions/ai-collaboration.instructions.md)「コミュニケーション原則」、経緯: [2026-11-06 `yomiyasu` 集約](package-decisions-distribution-and-maintenance.md#2026-11-06-日本語の推敲を-yomiyasu-に寄せた)）: `explain-before-shorten`（口頭構成・短縮）/ `japanese-tech-writing`（技術文書の段落・論証、プロジェクト単位で導入）/ `yomiyasu`（最終仕上げ）

- **版上げ**: ランタイム・ツールの更新と実効版確認 → [`version-bump-ops`](../catalog/.apm/skills/version-bump-ops/SKILL.md) / mise の設定・公開後の待機条件 → `mise` / APM 依存の固定・配布 → `apm-usage` / モデルの採用版選定 → `model-version-ops`

## 検証中の競合スキル

現在検証中の競合スキルはありません（期限・完了条件は `todo.txt`、結論は [`package-decisions.md`](package-decisions.md) に記録。明示起動中心のため発火 0 のみは撤去理由にしない）。
