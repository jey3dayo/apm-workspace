# Package Decisions

採用・撤去・見送りにした APM パッケージの意思決定ログです。「なぜ入れたか / なぜ消したか / 再検討するなら何を見るか」を残します。

新しく追記するときは 1 決定につき 1 節とし、見出しに日付・対象・判断の順で書きます。判断が変わったら、元の節の末尾に後続の決定へのリンクを置きます。既存の見出しとアンカーは維持します。節は時系列順とは限りません。

各記録は書いた時点の記述のまま残します。2026-11-10 の切り替えまで authoring checkout は `~/.apm` でした（現在は `~/src/github.com/jey3dayo/apm-workspace` です）。記録の中の `~/.apm` は当時の checkout を指し、`mise run deploy` などの手順は切り替え前の rollout です。切り替え後の rollout は [`native-distribution.md`](native-distribution.md) の手順 B に従います。

## Decision records

決定を記録するときは、内容に合うファイルに節を追加してください。

- [Packages and MCP](package-decisions-packages-and-mcp.md)。パッケージや MCP の採否、運用上の判断を記録します。[agmsg の回避策](package-decisions-packages-and-mcp.md#agmsg-fujibeeagmsg-の-worktree-path-の癖)に続く[依存の撤去](package-decisions-distribution-and-maintenance.md#2026-11-12-agmsg-を-v151-に戻した)は配布の記録にあります。
- [Skill reorganization](package-decisions-skill-reorganization.md)。スキルの統合や役割の見直しを記録します。[レビュー系の整理](package-decisions-skill-reorganization.md#review-系スキルの整理2026-08-14)が一例です。
- [Distribution and maintenance](package-decisions-distribution-and-maintenance.md)。配布範囲や更新手順の変更を記録します。レビュー系の整理後に [`review-board` を global 配布から外した判断](package-decisions-distribution-and-maintenance.md#review-board-を-optional-skills-へ移動2026-09-16)もここにあります。
