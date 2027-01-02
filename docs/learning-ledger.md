# Learning Ledger

`intake` で `applied` にした変更に効果があったかどうかを採点する記録表です。memory ではありません。学びそのものは各 owner ファイルにあります。

- 追記: `intake` §4 で `applied` にした項目ごとに 1 行追加し、判定は `未計測` から始めます。
- 採点: 次の `intake` §1（受け入れ時は §2a）で、判定が `効いた`・`対応済み`・`採点対象外` 以外の行のうち確認方法に沿った根拠が確認できたものを、`効いた` / `一部` / `効かなかった` / `未検証` のいずれかで採点します。判定根拠には件数・出力・発言を書きます。
- owner の退役時: 旧 owner と確認方法は履歴として残します。後継で効果を測れる場合は、判定根拠に後継と観測条件を書き、以後はその条件で採点します。測れない場合は判定を `採点対象外` にし、理由と効果が未確認であることを判定根拠に書きます。
- `効かなかった` の対応: その変更を owner から外すか、lint のようなより強い仕組みに作り直す案を `intake` §2 以降に通します。対応が済んだら判定を `対応済み` に書き換え、結果を判定根拠に追記します。作り直した変更は新しい行として追加します。

各列の意味は次のとおりです。

- 日付: `applied` にした日（`YYYY-MM-DD`）
- 学び: 1 行の要約
- owner: 変更したファイル 1 つ
- 確認方法: §3 で決めた「何を見れば変わったと言えるか」
- 判定 / 判定根拠: 採点の状態と根拠（退役時は後継と観測条件、または除外理由）

記録の中の `~/.apm` は、2026-11-10 の切り替えまで authoring checkout だった場所を指します。現在の authoring checkout は `~/src/github.com/jey3dayo/apm-workspace` です。

<!-- prettier-ignore -->
| 日付       | 学び                                                                    | owner                                                              | 確認方法                                                                                                   | 判定   | 判定根拠 |
| ---------- | ----------------------------------------------------------------------- | ------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------- | ------ | -------- |
| 2026-11-06 | CI の `mise run` 例が `install: false` でも全ツールを入れる矛盾を直した | `catalog/.apm/skills/ci-stability-hooks/references/actions-lockfile.md` | 例が `--skip-tools` 経由で、次に actions.lock の CI を作る報告に同じ回避策（`mise exec` への置換）が出ない | 未計測 |          |
| 2026-11-06 | 外した voicevox を指す音声通知ルールを削除した                          | `catalog/AGENTS.md`（退役済み）                                                | `grep -rn 'mcp-simple-voicevox\|音声通知' catalog` が 0 件で、音声通知の未実施を指摘する報告が出ない       | 未計測 | 後継の `catalog/.apm/instructions/ai-collaboration.instructions.md` に音声通知の指示がなく、次の受け入れで通知の未実施を指摘する報告がないか確認する |
| 2026-11-06 | 受入れの提示を「学び・owner・次回の振る舞い」の 3 列にし、根拠と確認方法は求められたときだけ出す | `catalog/.apm/skills/intake/SKILL.md` | 次の受入れで、提示が 3 列の表と y/n だけになり、「情報が多い」の訂正が出ない | 未計測 | |
| 2026-11-06 | 台帳の表を `prettier-ignore` で整形の対象から外し、行を足したときの差分を 1 行にした | `docs/learning-ledger.md` | 次に行を足したとき、差分が追記の 1 行だけになり、`atomic-commit` が行単位で分けられる | 効いた | 2026-11-26 に6行追記した際、追記分の差分は追加行のみで既存行の整形崩れは無かった（同時に行った採点編集の1行置換を除く） |
| 2026-11-06 | セッションログの数え方（`server_tool_use` など）を `references/` に足し、報告にセッション ID を書かせる | `catalog/.apm/skills/intake/SKILL.md` | 次のログ集計で `server_tool_use` の見落とし・`-` 始まりのパス誤読が起きず、報告からセッションを 1 件で特定できる | 一部 | 今回の2報告のIDから同一Codexセッションの分割ログ2本を特定した。Claudeのtool集計は未検証 |
| 2026-11-06 | 反映の報告の末尾に、次にやること（コミット・保留の再開条件・滞留）を添える完了条件を足した | `catalog/.apm/skills/intake/SKILL.md` | 次の受入れの報告の末尾に、次にやることが 1〜2 行ある | 未計測 | |
| 2026-11-06 | `~/.apm` で引数なしに呼ばれ、未処理があるときは受入れ経路を既定にした | `catalog/.apm/skills/intake/SKILL.md` | 引数なしの `/learning-intake` で、経路の確認を挟まず受入れが始まる | 未計測 | |
| 2026-11-06 | `git-branch-cleanup` の worktree 除外条件に、パスを使う生きたプロセス（`lsof +D`）を足した | `catalog/.apm/skills/git-branch-cleanup/SKILL.md` | 次に dev stack が動く worktree を掃除するとき、候補から除外されるか確認を求められ、削除後に tilt などが壊れない | 未計測 | |
| 2026-11-06 | Worker の検証に、実 cwd（`git rev-parse --show-toplevel`）の報告と、主 checkout の前後比較を求めるようにした | `catalog/.apm/skills/orchestrator-worker/SKILL.md` | 次の worktree Worker の報告に cwd 出力が付き、書込み先の取り違えが主 checkout の差分で検出される | 一部 | 2026-11-17 の受入れで、報告 20261112-1235 に Worker の正確な worktree cwd 報告と主 checkout clean の確認、20261112-1652 に cwd 報告と親の前後 status 比較が同梱されていた |
| 2026-11-06 | 検証コマンドは repo の `mise` task と CI 定義から確認して写し、独自フラグは理由を書くようにした | `catalog/.apm/skills/orchestrator-worker/SKILL.md` | 次の Worker の検証コマンドが repo の gate と一致し、独自フラグの失敗が gate との差として報告される | 一部 | 2026-11-17 の受入れで、報告 20261112-1235 に focused な Jest/ESLint の通過と親による test/build の独立実行、20261112-1652 に focused と mise ci の照合が同梱されていた。独自フラグの失敗が gate との差として報告される事例は未観測。2026-11-26 の mutation 展開でも Worker 3件が repo 定義の gate（mise run ci、AGENTS.md の pnpm gate 群）をそのまま実行し結果を報告に含めた |
| 2026-11-06 | `apm-deploy-verify` に、archify の既知の link 警告（アンカー付きと例文中のリンク）を既知として扱う旨を足した | `catalog/.apm/skills/apm-deploy-verify/SKILL.md` | 次の deploy 検証の報告で、archify の警告を「原因未調査」と申し送らず、既知の 1 行で済ませる | 未計測 | |
| 2026-11-06 | `ship` の push 工程に、`push.followTags` で意図しない tag が送られないよう `--dry-run` で確かめ、`--no-follow-tags` を使う手順を足した | `catalog/skills/ship/SKILL.md`（退役済み） | 次に fork や初回の branch へ push するとき、送る ref を事前に確認し、branch 以外の tag が fork に増えない | 未計測 | 次に `full-stop` / `full-send` で fork や新規 branch へ push するとき、dry-run の送信先が対象 branch のみで、push 前後でリモートの tag が増えていないか確認する |
| 2026-11-13 | `run-codex-worker.sh` の既定 effort コメントから、出典のない「Terra high 相当を最安で達成」の比較を外した | `catalog/.apm/skills/agmsg-delegation/scripts/run-codex-worker.sh`（退役済み） | 次に Worker の既定 model や effort を議論するとき、このコメントを根拠として引かれず、luna xhigh と terra の比較は実測の todo として扱われる | 採点対象外 | スクリプトの退役により、旧コメントを外した効果を現行のモデル選定から切り分けられないため採点対象外（効果は未確認） |
| 2026-11-17 | git 管理外の対象を `codex exec` でレビューするときは `--skip-git-repo-check` を足し、結果は advisory に留める | `catalog/.apm/skills/orchestrator-worker/SKILL.md` | 次に git 管理外の対象をレビューするとき、flag 付きで起動が通り、結果が出荷工程の通過根拠に使われていない | 未計測 | |
| 2026-11-17 | verdict review の diff ファイルは対象 worktree 内の未追跡パスに置く | `catalog/.apm/skills/orchestrator-worker/SKILL.md` | 次の verdict review で reviewer が diff を読み checksum が一致し、レビュー終了後に diff ファイルが削除されている | 未計測 | |
| 2026-11-17 | nested sandbox を含む検証は Worker に割り当てず、Orchestrator の統合 gate へ集約する | `catalog/.apm/skills/orchestrator-worker/SKILL.md` | 次に `sandbox-exec` を使う bats を含むタスクで、Worker への割当てが無く、Orchestrator が最後にまとめて1回だけ実行している | 未計測 | |
| 2026-11-17 | PR 本文に関連 issue が無いときはその旨と理由を書き、PR テンプレートがあるときは `--body` の本文もその節構成に合わせる | `catalog/.apm/skills/ship/SKILL.md`（退役済み） | 次に ship で PR を作るとき、本文に issue の有無と理由が明記され、テンプレートがある repo では節構成が一致する | 対応済み | 2027-01-02: テンプレート準拠の部分は効かなかった（テンプレートがある 2 repo の直近各 6 件で準拠 0 件。ship 撤去後、後継の `file-pr` に同じ規則がない）。共通指示へ作り直した（2027-01-02 の行）。関連 issue の有無と理由を書く部分は今回測定せず、戻していない |
| 2026-11-26 | 遅い環境では mutator 専用 config で testTimeout / hookTimeout を上げないと、変異なしでも baseline が落ちて実行自体が中止される | `catalog/.apm/skills/mutation-testing-audit/SKILL.md` | 次に遅い環境で監査するとき、専用 config の timeout 設定が最初から入り、baseline 落ちで中止しない | 未計測 | |
| 2026-11-26 | mutator は Vitest 4.1 でも動作する。前提は「5 推奨、4.1 は動作実績あり」に緩める | `catalog/.apm/skills/mutation-testing-audit/SKILL.md` | 次に Vitest 4 系の repo で監査するとき、前提で弾かれず試走が始まる | 未計測 | |
| 2026-11-26 | pnpm の minimumReleaseAge が新しい mutator を弾く場合は、試走 worktree 内だけで minimumReleaseAgeExclude に足す（コミットしない） | `catalog/.apm/skills/mutation-testing-audit/SKILL.md` | 次に minimumReleaseAge のある repo で監査するとき、除外が試走側だけに留まり PR の diff に混ざらない | 未計測 | |
| 2026-11-26 | 長時間実行の進捗はプロセス名の一致でなく、ログと成果物の鮮度で判定する（ラッパーのシェルが検索に一致し、中止した実行を取り違える） | `catalog/.apm/skills/mutation-testing-audit/SKILL.md` | 次の長時間実行で、進捗報告がログの最終更新や成果物の有無を根拠にしている | 未計測 | |
| 2026-11-26 | 正規表現・パース系の等価判定は目視で決めず、原コードと変異コードを 100 件超のコーパスで差分比較して識別入力を探す | `catalog/.apm/skills/mutation-testing-audit/SKILL.md` | 次の分類で、等価疑いの regex 変異にコーパス比較の結果（識別入力の有無）が brief に付く | 未計測 | |
| 2026-11-26 | refactoring は対象モジュールのテスト品質を mutation audit で事前確認し、本物の穴があればコードを動かす前に敵対的テストを書く | `catalog/.apm/skills/refactoring/SKILL.md` | 次の refactoring で、対象に純ロジック＋単体テストがあるとき計画に mutation audit の結果（または not run の明記）が入る | 未計測 | |
| 2026-12-31 | yomiyasu の検査スクリプトは `~/.t3/worktrees/` 配下のファイルを読まないので標準入力で渡す | `catalog/.apm/instructions/ai-collaboration.instructions.md` | 次に T3 worktree で yomiyasu を使うとき、ファイル経路の拒否を踏まず標準入力で実行する | 未計測 | |
| 2026-12-31 | 常設承認がある環境では、ブランチ片付けの計画ごとの y/n を省く | `catalog/.apm/skills/git-branch-cleanup/SKILL.md` | 次の片付けで、常設承認があれば計画を示してそのまま進み、削除前の再検証は行う | 未計測 | |
| 2026-12-31 | worktree の削除とブランチ削除が拒否される条件と対処 | `catalog/.apm/skills/git-worktree/SKILL.md` | 次に削除が拒否されたとき、未確認の `--force` を使わず条件に合う対処を選ぶ | 未計測 | |
| 2026-12-31 | `t3_background_wait` は `taskIds` を配列で渡す | `catalog/.apm/skills/t3-stack/SKILL.md` | 次のセッション群で `taskId` を渡した引数エラーが出ない | 未計測 | |
| 2026-12-31 | 調査メモの未決事項が実装の可否に関わるときは、委譲前に解決するか、その部分を委譲範囲から外す | `catalog/.apm/skills/orchestrator-worker/SKILL.md` | 次の委譲3件で、未決事項を残したまま依存する実装を委譲する事例が0件 | 未計測 | |
| 2026-12-31 | verdict review の起動と受理確認は手組みせず、補助スクリプトで機械確認する | `catalog/.apm/skills/orchestrator-worker/scripts/verdict-review.py` | 次の verdict review で、受理条件の確認漏れなく受理可否が1行で返る | 未計測 | |
| 2026-12-31 | 委任の effort 既定は steward medium、実装子は Sonnet／high、Opus への格上げは例外のみ | `catalog/.apm/skills/orchestrator-worker/references/MODELS.md` | 次の委任で、envelope の effort 指定が MODELS.md の既定と一致する | 未計測 | |
| 2027-01-02 | repo に PR テンプレートがあれば、スキルの本文構成より優先してその見出しと順序に従う | `catalog/.apm/instructions/ai-collaboration.instructions.md` | 配布後に始めたセッションで、テンプレートがある 2 repo の次の各 5 件の PR 本文が節構成に従う | 未計測 | |
