# Package Decisions: Packages and MCP

[Back to index](package-decisions.md)

## chrome-devtools から ego lite へ段階的に寄せる（2026-12-02）

- Status: 採用（ユーザー判断、2026-12-02）。Mac のブラウザ操作の本線を ego lite にし、`chrome-devtools` は使わない方向へ寄せる。ego lite を実際に使ったうえで、`chrome-devtools` は要らないと本人が判断した。決め手は、本人のログイン状態を共有できて認証済みページをそのまま扱えること、操作が速いこと、プロファイル管理の摩擦がないこと
- 方針と着手順: 一括では撤去せず、少しずつ寄せる。dotfiles と apm-workspace から始める。製品別プロファイルを repo-local に宣言しているリポの分は移行期の例外として残し、後続の波で扱う。`chrome-devtools-profiles` スキルと `t3-stack` のブラウザ節も、その波まで変えない
- apm-workspace での 2 段: 手順 1 は前提の書き換えで、共通 instructions の「ブラウザ操作の選択」と `apm-usage` の references を ego lite が既定になるよう直す。この時点では root `apm.yml` の MCP 宣言 `chrome-devtools` を残すので、global 配布は続く。手順 2 は root 宣言の撤去で、手順 1 をマージしたあとに別の PR で MCP 宣言と `executables.allow` の承認を外す
- 手順 2 の実施（2026-12-02、[#270](https://github.com/jey3dayo/apm-workspace/pull/270)）: root `apm.yml` から MCP 宣言 `chrome-devtools` と `executables.allow` の承認を外した。global 配布はこれで終わる。Mac の user scope に残る登録の除去と、`chrome-devtools-profiles` スキルの退役は、この PR では扱っていない
- 追記（2026-12-04）: `chrome-devtools-profiles` スキルの退役は、後続の「chrome-devtools-profiles スキルを退役する（2026-12-04）」で完了した
- 代替の無い機能と割り切り: Lighthouse 監査、パフォーマンストレース、ヒープスナップショットといった DevTools 固有の分析には、ego lite に専用の機能が無い（2026-12-02 に ego lite 0.6.4.23 の `ego-browser skill` の出力で確認。raw CDP を呼ぶ `page.cdp()` はある）。代替の無い機能があることを認めたうえで、割り切って撤去すると本人が判断した。実際に困るフローが出たら、その時点で戻す。巻き戻しは、撤去の PR を revert して配布し直すだけで済む
- 保留: `~/.cache/chrome-devtools-mcp/` にあるプロファイルの実体を破棄するかは、別に判断する。この決定では消さない

## ego-browser の pin を外しアプリの管理へ戻す（2026-12-02）

- Status: 採用（ユーザー判断、[#263](https://github.com/jey3dayo/apm-workspace/issues/263)）。下の「ego-browser (citrolabs/ego-lite)」で決めた「root `apm.yml` の外部依存として global に配る」を置き換える。共通 instructions の「ブラウザ操作の選択」に書いた選択基準と境界は変えない
- 内容: `citrolabs/ego-lite/skills/ego-browser` の pin を root `apm.yml` から外した。スキルは、ego lite が起動のたびに 3 つの root（`.agents/skills`・`.claude/skills`・`.gemini/config/skills`）へ張る `ego-browser` のリンクに任せる。あわせて、`native:sync` がこのリンクだけを停止せずに通し、同じリンクのまま残すようにした
- 理由: pin を配ったあとに ego lite を再起動すると、3 本のリンクがすべて張り直され、APM が配ったディレクトリはリンクに置き換わった。APM が配った状態が続くのは sync の直後だけで、次の `native:sync` はリンクを退避しないと rehearse で止まる。`ego-browser` CLI の help、plist、`ego_config.json`、`Local State` を調べたが、スキルの配置を止める設定は無かった。設定が無いならアプリの挙動を受け入れる、というユーザーの判断に従った
- 通すリンクの範囲: 名前が `ego-browser` で、上の 3 つの root の直下にあり、リンクが直接指すパスが `<HOME>/.local/share/ego/` の下か `/Applications/ego lite.app/` の下にあるものに限る。直接の指し先だけで判定し、その先は辿らない。名前が同じでも指し先が範囲の外なら停止し、壊れたリンクも停止する。この範囲を環境変数で広げる手段は置いていない
- 通したリンクの扱い: sync はリンク先を複製せず、中身のコピーにも置き換えない。root を退避して apm が配り終えたあと、同じ指し先のリンクとして root へ戻す。更新前の lock が `ego-browser` を配布済みと記録していても戻すので、リンクに `--allow-drop` は要らない。rehearsal の複製では、リンクを複製の中の空のディレクトリへ向け直す
- 実測したリンクの連鎖: 2026-12-02 に ego lite 0.6.4.23 で確かめた。root の `ego-browser` は `~/.local/share/ego/ego-skills` を指し、そこから `~/.local/share/ego/active_version_dir` を経て `/Applications/ego lite.app/` の中へ出る。root からアプリの中を直接指すリンクは見ていない。それも範囲に含めたのは #263 の決定による
- lock の扱い: `apm lock`（APM 0.39.2）で再生成した。差分は `ego-browser` の 1 エントリの削除と `generated_at` だけだった
- 最初の配布での注意: pin を外したあと最初の `native:sync` の時点で、root にあるのがリンクではなく APM の配ったディレクトリ（ego lite を再起動する前の状態）で、更新前の lock がそれを配布済みと記録しているなら、ほかの package を外したときと同じく dropped として報告され、3 つの root それぞれに `--allow-drop` が要る
- 確認していないこと: リンクを残したまま実 HOME で行う `native:sync`。Bats は同じ連鎖を fixture で確かめる。配布のときに、リンクを退避せずに rehearse が通ることを受け入れの確認とする
- 再検討するなら: ego lite にスキルの配置を止める設定が入ったら、pin を戻すかを決め直す。pin を戻すと、apm が配る `ego-browser` とアプリのリンクが同じ名前でぶつかるので、この許可も同時に見直す。アプリがリンクの置き場所や指し先を変えると `native:sync` は停止するので、実測し直して範囲を直す

## ego-browser (citrolabs/ego-lite)

- Superseded: [ego-browser の pin を外しアプリの管理へ戻す（2026-12-02）](#ego-browser-の-pin-を外しアプリの管理へ戻す2026-12-02) で置き換えた。以下は当時の記録
- Status: 採用・global（2026-12-02、ユーザー判断、[#263](https://github.com/jey3dayo/apm-workspace/issues/263)）。同じ日に [`native-distribution.md`](native-distribution.md#native-と手動の境界) へ書いた「スキルは APM に載せない」を置き換える。制約は先に固めず、運用で問題が出たら #263 に記録して是正する
- 正本: `citrolabs/ego-lite/skills/ego-browser`（v2.2.1 の後の commit `56589ea8b98fd3b17a5d2316bfd8ff7b803d3293` に pin）。ego lite 本体と `ego-browser` CLI は APM の外で、DMG から手動で入れる
- 理由: 本人のログイン状態を ego lite で共有し、本人のサインインが必要なページをエージェントが扱えるようにする。どの作業で選ぶかと会社の Mac での境界は、共通 instructions の「ブラウザ操作の選択」で決める。スキルの description は他のブラウザより ego lite を優先するよう書くため、選択をスキルに任せない
- pin とガイドの版: `SKILL.md` は入口だけを持ち（`metadata.bootstrap: "true"`）、使い方は実行時に `ego-browser skill` が出力する。出力されるのは入っている ego lite の版のガイドなので、pin を上げなくてもガイドは古くならない。2026-12-02 に ego lite 0.6.4.23 で、出力が `usage guide v2.2.1 (macos)` で始まり終端行で終わることを確かめた。pin した commit の `skills/ego-browser` は、この版のアプリが同梱するスキルとファイルの構成も内容も同じだった
- 内容の確認: 2026-12-02 に pin した commit の `skills/ego-browser` を全ファイル読んだ。認証情報を読むコードと、外部へデータを送るコードは無い。`learnings/` のスクリプトは GitHub・Google・X のページを開いて DOM を読むだけである。`scripts/install.sh` は `cdn.ego.app` から DMG を取得して `/Applications` へ置き、quarantine 属性を外し、権限が足りなければ sudo を使う。取得した DMG の checksum は検証しない。このスクリプトは `ego-browser` が見つからないときにスキルが案内するもので、APM は実行しない
- 配布の確認: 2026-12-02 に APM 0.39.2 で、この pin だけを使い捨て HOME へ `apm install -g --only apm` で入れた。`.agents/skills`・`.claude/skills`・`.gemini/config/skills` に通常のディレクトリとして入り、内容はアプリ同梱のスキルに `LICENSE` が 1 つ加わったものだった。`hooks/` と `bin/` は無く、`executables.allow` に承認を足さなくても保留は出なかった
- 動く範囲: ego lite を入れた Mac でしか動かない。入れていない Mac にもスキルは配られ、そこでは install の案内だけを出す
- アプリが置くリンクとの同居: ego lite は APM が配るのと同じ 3 つの root に `ego-browser` のシンボリックリンクを置く。リンク先はアプリの中（HOME の外）にあり、`native:sync` は rehearse でこの 3 本を名前つきで拒否して止まる。これは pin の有無に関係なく起きる。配布の前にリンクを root の外へ退避する。中身のコピーへ置き換えると、APM が配る内容と `LICENSE` の分だけ違うため、3 つの root それぞれに `--allow-skip` が要る
- lock の扱い: `apm lock`（APM 0.39.2）で再生成した。増えたのは `ego-browser` の 1 エントリ（`package_type: claude_skill`）で、`deployed_files` の記録は持たない
- 再検討するなら: ego lite が起動や更新のたびにリンクを張り直すかは確かめていない。張り直すなら `native:sync` が毎回止まるので、スキルを APM から外して「手動」へ戻すことを検討する。pin を上げる前には、`skills/ego-browser` に `.claude-plugin`・`.codex-plugin`・`hooks/`・`bin/` が増えていないかと、`scripts/install.sh` の差分を確かめる

## chrome-devtools-profiles スキルを退役する（2026-12-04）

- Status: 採用（ユーザー判断、2026-12-04）。ブラウザデバッグは ego lite へ寄せ、`chrome-devtools-mcp` は新規で使わない。`catalog/.apm/skills/chrome-devtools-profiles/` と、その検証 `tests/chrome-devtools-profiles.bats` を catalog から外した。上の「chrome-devtools から ego lite へ段階的に寄せる」で後続の波に回していた分にあたる
- 開始条件: 本人の決定（2026-12-04）と、会社リポ側の repo-local 宣言の撤去完了。宣言を持っていたリポの撤去 PR はすべてマージ済みで、残りのリポには宣言がない。APM 配布側の宣言と登録は #268 と #270 で撤去済み
- 合わせて直したもの: `apm-usage` の SKILL.md と references（`recommendations.md`、`repo-local-mcp.md`、`repo-manifest.md`）、`t3-steward` の検証節から、移行期の例外と `chrome-devtools` 固有の記述を外した。`repo-local-mcp.md` の並列セッション節は、特定の MCP に依らないブラウザ MCP の注意として残した。単一プロファイルのロック、`claude-in-chrome` が常駐運用の仕組みにならないこと、資格情報の扱いである
- 残したもの: 共通 instructions の「移行期の例外」は後続の [#277](https://github.com/jey3dayo/apm-workspace/pull/277) で撤去し、`t3-stack` のブラウザ節も後続で ego lite 本線と `apm-usage` の `references/repo-local-mcp.md` 参照へ揃えた
- 保留（変更なし）: `~/.cache/chrome-devtools-mcp/` のプロファイル実体は Mac 側に残っている。破棄するかは [#273](https://github.com/jey3dayo/apm-workspace/issues/273) で別に判断する。この決定では消さない
- 巻き戻し: この退役 PR を revert して配布し直す。スキルの scripts も git 履歴に残る

## plugin 形式 package を subdirectory pin へ移行（2026-12-02）

- Status: 採用（ユーザー判断）。下の「plugin 形式 package の Claude 配布（2026-11-25）」で決めた「Claude だけ対象から外す」を置き換える。対象は `emilkowalski/skills`、`mattpocock/skills`、`nanaism/yomiyasu`、`nextlevelbuilder/ui-ux-pro-max-skill`、`shadcn/improve`
- 内容: この 5 つは repo 単位（`git:` + `skills:`）で pin せず、skill のディレクトリごとに `owner/repo/<path>#<SHA>` の形で pin する。依存ごとの `targets:` は外し、Claude にも配る。配る skill の名前と内容は変えない。あわせて次の 3 つを変えた
  - `emilkowalski/skills` の pin を `cdc447a` へ上げた。前の pin は plugin 形式ではなく、Claude にも配っていた。`cdc447a` は上流が plugin 形式になった後の commit なので、ほかの 4 つと同じ形にそろえた。配っている skill の内容は前の pin と同じ
  - render から yomiyasu 向けの変換（構造化した形への書き換えと `targets:` の付与）を外した
  - `mattpocock/skills`、`nanaism/yomiyasu`、`nextlevelbuilder/ui-ux-pro-max-skill` の `bin` 承認を `executables.allow` から外した。pin している版の skill のディレクトリに `bin/` は無い。`mattpocock/skills` と `nextlevelbuilder/ui-ux-pro-max-skill` は repo 単位のキーが subdirectory pin の依存と一致しなくなり、残すと render が失敗する
- 理由: APM が Claude native plugin として扱うのは、依存のルートに `.claude-plugin` がある package である。skill のディレクトリを依存のルートにすると通常の skill（lock の `package_type: claude_skill`）になり、parked も `~/.claude/settings.json` への plugin 登録も起きない。2026-11-25 に見送った案 A（whole plugin として登録する）と案 C（manual-skills へ複写する）と違い、配る skill の絞り込みと週次の pin 更新を両方保てる
- 確認: 2026-12-02 に APM 0.39.2 で、移行前の形と移行後の形をそれぞれ使い捨て HOME へ `apm install -g --only apm` で入れて比べた
  - `.agents/skills` に入る対象 skill のファイルは、移行の前後で内容も mode も同じだった
  - 移行後は `.claude/skills` にも同じ内容が入った
  - `~/.claude/settings.json` と plugin の置き場（`.agents/plugins`）は作られなかった
  - `executables.allow` に承認を書かなくても、保留されるファイルはなかった
  - root の `apm lock` でも対象の全エントリが `claude_skill` になった
- yomiyasu の変換を外せる根拠: 変換を入れたのは、`skills/yomiyasu/.codex-plugin` を持つ版（v2.5.0）を subdirectory の形で入れると Codex native plugin として扱われ、移行が止まったためである。上流はこの目印を削除しており、pin している v3.4.1 には無い
- ui-ux-pro-max の subdirectory pin: 以前は subdir install だと `scripts/` などの相対参照が壊れるとして避けていた（[ui-ux-pro-max（managed skill 化）](package-decisions-skill-reorganization.md#ui-ux-pro-maxmanaged-skill-化)）。pin している版では `.claude/skills/ui-ux-pro-max` の `scripts/` と `data/` が実ファイルで、subdirectory の形でも移行前と同じ内容が配られる
- 代償: 同じ SHA を共有する行が `apm.yml` に並ぶ（`cursor/plugins` の pstack と同じ形）。上流が skill のディレクトリを移すと、pin 更新のときにその行の path も直す必要がある。lock の対象エントリは作り直しになり、`deployed_files` の記録を持たない（後から足したほかの subdirectory pin と同じ）
- 再検討するなら: 上流が skill のディレクトリの中に `.claude-plugin` か `.codex-plugin` を置いたら、その skill は plugin として扱われうるので、pin を上げる前に使い捨て HOME で確かめる。`bin/` を持つ版へ上げて配布が保留されたら、`owner/repo/<path>` のキーで `executables.allow` に承認を足す
- 追記: デザイン系の一部を[2026-12-15 の配布方針](package-decisions-distribution-and-maintenance.md#2026-12-15-スキルの棚卸しで共通配布の範囲を決めた)で共通配布から外した。

- 追記: [試作の方針とプロジェクト単位での導入](package-decisions-distribution-and-maintenance.md#2026-12-19-試作の方針とプロジェクト単位で導入するスキル)に伴い、`prototype` と `grilling` を共通配布から外した。

## plugin 形式 package の Claude 配布（2026-11-25）

- Superseded: [plugin 形式 package を subdirectory pin へ移行（2026-12-02）](#plugin-形式-package-を-subdirectory-pin-へ移行2026-12-02) で置き換えた。以下は当時の記録
- Status: 採用（APM 0.38.1 更新に伴うユーザー判断）。対象は `mattpocock/skills`、`nanaism/yomiyasu`、`nextlevelbuilder/ui-ux-pro-max-skill`、`shadcn/improve` の 4 package
- 内容: この 4 つは依存ごとに `targets: [codex, cursor, agent-skills]` を付け、Claude へは配らない。Codex / Cursor / `.agents/skills` には従来どおり配る（yomiyasu は render の構造化変換側で targets を付ける）
- 理由: APM 0.37+ は plugin 形式の package を user scope で Claude native plugin として扱う。`skills:` の絞り込みがある 3 つは parked されて Claude に一切届かず、絞り込みのない `shadcn/improve` は `~/.claude/settings.json` へ plugin 登録を書き込む。後者は native 配布が settings.json を「変更されたら失敗させる」対象にしていることと衝突する。代替案は、(A) 絞り込みを外して whole plugin として登録する（mattpocock の 10 件への絞り込みが崩れる）、(C) manual-skills へ複写して loose skill のまま配る（週次 pin 更新の自動化から外れる）。2026-11-25 に使い捨て HOME で 0.38.1 の挙動（parked・settings.json 書込み・`--legacy-skill-paths` で回避できないこと・依存ごとの `targets:` で Claude だけ外せること）を実測したうえで、ユーザーが B（Claude だけ対象から外す）を選んだ
- 代償: Claude Code ではこの 13 スキル（mattpocock の 10、yomiyasu、ui-ux-pro-max、improve）が使えなくなる。必要になったら、その package だけ manual lane への複写（案 C）を個別に判断する
- 再検討するなら: APM が user scope でも `skills:` の絞り込みを loose skill として配れるようになったら、`targets:` を外して Claude へ戻す

## jev-lint (mizchi/jev-lint)

- Status: 採用・opt-in（2026-11-20、ユーザー判断）
- 正本: CLI 本体は mise で `npm:jev-lint` 0.9.0 に pin。設定は root `.jev-lint.yaml`（`rules:` は allowlist）、実行は hidden タスク `jev:dry-run` / `jev:check`
- 理由: 決定的なリンタでは表現できない意味的な指摘（コメントと実装の食い違い、エージェント向け指示の不明瞭さ、シェルスクリプトの見えない副作用）を、Jev（TypeSafe AI）の確率判定で拾う。主な対象は `.apm` 配下の SKILL.md 等の指示・文章で、走査はドットディレクトリを降りないため設定で明示列挙している
- 境界: 判定対象のコードを TypeSafe API へ送信するため、`check` と CI には入れない。キーは環境変数 `TYPESAFE_API_KEY` でのみ渡し、設定ファイルには書かない。閾値は上流コーパスで調整されたものなので、指摘は人の判断候補として扱う
- 公式: https://github.com/mizchi/jev-lint
- 再検討するなら: 全量実行は dry-run 実測で約 $0.30（188 ファイル / 6,684 subjects）。利用実績が乏しい、または誤検出の精査コストが見合わなければ外す

## parallel (Parallel.ai MCP)

- Status: 採用・global（2026-11-11）
- 設定: `transport: http`、`https://mcp.parallel.ai/mcp`。API key は任意で、必要なら `PARALLEL_API_KEY` を Authorization Bearer header として追加する
- 理由: Context7 のライブラリ文書検索と分け、一般 Web の検索・取得・判断を扱う
- 公式: https://docs.parallel.ai/integrations/mcp/quickstart
- 再検討するなら: 組み込み `WebSearch` / `WebFetch` と役割が重複し、利用実績が乏しい場合

## opencli (jackwener/opencli)

- Status: 採用・global（2026-11-09、ユーザー判断）
- 正本: `jackwener/opencli/skills/opencli-usage` と `jackwener/opencli/skills/opencli-browser`（v2.0.3 の commit `9bc5f5ca132ec4d4e48d7ee517d4303bf159e8e8` に pin）。CLI 本体は dotfiles の mise で `npm:@jackwener/opencli` として管理（実体 2.0.3）
- 理由: ログイン済みブラウザのセッションを再利用して Web サイトを CLI 化する OpenCLI の公式エージェントスキル。usage はコマンドとサイトのリファレンス、browser はアダプタの無いページをその場で操作するためのもの。X のキーワード検索や Amazon など、通常の API やブラウザ経路では届かない読み取りをエージェントから使えるようにする
- 他のスキル（`opencli-adapter-author`、`opencli-autofix`、`smart-search`）は入れない。アダプタの新規作成や修復が必要になったら、その時点で追加を判断する。なお README に載る `opencli-browser-sitemap` / `opencli-sitemap-author` は現行ツリーに存在しない
- lock の扱い: この変更の `apm.lock.yaml` は `apm lock`（APM 0.35.0）で再生成した。新規 2 エントリには `deployed_files` がまだ無い（`unslop` のエントリと同じ状態）で、次の `mise run deploy` で記録される
- 再検討するなら: CLI のバージョンを上げるときは、スキルの pin も同じタグの commit に揃える

## catalog の global ガイドを APM の instruction にする（2026-11-08）

- Status: 採用（REPO 側。実 HOME の切り替えは本人が `mise run migrate:roots -- --apply` を明示実行する）
- 正本: `catalog/.apm/instructions/ai-collaboration.instructions.md`（1 ファイル。frontmatter の下の本文は旧 `catalog/AGENTS.md` と byte 一致）
- 配布: user-scope install が Claude rule `~/.claude/rules/ai-collaboration.md` を置き、apply の `apm compile -g --clean` が `~/.codex/AGENTS.md` と `~/.cursor/AGENTS.md` を書く。旧 sync による root 3 つの上書きコピーと、project-scope の `apm compile --target codex --output` はやめた。APM の目印があり Build ID とも一致する root は APM の出力で、compile が書き直す。`--clean` が消すのは、rule と重なる未編集の Claude の生成物だけ（実測）。目印を残したまま編集された root は、APM 0.35.0 の compile が Claude 以外で上書きしてしまう（symlink ならリンク先を上書きする。実測とソース）。そのため apply は、Codex か Cursor の root（リンク先を含む）がこの状態なら compile を飛ばして警告する。編集された Claude の root は APM が残すので、compile は止めない。判定は APM と同じ規則にそろえる: `has_valid_build_id` と同じ計算、目印は先頭の空白（Python の `str.isspace()` の 29 文字。.NET の `TrimStart()` だけでは U+001C〜U+001F が残るので明示する）を除いた前方一致、CRLF と単独の CR は LF 扱い、BOM は残す（境界の 8 ケースで APM 本体と一致）
- 1 ファイルにした理由: 本文が他の節を位置で参照している（「上の表」、「この文書」）。16 節に分けると参照の意味が変わり、Claude の rule の読み込み順も保証されない。分割は別の判断として残す
- 既存 root の扱い: APM は目印の無い root を上書きしない。旧 sync のコピー（過去の `catalog/AGENTS.md` と byte 一致）だけを `migrate:roots` が `<name>.<UTC>.bak` へ移す（既定は dry-run）。手書きの root、symlink、APM の生成物（編集済みを含む）は触らない。`~/.claude/CLAUDE.md` が旧コピーのままだと、APM が同じ本文を rule として足し二重に読まれるため、`install:catalog`・`refresh`・`install:pins`・`upgrade` は止まる。題名（本文の先頭行）が同じで byte 一致しない編集済み・旧版のコピーも止める（git 履歴が無い checkout で古い版を見逃さないため）。目印を残して編集された `~/.claude/CLAUDE.md`、生成物への symlink、目印の行だけを消した生成物（先頭の HTML コメント行を飛ばして題名を比べる）も止める（どれも `--clean` が残すため rule と二重になる）。未編集の生成物は通し、`--clean` で消えずに rule と並んで残ったら doctor が警告する。利用者が直接打つ `apm install -g` は止められない
- OpenCode: `~/.config/opencode/AGENTS.md` には本文を書く。ただし書くのは、そのファイルがガイドのコピーのとき、または無くて `~/.claude/CLAUDE.md`（OpenCode の fallback）が無い・旧コピー・未編集の APM の生成物のときだけ。手書きの `CLAUDE.md` を読んでいる OpenCode の挙動は変えない
- doctor: `apm.lock.yaml` の catalog の `deployed_files` を実体と照合し、記録された path が無ければエラーにする。ただし skills と agents の path は警告と件数（stale）だけにする。apply が作業中の catalog から同期し直すので、catalog から消したファイルは push 後の `install:catalog` で lock から外れるまでの間、lock にだけ残るため。内容の差（作業中の catalog や private の上書き）は件数だけ出す。commands と rules は custom sync のままなので、従来の検品も残す
- lint: `lint-frontmatter` と `lint-catalog-leaks` の対象に `catalog/.apm/instructions` を足した
- `apm pack`（0.35.0）は配布経路に採らない。既定の claude-plugin 形式は bundle を作れるが、claude と codex の project に入れてもガイドは `.github/instructions` に置かれ Claude の rule にならない。agent-plugin 形式は agents と instructions を持てないとして pack を拒否する。apm 形式は空の bundle になる。そのため `apm-policy.yml` も入れない
- 互換のために残した書き手: OpenCode は `~/.config/opencode/AGENTS.md` が無いと `~/.claude/CLAUDE.md` を読む（opencode.ai/docs/rules）。APM は host の targets に opencode が無いとこのファイルを書かず、opencode を targets に足すと拒否される agents も配られる。そのため apply が本文を書く（無いとき・旧コピーのときだけ）。Pi の `~/AGENTS.md` も本文のコピーを続ける
- 残したもの: `claude-md-design` と `model-policy` は custom の rules sync のまま（instruction にすると Codex の root に畳み込まれる）。`claude-md-design` の `paths:` は移動先に合わせた
- 再検討するなら: APM が user-scope の opencode root を targets と別に書けるようになったら、OpenCode のコピーを外す。分割するなら、本文の位置参照を先に解消する
- 追記（2026-12-15）: 実 HOME は 2026-11-10 に native へ切り替えた。`mise run migrate:roots` は退役済み。以降は [native の配布手順](native-distribution.md#入口)に従う。

## agent-desktop (vercel-labs/agent-desktop)

- Status: 採用・global（2026-10-31、ユーザー判断）
- 正本: `vercel-labs/agent-desktop/skills/agent-desktop`（v1.0.2 の commit に pin）。CLI 本体は dotfiles の mise で `npm:agent-desktop` 1.0.2 に pin
- 理由: OS のアクセシビリティツリー経由でデスクトップアプリを読んで操作する CLI。macOS では Ghostty にアクセシビリティ権限を付けて使う
- OS 別スキル（`agent-desktop-macos` など）は入れない。本体スキルが `agent-desktop skills get platform` で CLI から読み込む設計のため
- 再検討するなら: CLI のバージョンを上げるときは、スキルの pin も同じタグの commit に揃える

## mcp-simple-voicevox

- Status: global MCP から外した（2026-10-29、ユーザー判断）。2026-11-06 に、通知が邪魔になったため復活しない方針と確認した。
- 理由: apm 0.31.0 のマニフェストには MCP を無効のまま残す項目がない（`enabled` は `extra` の拒否リストに入っている。`apm_cli/models/dependency/mcp.py`）。止めるにはエントリの削除しか手段がない。
- 手順: `apm.yml` の `dependencies.mcp` から削除し、skill inventory の global MCP 一覧を更新した。`apm.lock.yaml` は deploy で再生成する。
- 通知への影響: `catalog/AGENTS.md` の音声通知ルールは、2026-11-06 に削除した。
- 復活手順: 次の定義を `apm.yml` の `dependencies.mcp` に戻し、skill inventory の一覧にも `mcp-simple-voicevox` を足して `mise run deploy` を実行する。

  ```yaml
  - name: mcp-simple-voicevox
    registry: false
    transport: stdio
    command: npx
    args:
      - -y
      - "@t09tanaka/mcp-simple-voicevox"
  ```

## aws-credential-helper

- Status: global APM の管理対象から撤去（2026-10-19、ユーザー判断）。会社マーケットのプラグインで管理する形に一本化。
- 決定: aws-credential-helper は 会社マーケットのプラグインで管理（Claude Code / Codex / Grok 共通）。理由は org 制限リポジトリの参照権限の問題と、apm との二重導入を防ぐため。
- 手順: `apm.yml` の `# --- org-restricted ---` グループごと削除、`apm.lock.yaml` の該当レコード削除、skill inventory の global 記載を更新。
- 経緯: 2026-10-07 に global APM へ再追加していた。2026-10-05 には一度 global から撤去し repo-local へ移管していた（依存元 `<work-marketplace>` が internal で全体更新を妨げるため）。
- 利用側: Claude CLI / Codex CLI には marketplace プラグインとして導入済み。APM 経由の配置は次の `mise run deploy` で所有記録が消える（プラグイン側のコピーは別レーン）。
- 再検討するなら: marketplace プラグインだけでは届かないターゲットが出たとき。

## 会社マーケットの service-integration plugin を APM の外で管理する（2026-12-08）

- Status: APM の管理対象外。Claude Code / Codex それぞれの plugin 機能で導入している。上の aws-credential-helper と同じ扱いを、`<work-marketplace>` の `plugins/service-integrations/<id>` 全般に広げて記録する。
- 有効化の場所（2026-12-08 に実機で確認）:
  - Claude Code: `~/.claude/settings.json` の `enabledPlugins`（`<id>@<work-marketplace>`）。実体は `~/.claude/plugins/cache/<work-marketplace>/<id>/<version>/`。
  - Codex: `~/.codex/config.toml` の `[plugins."<id>@<work-marketplace>"]` と `[marketplaces.<work-marketplace>]`。
  - 2 つの有効化は独立していて、同期しない。Codex 側のほうが有効な plugin が少ない。揃えたいときは `config.toml` に plugin の節を足す（リポジトリ外のファイルなので、編集前にユーザーへ確認する）。
- 中身: 確認した plugin は `.claude-plugin/plugin.json`（`skillsPath: "skills"`）と `skills/<id>/` だけで、hooks や MCP を持たない。skill 側に `agents/openai.yaml` を持つものがある。
- 管理しない理由:
  - この repo は PUBLIC で、会社マーケットの repo 名・plugin id を `apm.yml` に書けない（internal-api と同じ制約）。
  - 取得に社内 org の認証が要り、全体更新を止めうる（aws-credential-helper と同じ）。
  - plugin のまま入れているので、APM と二重導入にならない。
- APM で管理する場合の形（未検証）:
  - plugin のルートではなく skill のディレクトリで pin する（`<work-marketplace>/plugins/service-integrations/<id>/skills/<id>#<SHA>`）。ルートに `.claude-plugin` があると APM は Claude native plugin として扱い、`~/.claude/settings.json` へ書き込んで native 配布の検査と衝突する。skill のディレクトリを依存のルートにすれば通常の skill（`claude_skill`）になる。根拠は [plugin 形式 package を subdirectory pin へ移行（2026-12-02）](#plugin-形式-package-を-subdirectory-pin-へ移行2026-12-02)。
  - 呼び名が `<id>:<id>` から `<id>` に変わる。`enabledPlugins` と `config.toml` の plugin を外さないと同じ skill が二重に見える。
  - 実際に入れる前に、使い捨て HOME で `--only apm` の install を試し、settings.json と plugin 置き場が作られないことを確かめる。
- 再検討するなら: Codex・Cursor・`.agents/skills` へ plugin 機能なしで配る必要が出たとき、または会社マーケットが公開・認証の制約を外せたとき。
- 現状の確認: `jq .enabledPlugins ~/.claude/settings.json` と `grep -n '^\[plugins\.' ~/.codex/config.toml`。

## work-skill-deployer

- Status: global APM の管理対象から撤去（2026-10-02）
- 理由: 使っていないため、ユーザー判断で削除。
- 手順: `apm.yml` の依存、`apm.lock.yaml` の該当レコードと所有する配布メタデータ、
  skill inventory の記載を削除。残りの依存は変更せず、`aws-credential-helper` は維持する。
- 配布先: 今回は commit / push まで。実環境への deploy は未実施。
- 再検討するなら: スキル配布の具体的な利用が必要になったとき。

## 1Password MCP

- Status: global APM から撤去・host-local user scope へ移管（2026-07-22）
- 理由: 1Password デスクトップアプリとローカル承認 UI に依存し、macOS、native Linux、
  WSL で実行コマンドが異なる。共有 `apm.yml` の macOS 絶対パスを WSL に配布すると
  MCP startup error になるため、ポータブルな global MCP と分離する。
- 現在の配置: `mise bootstrap` の final hook がホスト上の MCP コマンドを解決し、Codex / Claude
  の user-scope MCP を冪等に同期する。native 環境では `onepassword-mcp` / `1password-mcp`、
  WSL では Windows App Execution Alias の `1password-mcp.exe` を利用する。APM は同名エントリを
  所有せず、`~/.codex/config.toml` と `~/.claude.json` は生成先として扱う。
- 再検討するなら: APM が MCP エントリ単位の OS / capability 条件を正式サポートした時点で、
  host-local 配置からの再統合を検討する。

## MCP 配布方針（2026-11-16）

- Status: APM の公式ベストプラクティスに従い、`apm.yml` の `dependencies.mcp` で管理
- 配布方式: `mise run native:sync` の migrate 後に `apm install -g --only mcp` で配布
- 例外: 1Password MCP は `scripts/lib/host-mcp.sh` で個別管理（OS 依存のコマンドパスのため）
- 出典: https://github.com/microsoft/apm/blob/v0.35.1/docs/src/content/docs/producer/author-primitives/mcp-as-primitive.md
- 現在配布中: context7 (stdio), parallel (HTTP), linear (HTTP), aqua-voice (HTTP/OAuth)
- 追記（2026-12-04）: 上の一覧は 2026-11-16 時点のもの。`sentry`（HTTP）は後日「sentry MCP（復活）」（[`package-decisions-skill-reorganization.md`](package-decisions-skill-reorganization.md)）で復活し、現行の `apm.yml` の `dependencies.mcp` に含まれる
- 公式 (aqua-voice): https://aquavoice.com/mcp

## Jina Reader MCP

- Status: global APM から撤去（2026-09-28）。
- 理由: ユーザー判断で撤去。検索と URL 取得は組み込みの `WebSearch` / `WebFetch` と `ax` で足りる。
- 手順: `apm.yml` から外し、`mise run deploy:fresh` で `apm.lock.yaml`・`~/.claude.json`・`~/.codex/config.toml` から消した。
- 再検討するなら: 組み込みツールで取れない検索・取得が繰り返し必要になったとき。

## Mobbin MCP

- Status: global APM から撤去（2026-09-25）。2026-09-06 にデザイン作業の UI reference 検索用として追加していた。
- 理由: 有料プランでしか使えないため。
- 手順: `apm.yml` から外し（6bfca8b）、`mise run deploy:fresh` で `apm.lock.yaml`・`~/.claude.json`・`~/.codex/config.toml` から消した。
- 再検討するなら: 無料で使えるようになったとき、または有料プランを契約したとき。

## Cursor user-scope MCP (`~/.cursor/mcp.json`)

- Status: MCP は APM が管理する（2026-12-02 改訂）。下の「手書き維持」は 2026-07-25 の判断で、履歴として残す。
- 旧 Status: 手書き維持（2026-07-25）
- 理由: APM の `apm install -g` は Cursor を user-scope 対象外にする（project の
  `.cursor/mcp.json` のみ）。更新頻度も低いため、同期スクリプトや host-local レーンは作らない。
- 当時の配置: `~/.cursor/mcp.json` を手編集。`apm.yml` の `mcp:` と内容が重なっても APM は
  ここを再生成しない。
- 再検討するなら: APM が `~/.cursor/mcp.json` への user-scope 書き込みを正式サポートした時点。

### 2026-12-02 改訂: MCP は APM が管理するものとして扱う

- 実測: 2026-12-02 の `native:sync`（PR #270 で `chrome-devtools` を root `apm.yml` の `dependencies.mcp` から外したあとの配布）で、MCP stage（`apm install -g --only mcp`）が `~/.cursor/mcp.json` から stale な `chrome-devtools` を除去した。その sync の `mcp-distribution.log` に `Targets: claude, codex, cursor, antigravity` と `Removed stale MCP server 'chrome-devtools' from Cursor MCP config` が残っている。旧判断の「APM はここを再生成しない」は、現在の APM と root `apm.yml` の `targets`（`cursor` を含む）では成り立たない。
- 決定: 現状を受け入れ、`~/.cursor/mcp.json` の MCP は APM が管理するものとして扱う。Cursor に配る global MCP は root `apm.yml` の `dependencies.mcp` で宣言し、このファイルの手編集を前提にしない。配布の仕組みは変えない。
- 運用上の注意: MCP stage は書く前に `~/.codex/config.toml`・`~/.claude.json`・`~/.gemini/config/mcp_config.json` を `<ファイル>.pre-apm-mcp-<UTC>` へ退避するが、`~/.cursor/mcp.json` は退避の対象に入っていない（`scripts/lib/native-core.sh` の `run_apm_mcp_distribution`）。Cursor から除去された entry は退避ファイルから戻せないため、必要なら root `apm.yml` の `dependencies.mcp` に宣言し直して配り直す。
- 未確認: root `apm.yml` に無い entry を `~/.cursor/mcp.json` へ手で足した場合に、MCP stage がそれを残すかどうか。
- 再検討するなら: 手で足した entry が消えて困ったとき、または Cursor 面にも退避が必要になったとき。

## emilkowalski/skills (emil-design-eng ほか)

- Status: 採用・global（2026-07-16）
- 正本: `emilkowalski/skills` リポジトリ配下
  - `skills/emil-design-eng`
  - `skills/review-animations`
  - `skills/improve-animations`
  - `skills/find-animation-opportunities`
  - `skills/apple-design`
- 理由: UI Skills ディレクトリ精査で選定。Emil Kowalski のデザインエンジニアリング哲学
  （アニメーション判断フレームワーク、easing/duration 基準、Sonner 原則）に特化しており、
  `frontend-design`（生成方向）や `baseline-ui`（高速 deslop）と役割が重ならない。
  UI の仕上げ品質・モーション判断のレビュー基準として補完。同リポジトリの姉妹スキル
  （レビュー・監査プラン・用語逆引き・アニメーション機会発見）も併せて導入。
  `find-animation-opportunities` は read-only でアニメーション追加候補を提案するのみ、
  実装は行わない点に注意（`improve-animations` / `review-animations` と役割分担）。
- 撤去: `animation-vocabulary`（2026-08-09）。用語逆引きはモデルが素で答えられるため、
  trigger を持つスキルとして常駐させる価値がない。`/review` `/fix` `/find` 系のように
  「頼みたい作業の完成品プロンプト」になる verb スキルは残す。
- 見送った同群: `vitest` / `pnpm`（モデル既知 + mise/lefthook 運用と衝突しうる）、
  `12-principles-of-animation`（`fixing-motion-performance` + `transitions-dev` でカバー）、
  `playwright-cli`（`browser-harness` で代替）、`shadcn`（`ui-styling` でカバー）。
- 再検討するなら: `frontend-design` / `baseline-ui` との発火競合が実運用で目立つ場合。

## understand (Lum1104/Understand-Anything)

- Status: 撤去（2026-09-05）
- 旧正本: `Lum1104/Understand-Anything/understand-anything-plugin/skills/understand`
- 理由: 初見リポジトリで実際に起動するかを観察対象にしていたが、観察期間中に一度も
  起動しなかった。コードベースの knowledge graph を生成する重量スキルで、実際の入口は
  「どこにあるか」「どう繋がっているか」の問いであり、そこは `deep-explore` /
  `researcher` の 2 者で埋まっている（`serena` は 2026-09-09 に撤去）。常駐 trigger を
  持つ価値がない。
- 従属品: `understand-dashboard` は 2026-08-09 に先行撤去済み（本体の出力を表示するだけ）。
- 追記（2026-09-23）: `deep-explore` agent を削除した。grepai が未導入で、実行しても
  組み込み Explore agent へ縮退していたため。単一 subsystem の位置確認は組み込み
  Explore agent、複数 subsystem に跨る調査は `researcher` に統一する。
- 再検討するなら: 単発の探索ではなく、同一リポジトリを繰り返し横断して構造を参照する
  作業が定着したときに見る。その場合も global ではなく対象リポジトリの `apm.yml` へ
  repo-local で入れる。

## 社員向けスキル検索 index / CLI（自作案）

- Status: 見送り（2026-09-05）
- 提案: 2026-07-15。global から専門スキルを外し、軽量な検索・導入入口だけを global に残す案。
- 理由: スキルの採用は検索して選ぶのではなく、話題になったものを試して残すか決める形で
  回っている。検索 index が要る前提そのものが成立していない。`apm search` は
  マーケットプレイスのプラグイン検索で別物、`find-skills` は skills.sh / `npx skills`
  向けで社内 catalog と APM の scope 判定を扱わないため、作るなら自作になる。
  その工数を払う需要が観測されていない。
- 再検討するなら: 自分以外の利用者が増えて「どのスキルがあるか分からない」が実際に
  詰まりになったときに見る。それまでは `docs/skill-inventory.md` の一覧で足りる。
- 再検討時の出発点（2026-07-15 の設計メモ）:
  - 検索インデックスは `catalog/**`、`optional-skills/**`、root `apm.yml` / `apm.lock.yaml` の external 依存を統合する。
  - 検索結果には skill id、用途、scope、source kind、upstream / package ref、trust・license 情報、導入コマンド、現在の global 配布状態を表示する。
  - 導入先リポジトリで `apm.yml` を更新する。workspace-owned optional は単体 ref、external bundle は必要な場合だけ `--skill <id>` を使い、global へ直接追加しない。
  - `find-skills` は検索体験・候補説明・導入導線の参考にとどめ、APM-aware な index / CLI を別途設計する。

## agmsg (fujibee/agmsg) の worktree path の癖

- Status: 回避策で運用（2026-09-05）。upstream への起票はしない
- 症状: `join.sh` は linked worktree の path を repo root へ正規化して登録するが、
  `identities.sh` に worktree path を渡すと空を返す。`agmsg-delegation` の Lifecycle 3 が
  求める exact identity verification が、worktree から呼ぶとそのままでは成立しない。
- 回避策: `identities.sh` へは canonical な repo root を渡す。
  `git -C <worktree> rev-parse --path-format=absolute --git-common-dir` の親、または
  `git -C <worktree> worktree list --porcelain` の先頭 entry で求める（どちらも
  `pwd -P` と一致することを実測済み）。手順は `agmsg-delegation` の Lifecycle 3 に記載。
- なぜ直さないか: 外部パッケージで、こちらから触れるのは呼び出し側だけ。回避策が
  スキルに入って運用が回っており、起票して追随を待つ利益が小さい。
- 再検討するなら: worktree からの委譲が日常になり、呼び出し側の正規化を毎回書くのが
  負担になったときに見る。
- 後続: 2026-11-16（日本時間）に [PR #150](https://github.com/jey3dayo/apm-workspace/pull/150) で `agmsg` への依存を撤去した。[保留解消の追記](package-decisions-distribution-and-maintenance.md#2026-11-12-agmsg-を-v151-に戻した)は 2026-12-04。

## make-interfaces-feel-better (jakubkrehel)

- Status: 撤去（2026-07-23、[`package-decisions-skill-reorganization.md`](package-decisions-skill-reorganization.md) の「skill 監査に基づく撤去（2026-07-23）」参照）
- 旧 Status: 採用・global（2026-07-16）
- 正本: `jakubkrehel/make-interfaces-feel-better/skills/make-interfaces-feel-better`
- 理由: UI Skills ディレクトリ精査で選定。マイクロインタラクション・タイポグラフィ・
  surface の具体的な数値基準（concentric border radius、scale(0.96)、tabular-nums、
  hit area 44px 等）を持ち、`baseline-ui` の高速パスに対する深掘りレビューとして棲み分け可能。
- 再検討するなら: `emil-design-eng` と指摘が重複しすぎる場合はどちらかに寄せる。

## japanese-tech-writing (k16shikano の gist)

- Status: alias 付き外部依存（2026-09-08）。2026-07-03 から catalog に vendored していたが、
  adapter の alias 対応（commit `9d820b3`）が入ったので [`package-decisions-distribution-and-maintenance.md`](package-decisions-distribution-and-maintenance.md) の「第三者 skill の既定レーン（2026-09-08）」の
  既定へ移した。`catalog/skills/japanese-tech-writing/SKILL.md` は削除済み。
- 正本: 上流 gist。`apm.yml` の object form の依存宣言が参照を持つ。
  `git: https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d.git`
  - `ref: c7189cdc9c2520be50418209834145bdf3a46e97` + `alias: japanese-tech-writing`。
- 上流: `k16shikano` の gist `fd287c3133457c4fd8f5601d34aa817d`（第三者、現存・更新継続中）。
  https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d
- `git:` は `https://` を明示する。短縮形へ正規化されると apm が SSH を先に試し、
  `gist.github.com` の host key 未登録で `Host key verification failed` になる。
  https 明示なら初回試行が HTTPS に固定され、`APM_ALLOW_PROTOCOL_FALLBACK` も
  `known_hosts` の変更も要らない。
- 追随: `ref` の SHA を更新して rollout する。手動 diff は不要になった。
- 恒久的な差分は解消した（2026-09-08）。vendored の間は `scripts/replace-bold-headings.ts` が
  LLM 口調リストの太字ラベル 6 箇所を house style として剥がしていたが、外部依存は
  `apm_modules/` の clone をそのまま配るため整形の対象外で、上流と完全一致する
  （実測: 配布物の sha256 が 4 面とも一致、太字 6 箇所を保持）。
- 供給元が面によって違う。`~/.claude` / `~/.cursor` / `~/.opencode` / `~/.agents` は
  `scripts/apm-workspace.sh` がローカル作業ツリーから stage するので `mise run apply` で即時に入れ替わる。
  `~/.config/opencode` は upstream apm が `jey3dayo/apm-workspace/catalog#main` の取得済みコピーから
  配るため、push と `mise run refresh` を回すまで旧 vendored 版を配り続ける（2026-09-08 実測）。
- `natural-japanese`（`coji/natural-japanese`、外部依存）との棲み分け: 本スキルは
  技術書の章・記事の規範（一文一行、脚注、パラグラフライティング、論証の厳密さ）を扱い、
  `natural-japanese` はビジネス文書の自然さと AI 臭さの除去を扱う。名前が近く混同しやすい。
- 再検討するなら: 上流 gist が消えた場合は vendor へ戻す。その場合の置き場は `catalog` ではなく
  `manual-skills/.apm/skills/**` + `upstreams/japanese-tech-writing/PROVENANCE.md`。

## 外部スキル 7 本の撤去（2026-12-04）

- Status: 撤去（2026-12-04）
- 対象:
  - `cursor/plugins/cursor-team-kit/skills/thermo-nuclear-code-quality-review`（併せて孤立する `catalog/.apm/agents/thermo-nuclear-code-quality-review.agent.md` も撤去）
  - `mattpocock/skills` の 5 本（`codebase-design` / `domain-modeling` / `improve-codebase-architecture` / `research` / `setup-matt-pocock-skills`）
  - `Jakubantalik/transitions-dev/skills/transitions-dev`
- 理由: ポートフォリオ整理で常時ロードの外部スキル数を絞り込んだ。`thermo-nuclear-code-quality-review` は `/code-review` や `pstack` / `sol-loop` / `council` で足りており実利用がなかった。`mattpocock/skills` の 5 本は初期セットアップ用（`setup-matt-pocock-skills`）や他スキル・組み込み機能と重複する領域を外し、`prototype` / `retro` / `wayfinder` / `grilling` / `writing-for-agents` に絞った。`transitions-dev` も `emilkowalski/skills` 系と重複するため外した。なおレビュー系は `tstack` と併せて `pstack` 系を活かす方針とした。
- 再検討するなら: 上記領域で既存スキル・組み込み機能に明確な不足が出た場合に個別 SHA pin で再導入する。
- 再導入: [2026-12-25 に transitions-dev を再導入した](#transitions-dev-を再導入2026-12-25)。

## transitions-dev を再導入（2026-12-25）

- Status: 再導入・global（2026-12-25）
- 正本: `Jakubantalik/transitions.dev/skills/transitions-dev`（旧依存の `Jakubantalik/transitions-dev` とは別リポジトリ）
- 理由: 公開リポジトリの repo-local 依存にすると上流スキルの生成物を公開 repo へ同梱することになるため、上流の配布ファイルを repo に置かず global 依存として管理する。`emilkowalski/skills` 系と役割が重なる点は残るが、本人判断で再導入する。
- 上流: `skills/transitions-dev/` は上流で `index.html` から生成される payload で、再配布には制限がある。`LICENSE.txt` はスキルに同梱される。
- 再撤去するなら: `apm.yml` から該当行を外し、`mise run upgrade:deps` で lock を再生成する。
