# Skill Overlaps

役割の近いスキルの使い分けと、検証中の競合スキルをまとめています。配置レーンは [`skill-inventory.md`](skill-inventory.md)、採用・撤去の判断は [`package-decisions.md`](package-decisions.md) を参照してください。

## デザイン / UI・UX / 監査系の役割マップ

経緯は「[デザイン / UI・UX / レビュー系スキルの棲み分け](package-decisions-skill-reorganization.md#デザイン--uiux--レビュー系スキルの棲み分け2026-07-16)」を参照してください。

| 役割                                                    | スキル                                                                                                                                                            |
| ------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0→1 デザイン選定（スタイル・色・フォント）              | `ui-ux-pro-max`（本体のみ）                                                                                                                                       |
| AI っぽい UI の改善・再設計                             | `unslop-ui`（heydamir/unslop）                                                                                                                                    |
| アクセシビリティ修正                                    | `fixing-accessibility`（ibelick）                                                                                                                                 |
| UI ポリッシュ・モーション設計・レビュー・監査・性能調査 | `emil-design-eng` / `apple-design` / `review-animations` / `improve-animations` / `find-animation-opportunities` / `animation-performance`（emilkowalski/skills） |
| 最悪データによる UI ストレス検証                        | `break-ui`（emilkowalski/skills）                                                                                                                                 |
| モーション実装スニペット                                | `transitions-dev`                                                                                                                                                 |
| UI・フォーム・a11y・デザインシステム準拠のレーン選択    | `review-board`（optional、自作。lane 1 がデザインシステム準拠）                                                                                                   |
| デザインドキュメント                                    | `design-md-workflow`（catalog 自作）                                                                                                                              |
| コードベース監査→計画（汎用、実装しない）               | `improve`（shadcn）                                                                                                                                               |
| React 診断                                              | `react-doctor`（millionco）                                                                                                                                       |
| React hook 選択・Effect 要否・React 19 非同期 hook      | `react-hooks-refactoring`（catalog 自作。性能規則は `react-best-practices`）                                                                                      |

## コードレビュー・仕上げ系の使い分け

UI / モーション系は上表を参照。コード全般のレビュー・仕上げは次のとおり分けます。

- PR 前の diff 仕上げ（コメント圧縮・テストの実装詳細依存除去等） → `polish`
- コメントの要不要確認 → `no-comments`（pstack）
- 出荷前の影響範囲の実証 → `blast-radius`（pstack）
- 反復レビューと合議レビュー → `sol-loop`（通常の反復）/ `council`（heavy な変更の複数プロバイダ合議）
- コード品質全般 → 組み込み `/code-review` / `thermo-nuclear-code-quality-review`
- diff を人間が TUI で見てコメントをやり取りする → `tuicr`

## 日本語執筆・推敲系の使い分け

実行順序の正本は [`ai-collaboration.instructions.md`](../catalog/.apm/instructions/ai-collaboration.instructions.md) の「コミュニケーション原則」にあります（経緯: [2026-11-06 日本語の推敲を `yomiyasu` に寄せた](package-decisions-distribution-and-maintenance.md#2026-11-06-日本語の推敲を-yomiyasu-に寄せた)）。各スキルの役割分担は次のとおりです。

- `explain-before-shorten`: 口頭で伝わる構成にして短く整える
- `natural-japanese`: 構成と冗長さの見直し
- `japanese-tech-writing`: 技術文書の段落構成・論証の厳密さ
- `yomiyasu`: 最終的な表現の仕上げ

## 検証中の競合スキル

同じ依頼で候補が重なる組み合わせです。期限・完了条件は `todo.txt`、結論は [`package-decisions.md`](package-decisions.md) から追記先を選んで記録し、確定後に表から外します。明示起動（`/skill`）中心のため「発火 0」は撤去理由にしません（自動選択は `~/.claude/settings.json` の `skillOverrides` と各 `SKILL.md` の `disable-model-invocation` で制御）。

| 組み合わせ     | スキル                                                         | 重なる依頼       | 現状                                                                                                                                                  | 撤去を判断する基準                             |
| -------------- | -------------------------------------------------------------- | ---------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------- |
| コードレビュー | `thermo-nuclear-code-quality-review` / 組み込み `/code-review` | 「レビューして」 | `thermo-nuclear-code-quality-review` は自動起動しない。`/code-review` は正確性バグ対象、構造・保守性監査とは軸が異なる（2026-10-08 共存で様子見決定） | 指摘が `/code-review` と重なりすぎたら外します |
