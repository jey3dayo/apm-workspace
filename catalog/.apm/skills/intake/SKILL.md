---
name: intake
description: >-
  失敗、ユーザー訂正、反復した回避策、文書/実装の不一致を根拠つきで owner 1つの
  恒久規範へ反映する（振り返り、drop box、`/retro` 取り込み）。対象は catalog 契約、共通規範、
  他 repo で見つけた APM 問題。広い弱点診断は `/retro`。
---

# Intake

既定は `保留`。根拠と owner が揃った学びだけ、次回の振る舞いを変える正本1箇所へ適用する。

## 経路を先に決める

以下の `catalog/`・`docs/`・`tmp/`・`scripts/`・`done.txt` は authoring checkout（`~/src/github.com/jey3dayo/apm-workspace`）配下。

- local（owner が許可範囲内）: §1 → §2 → §2b → §3 → §4（§2a スキップ）。適用と検証で完了
- 報告（owner が許可範囲外）: §1 → §2 → §5 で checkout の `tmp/intake/` へ配置。配置パス（fallback 時は絶対パスと依頼文）の報告で完了（`applied` ではない）
- 受け入れ（報告受領側）: `tmp/intake/`（ユーザー指定パス含む）を 1 ファイルずつ §2 → §2a（観測検証＋台帳採点）→ §2b → §3 → §4 → §5 片付け

checkout で引数なし起動かつ drop box に未処理があるときは受け入れ経路を既定にする（旧 `tmp/learning-intake/` の残骸は先に `tmp/intake/` へ移動）。owner（正本）と報告先（宛先）は別物であり、明示許可された cross-repo 変更は local 経路。

## 1. 学びを取り出す

入力: (a) `/retro` の改善候補 または (b) セッション失敗・ユーザー訂正（実発言）・2 回以上出た回避策・文書と実装の食い違い・効いた点。

- 根拠は解釈でなく実物引用（エラー文・発言・コマンド出力）。スキル不具合の主張前に現物で契約確認する
- 取り出し前に `docs/learning-ledger.md` を採点（受け入れ時は §2a）: `効いた` / `対応済み` / `採点対象外` 以外の行で信号が確認できたものを `効いた` / `一部` / `効かなかった` / `未検証` で採点し根拠を同行へ書く。退役した owner の行は判定根拠に記した後継の観測条件で採点する。`効かなかった` は撤去か lint 等への作り直し案を §2 以降へ通し完了後 `対応済み` へ更新（台帳に書けない経路は採点結果を報告へ載せる）

完了条件: 採点可能行に判定と根拠が付き、各項目に入力元と引用根拠が付いている。

## 2. owner を 1 つ名指しする

1項目1 owner（二重管理禁止）。機械検出できる違反は規約文より lint / hook / CI を優先する。`/retro` でも `CODING_STANDARDS.md` は作らず、以下へ割り当てる。

- repo固有で機械検出できる違反 → repo の lint / lefthook / CI（本スキルは許可範囲内のみ `todo.txt`/issue 起票、範囲外は下段の報告経路）。適用: `orchestrator-worker`
- catalog skill の契約破れ・摩擦・食い違い → `catalog/.apm/skills/<name>/`。適用: `apm-usage` → `apm-deploy-verify`
- 全 repo 共通の規範・禁止事項・判断基準 → `catalog/.apm/instructions/ai-collaboration.instructions.md`。適用: `apm-usage`
- 許可範囲外の owner → APM 側 owner 候補 + drop box（`tmp/intake/`）。適用: 本スキル §5
- repo固有の規約・構成 → repo の `AGENTS.md` / `CLAUDE.md`。適用: `docs-review`
- repo固有のレビュー判断規約 → repo の `.claude/review-guidelines.md`。適用: 本スキル §4
- コード・スクリプト不具合 → repo の `todo.txt`（なければ issue）へ起票。適用: `orchestrator-worker`

lint/CI と不具合行は許可範囲内のみ（範囲外は報告経路）。環境固有の一回限りのユーザー訂正はネイティブ memory へ（本スキル対象外）。owner 不明・根拠不足は `保留`（不足明記）。local 経路で `保留` にした APM 候補は §5 書式（`status: 未処理`・`不足:`）で `tmp/intake/` へ退避する。

## 2a. 受け入れ経路の観測検証

報告は確定事実でなく「送信側の観測報告」とし、観測・因果推定・推奨を分ける（主体断定も自分で観測するまで仮説）。セッションログ集計は [references/session-log.md](references/session-log.md)。完了条件: 報告採用部分と独立確認事実を区別している。

## 2b. 適用前の 4 点確認（local / 受け入れ共通）

採否を左右する主張だけを使用中 version の一次情報と既存規約へ照合（確認不能前提は `保留`）。まず「これが消えても次のエージェントが同じ失敗や大きな再調査をしないか？」を問い、不要なら不採用（完了実績・労力・diff 量を採用理由にしない）。通過項目のみ次を確認:

1. 観測から恒常的契約が本当に導けるか（1 回の状態から一般化していないか）
2. 適用範囲（path・root・version・条件・集計の誤り）
3. 反例（誤りを招くケース）
4. 既存記述との重複（統合方法は §3）

## 3. 提案してから書く

- `applied` 候補 0 件なら表を作らず `保留` と不足を報告して終了（owner 非編集、§2 退避と受け入れ §5 片付けは実行）
- 候補ありはユーザーへ 3 列表（`学び` / `owner` / `次回の振る舞い`）を提示（対象学びと owner 適用が明示選択済みなら再確認せず §4 へ）。根拠・確認方法は手元で埋め求められたときだけ表示。保留・不採用は表外に 1 行ずつ理由を添える
- 「次回の振る舞い」は次回どう動くかで書く（書けなければ `保留`）。既存記述へ統合・置換・補強し別箇所並立禁止

## 4. 適用して検証する

選ばれた行だけを owner の文体・粒度へ反映する。

- catalog skill / 共通ガイドの編集・配布判定は `apm-usage`、検証は `apm-deploy-verify`
- `applied` 行は `docs/learning-ledger.md` に 1 行ずつ追記（日付・学び・owner・確認方法・判定 `未計測`）。checkout 書き込み不可時は追記行を報告へ載せる

完了条件: `applied`（変更・検証・台帳追記）と `保留`（不足）を両方報告し、末尾に次行動（`/atomic-commit`、保留再開条件、`doctor` 滞留確認）を 1〜2 行添える。

## 5. 報告ファイル書式

- ファイル名: `<YYYYMMDD-HHMM>-<slug>.md`
- 必須: 日付、送信元 repo、§1 入力元と根拠実物、適用範囲、§2 owner 候補、`status`（行頭から `status: 未処理` または `status: 保留` のみ。装飾・追記禁止、理由は `不足:`。`status: 保留` 行なしは未処理扱い）。セッション挙動報告はセッション ID（`<id>.jsonl` の `<id>`）添付
- 受け入れ後片付け（`status: 保留` 遷移は受け入れ側のみ）: `applied` → 台帳追記確認後に削除 / 不採用 → 削除し判断を `done.txt` 記録 / `保留` → `status: 保留` へ書き換え＋`不足:` 追記して残す
- 書き込み拒否（sandbox 等）時: 自 repo の `tmp/intake/` に置き「checkout のセッションで intake を使い `<絶対パス>` を取り込んで」と返す（checkout 外から渡された報告は開始時に `tmp/intake/` へ移動して処理）
