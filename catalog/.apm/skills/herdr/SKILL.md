---
name: herdr
description: >-
  Edit ~/.config/herdr/config.toml (keys, theme, sidebar, notifications, worktrees)
  and fix `herdr config check` / startup warnings; inspect or drive live Herdr
  workspaces, panes and agents via the CLI; spawn Claude/Codex in a new pane
  (scripts/spawn-agent.sh).
---

# Herdr Configuration and Runtime Control

herdr は tmux 風 prefix モードを持つ agent runtime。設定は単一の TOML ファイルで管理し、live workspace / tab / pane / agent は socket API の CLI helper で操作する。

**設定編集はこのスキルが正本。runtime 操作のコマンド仕様は binary 同梱の `herdr --skill` が正本**（下記「Runtime control」参照）。

## Key facts

- 設定ファイル: `~/.config/herdr/config.toml`（Windows は `%APPDATA%\herdr\config.toml`。`HERDR_CONFIG_PATH` で上書き可）
- デフォルト全設定の出力: `herdr --default-config`（コメント付き。インストール済み version の実体なので docs より優先する）
- 検証: `herdr config check` — 未知キー、型不一致、無効な sidebar トークン、存在しないサウンドファイルを報告する。正常時は `config: ok`。`HERDR_CONFIG_PATH=<候補ファイル> herdr config check` で本番 config を触らずに素案を通せる
- version: `herdr --version` / 更新は `herdr update`。stable の最新は `curl -fsSL https://herdr.dev/llms.txt` の `Current stable release:` 行
- 反映: `herdr server reload-config`（再起動不要。startup-only 設定のみ再起動が必要）
- 不正な値は安全なデフォルトに fallback し、startup warning が出る。warning は `~/.config/herdr/herdr-server.log` で確認する
- キーバインドをデフォルト（v2）へ戻す: `herdr config reset-keys`（config.toml をバックアップして `[keys]` / `[[keys.command]]` を除去）
- client / server で所属が分かれる: theme・sidebar レイアウト・copy 挙動・keybindings は **client** のローカル config、pane defaults・worktrees・integrations・custom command は **pane が動く server** の config

## Configuration workflow

1. 既存 config を読む — `~/.config/herdr/config.toml` を必ず先に読む。コメントに書かれた規約（prefix 選定、Ghostty 互換バインド、JIS キーボードの `¥` 扱いなど）はユーザーの設計判断であり、編集時に必ず維持する。
2. 設定項目を確認する — 対象セクションの要約は [references/configuration.md](references/configuration.md)（基準は stable 0.9.1）。そこに無い項目・挙動が疑わしい項目は推測せず、次の順で一次情報を引く。

   ```bash
   herdr --version                        # 手元の binary
   curl -fsSL https://herdr.dev/llms.txt  # 現在の stable version と version 固定の一次情報索引
   ```

   キーの型・デフォルト・許容値・説明は **機械可読な config-reference JSON が正本**。全文を読み込まず jq でキー指定して引く（コマンド形は references/configuration.md 冒頭）。構造の解説とレシピが要るときだけ https://herdr.dev/docs/configuration/ を取得する。

   **手元の binary が stable より古いことがある。** `herdr config check` が references/configuration.md の項目を未知キーとして拒否したら、回避策を書かず、まず `herdr update` で上げられないかユーザーに確認する。

3. 編集する — 既存のセクション順・コメントスタイルを保って編集する。新規作成時は `herdr --default-config` を丸ごと写さず、ユーザーが求めた項目だけを書く（herdr は未指定項目をデフォルトで補う）。
4. 反映と検証 — `herdr config check` で `config: ok` を確認してから `herdr server reload-config` を実行し、`herdr-server.log` の末尾に新しい config warning が出ていないことを確認して完了。warning が出た場合は該当値を修正して再実行する。

## Keybinding safety rules

キーバインドは prefix-first が原則。直接ショートカットはシェルや TUI から入力を奪う。

- `prefix+n` = prefix を押してから `n`。`ctrl+alt+n` = 直接ショートカット。プレーンな印字キー単独（`"n"` など）は入力を横取りするため禁止 — 意図的な直接バインド以外は必ず `prefix+` を付ける
- 直接バインドを足すなら `ctrl+alt` 系が最も安全。主要ターミナルと GNOME / KDE のデフォルトを避けた family として公式に推奨されている。prefix バインドを残したまま配列で併記する形にする
- 例外: `navigate_workspace_*` / `navigate_pane_*` は navigate-mode 専用でプレーンキー可（`j`, `k` など）。ただし `prefix+`, `esc`, `enter`, `tab`, `shift+tab`, `left`, `right`, 無修飾 `1`–`9` は使えない
- 1つのアクションに複数キーを配列で割当可: `next_tab = ["prefix+n", "ctrl+alt+]"]`
- インデックスバインドは `1..9` 表記: `switch_tab = "prefix+1..9"`（legacy `[keys.indexed]` は互換のため parse されるが新規 config では使わない）
- バインドを外すときは空文字列 `""` を代入する
- デフォルトキーを別アクションに割り当てるときは、元のアクションの退避先を検討する（例: `prefix+o` を `cycle_pane_next` に使うなら `open_notification_target` を別キーへ）
- copy mode 中も設定した prefix は prefix として効く。デフォルト `ctrl+b` のままだと copy mode の page-up が使えないので、`ctrl+b` を page-up に使いたいなら prefix を別キーにする

キー文字列は `ctrl+a` / `shift+n` / `alt+1` / `cmd+k`、特殊キー `enter` `tab` `esc` `left` 等、名前付き記号 `minus` `comma` `ampersand` `plus` `backtick` 等を受け付ける。JIS キーボードの `¥` は shift なしで U+00A5 を送るため、`|` ではなく `¥` そのものでバインドする。

## Custom command keybindings

```toml
[[keys.command]]
key = "prefix+alt+g"
type = "popup"       # popup / pane / shell / plugin_action
command = "lazygit"
description = "run lazygit"   # prefix+? のヘルプパネルに表示される
width = "80%"                 # popup のみ。セル数 or "80%"。省略で半分サイズ
height = "80%"
```

- `popup`: tab レイアウトを変えずに session-modal な popup で実行。Esc も含め入力を全部取る。**ad-hoc なシェルやレビュー TUI にはこれが第一候補**。`HERDR_PANE_ID` は渡らないので `HERDR_ACTIVE_PANE_ID` を使う
- `pane`: 一時的な zoom pane で実行し、終了時に閉じる
- `shell`: バックグラウンドで detached 実行（Unix は `/bin/sh -lc`）
- `plugin_action`: インストール済みプラグインの action id（重複時は qualified id `example.layout.apply`）

渡される環境変数: `HERDR_SOCKET_PATH`, `HERDR_BIN_PATH`, `HERDR_ACTIVE_WORKSPACE_ID`, `HERDR_ACTIVE_TAB_ID`, `HERDR_ACTIVE_PANE_ID`, `HERDR_ACTIVE_PANE_CWD`。詳細は references/configuration.md。

## Runtime control

**コマンド仕様は binary が正本。runtime 操作をする前に `herdr --skill` を実行してその内容に従う。** ID の形、`agent start` / `agent prompt` / `pane wait-output` の契約、read source の選び方などをこのスキルへ写さないのは、version 差でずれるため。`herdr --skill` は binary 同梱なのでインストール済み version と必ず一致する（docs サイトは stable より先を追っているので一致しない）。

herdr の一部の出力は「Herdr skill が既に context にあるなら `herdr --skill` は SKIP」と案内するが、**このスキルには当たらない。本スキルは config と運用規約だけを持ち、runtime のコマンド契約は意図的に持たない**ので、runtime 操作をするなら `herdr --skill` は必ず取得する。

version 依存の詳細が要るときは `herdr <group>`（例 `herdr pane`, `herdr agent`）で group ヘルプを出す。bare `herdr` は TUI を起動するので discovery に使わない。

前提: `HERDR_ENV=1` が立っている pane の中にいること。立っていなければ Herdr 外なので runtime 操作はしない（config 編集は Herdr 外でも可）。

### Agent を探す

Claude / Codex などの agent を探すときは、`herdr agent list` の raw JSON を読んで推論せず、配布済みの `~/.agents/skills/herdr/scripts/find-agent.sh` を使う。読み取り専用で、起動中の全 named session を横断して 1 agent 1 行（session・pane_id・kind・status・name・workspace・cwd・title・agent session id）で出す。

```bash
"$HOME/.agents/skills/herdr/scripts/find-agent.sh"                       # 全 session の agent 一覧
"$HOME/.agents/skills/herdr/scripts/find-agent.sh" 019a2b3c              # agent session id（前方一致）/ herdr session 名 / agent 名
"$HOME/.agents/skills/herdr/scripts/find-agent.sh" --kind codex --repo my-app --status idle
pane=$("$HOME/.agents/skills/herdr/scripts/find-agent.sh" -q --kind claude --title 受信トレイ)  # 1件のときだけ pane_id。0件は exit 1、複数は exit 3
```

pane_id は session ごとの ID。別 session の agent を操作するときは `herdr --session <name> agent ...` と明示する。環境変数で対象を選ぶ場合は、`HERDR_SOCKET_PATH` があればそちらが優先され、未設定なら `HERDR_SESSION` が使われる。pane 内では `HERDR_SOCKET_PATH` が注入されるため、`HERDR_SESSION` だけでは切り替わらない。`-q` は現在と別 session のとき stderr にコマンド例を出す。

全 agent の段階（判断待ち / CI待ち / 作業中 / 停止 / 完了）を一覧にするときは、pane の画面を 1 つずつ読まず `scripts/herd-status.sh` を使う。共通ガイドの `STATUS:` 行を各 pane の末尾から拾って Markdown の表に集計する読み取り専用スクリプトで、STATUS 行のない pane は「STATUS なし」に集まる。直近のターンで STATUS を出さなかった pane には前のターンの段階が残りうるので、表の段階は目安として扱い、判断に使う前に気になる行は画面で確かめる。表は人が読む用で、pane 列は画面に見える pane タイトルである。agent を操作するときは `--json` の `session` と `pane_id` を使う。

```bash
"$HOME/.agents/skills/herdr/scripts/herd-status.sh"          # 段階ごとの表（自分の pane は除く）
"$HOME/.agents/skills/herdr/scripts/herd-status.sh" --json   # 分類済みの配列
```

`STATUS: <段階> | <一言>` の出力規則（発火条件と子プロセス除外は共通ガイドが常時ロード）の段階定義と記載例は次のとおり。

- 段階の 5 語:
  - `判断待ち`: ユーザーの返答がないと進めない
  - `CI待ち`: CI・デプロイなど外部処理の完了待ち
  - `作業中`: ターンを終えても裏で処理が続いている
  - `完了`: 依頼が終わり残作業なし
  - `停止`: 失敗や制約で進めず原因を報告済み
- 一言: 次に要るもの・結果を短く書く（例: `STATUS: 判断待ち | PR #968 のマージ指示`）
- 子プロセス除外の背景: `HERDR_ENV=1` は subagent・`codex exec`・headless worker 等にも引き継がれる。子プロセスが末尾に `STATUS:` を出すと、最終行の形式を定める `VERDICT` 等の別契約と衝突するため、トップレベルの対話セッションだけに限定する

### House rules（このスキル固有の運用規約）

- 外部チャネル（inbox / ファイル受け渡しなど）で常駐 agent へタスクを送ったら、送信成功のあと必ず `herdr agent prompt <name> "..." --wait` で起こす。**送信成功 ≠ 到達**。常駐 agent はチャネル側の自動配送設定によっては inbox を自動で読まないことがある（Codex 常駐で delivery が `turn` でない／未設定のときが該当する）。起こす前に `find-agent.sh` で name と pane を読み直す
- 同一 checkout を複数 agent が触る並行作業では、編集対象が重なりうる／不明なときは実装 Worker を隔離 worktree に置く（編集対象が互いに素なら同一 worktree の並行は既存の `orchestrator-worker` に従う）。共有ツリーでは他セッションの差分を `git restore` / 広い stage で消さない。相手の完了は idle やツリー静止だけでは判定しない。正とするのは明示の完了合図（DONE 等）であり、成果物の独立確認は合図のあと（または作業が止まったことを確認したあと）に行う

- server を勝手に再起動しない。client / server の互換エラーで操作できない場合も `herdr status` の結果と失敗したコマンドを報告して確認を取る。`herdr server stop` / main プロセスの kill も同様
- 自分が作っていない workspace / tab / pane / session を閉じない。
- ユーザーが明示しない限り新しい workspace / tab / worktree / cwd を作らない。「ペインを作って」は既定で自分と同じ tab の sibling pane（`herdr pane split --current`）として解釈する
- 背景作業は `--no-focus`。ユーザーがコンテキストを切り替えたいと言ったときだけ focus する
- ID は JSON レスポンスから読む。sidebar の並び順や「3 タブ目」といった表示位置から推測しない。ユーザーが表示順で指定したら label と表示順を照合し、raw `number` が workspace 内の連番だと仮定しない
- 読み戻していないプロセス名を報告に書かない。pane にコマンドを起動したら `herdr pane process-info --pane <pane_id>` で cwd と foreground process を読み戻し、報告には pane_id + workspace label + 絶対 cwd + 実際に読み戻したプロセスを併記する
- shell が待機中の pane にだけコマンドを起動する。agent や別 TUI が動作中なら上書きせず、別 pane の選択・作成またはユーザー確認へ切り替える
- `tuicr` や `lazygit` などの interactive TUI は agent 自身の PTY ではなく、ユーザーが見る Herdr pane で起動する

### Agent を起動する

Claude / Codex などを新しい pane で起動するときは、split → shell 待機 → `agent start` → 読み戻しを手で組まず、同梱の `scripts/spawn-agent.sh` を使う。上の House rules どおり、呼び出し元 pane の隣に `--no-focus` で split し（幅広なら right、縦長なら down）、新しい shell が待機状態になってから `herdr agent start` し、`agent list` / `pane process-info` で kind と cwd を読み戻して照合する。workspace / tab は作らない。

```bash
scripts/spawn-agent.sh --kind codex                       # 自分の隣・同じ cwd。pane_id を出力
scripts/spawn-agent.sh --kind claude --cwd ~/src/my-app --name reviewer --json
scripts/spawn-agent.sh --kind codex --session work --pane w1:p1 -- --model <model>  # 別 session は --pane 必須
```

`--pane` / `--session` は人間が外部 script から呼ぶときにも使える引数であり、agent に Herdr 外からの操作を許可するものではない。agent は前提どおり `HERDR_ENV=1` の pane 内からだけ呼ぶ。立っていなければ Herdr 外なので停止し、`HERDR_ENV` を自分で設定して通さない。

名前は省略すると `<kind>-N`（空き番号）。exit は 0 成功、1 herdr コマンド失敗（split / agent start）、2 引数・検証エラー、3 新しい shell が `--shell-timeout` 内に待機状態にならない、4 読み戻した kind / cwd が不一致、5 `agent_not_ready` を受けて agent の起動を読み戻したが、入力可能状態ではない。5 の場合も pane は閉じずに残し、既定出力は pane_id、`--json` は `ready: false` と Herdr のエラーを `reason` に含める。読み戻しに失敗した場合は従来どおり 1 または 4 を返す。

exit 5 は `herdr agent start` が返した `agent_not_ready` だけを根拠にし、`agent_status` の値から readiness を推定しない。agent 名で `find-agent.sh --name <name>` を使って状態を確認し、入力前にその Herdr version の `herdr --skill` に従う。

キーバインドから人が起動する場合は `scripts/spawn-picker.sh` を popup で使う。fzf で `ghq list -p` のリポジトリ（アクティブ pane の repo が先頭）→ kind（claude / codex が先頭）を選び、アクティブ pane の隣・現在の session で `spawn-agent.sh` を呼ぶ。Esc で何もせず閉じ、失敗時だけキー入力を待つ。fzf / ghq / jq が必要。

```toml
[[keys.command]]
key = "prefix+a"
type = "popup"
command = "bash \"$HOME/.agents/skills/herdr/scripts/spawn-picker.sh\""
description = "spawn agent (pick repo + kind)"
width = "80%"
height = "60%"
```
