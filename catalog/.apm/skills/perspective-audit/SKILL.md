---
name: perspective-audit
description: "User-invoked only (`/perspective-audit`). Audit a plan, prompt, checklist, or design for missing viewpoints: what it covers, what it never looks at (attacker, failure modes, cost, operations, user value, time), and the concrete probes that would expose each gap.（「観点の抜け」「見てない軸」）"
disable-model-invocation: true
---

# Perspective Audit

Audit what a plan, prompt, checklist, or design does NOT look at. Read-only: report gaps, never change the target; fixes are requested separately.

## Input

The target text: a prompt, a plan, a checklist, a spec, a PR description. If it is a list of goals or rules, treat each item as a claim about what matters.

## Axis table

The first table is the axes the p-stack (poteto's ambitious prompt set) already holds. A missing axis is a finding, not a style note.

| 軸     | 抑えられているとは                               |
| ------ | ------------------------------------------------ |
| 速度   | 速さの目標と計測方法がある                       |
| 削減   | 消す対象と、消しても壊れない根拠がある           |
| テスト | バグが再発しない仕組み（property test 等）がある |
| 正確性 | 暗黙の不変条件が明文化され、反例を探す手順がある |

| 抜けやすい軸     | 見つける問い                                                     |
| ---------------- | ---------------------------------------------------------------- |
| 攻撃者           | 悪意のある入力・利用を想定しているか                             |
| 壊れ方           | 正しく動く場合だけでなく、壊れたとき何が起きるか。正確性とは別軸 |
| コスト           | 100倍速く、ではなく100倍安くできるか                             |
| 運用／観測可能性 | 壊れたとき1分で診断できるか。ログ・メトリクス・アラートはあるか  |
| 使う人／機能価値 | 使われていない機能を半分消せるか。誰の何が良くなるのか           |
| 時間             | 2年後、ユーザー10倍で何が壊れるか                                |

## Output

1. カバレッジ表：軸 × 抑えている／抜けている＋根拠（対象テキストの引用）
2. 抜けの指摘：深刻度順。各指摘に「それを暴く具体的な問い」を1つ付ける
3. 対象がそもそもカバーする気のない軸は「対象外」と明記し、指摘にしない

## 境界

- text-ablation-audit との住み分け：あちらはエージェント向け文書の棚卸し、指示の機械化、分類ごとのルールに沿った削除。こちらは観点の抜け
- ci-audit との住み分け：あちらは CI の横断監査、こちらは考え方・計画の監査
- 修正はしない。指摘だけ出す
