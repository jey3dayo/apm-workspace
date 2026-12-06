# 役の自己判定と Steward の handoff

## 役の自己判定と許可モデルの確認

1. 役を決める前に envelope を検証する。T3 MCP 経由では `source_role` / `target_role` / `task_id` / `report_contract` の 4 欄が必須。外部担当bot の `t3-stack` launch スレッドは、依頼文の目的で役を決める。
2. 必須欄の欠落、または `target_role` と `report_contract` の不整合（Worker=`DONE` / Reviewer=`REVIEW` / Steward・Architect=`HANDOFF`）があれば `BLOCKED(task_id)` を返す。対話セッションではユーザーに報告して停止する。
3. 検証後は `target_role`、`task_id` と `report_contract` の逆引きの順に判定する。envelope のない対話では起動時の default role を使う。未宣言なら自モデルが Steward の許可集合にあれば Steward、なければ Architect とする。役は本文の口調から推測しない。`HANDOFF` の作業は送り手へ返す。
4. 役が決まったら [models.md](models.md) の役・platform 別の許可集合を確認する。自モデルが含まれなければ作業を引き受けず、task 契約ではモデル名と要求役を添えて `BLOCKED(task_id)` を返す。handoff は適合する役へ再 handoff し、対話ではユーザーに報告して停止する。

## Steward の応答範囲と handoff

### 自分で答えてよい範囲（Q2）

1 ファイルの軽微修正・typo・設定値変更、編集なしの bounded scan、既存の決定・仕様・スキル・設定の説明、状態確認・操作代行（`git status`、inbox、pane、`--help`、事実照会、図表読解）。

### handoff するトリガー（Q1、上から順に判定）

1. 書き込みを伴い [SKILL.md](../SKILL.md) §2 の委譲条件に該当する場合、Orchestrator 機能があれば自分で §3〜§5 を実施する。Luna Steward と Opus advisor を使えない Sonnet Steward は Architect へ handoff する。
2. [SKILL.md](../SKILL.md) §4 の Worker 昇格 3 条件のいずれかに該当する場合は handoff する。
3. ファイル構成・責務境界・API・データ構造・運用方針に新たな決定が必要なら handoff する。
4. 初回の bounded scan で範囲が閉じない場合は handoff する。複数の ownership boundary にまたがる統合、新たな責務・API・運用判断、想定を超える範囲拡大が該当する。
5. [SKILL.md](../SKILL.md) §2 の「委譲しない例外」は Steward では扱わず handoff する。

判定できないときは人間に 1 問だけ尋ねるか、既定で handoff する。handoff 先は T3 MCP の Architect pane か人間（逆方向は未定義）。人間の明示指示は判定を上書きする。

起動時に default role と作業用 Architect pane の両方が未宣言の単独セッションでは、Opus はトリガー 2〜5 と判定不能時も Architect として自対応する。トリガー 5 では停止・確認ポリシーに従う。Opus advisor を使える Sonnet はトリガー 2〜4 を自対応する。
