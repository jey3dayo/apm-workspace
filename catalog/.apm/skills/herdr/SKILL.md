---
name: herdr
description: >-
  Edit ~/.config/herdr/config.toml (keys, theme, sidebar, notifications, worktrees)
  and fix `herdr config check` / startup warnings; inspect or drive live Herdr
  workspaces, panes and agents via the CLI; spawn Claude/Codex in a new pane
  (scripts/spawn-agent.sh).
---

# Herdr Configuration and Runtime Control

herdr は tmux 風 prefix モードを持つ agent runtime。**設定編集は本スキルが正本、runtime 操作のコマンド仕様は binary 同梱の `herdr --skill` が正本。**

## Key facts

- 設定ファイル: `~/.config/herdr/config.toml`（`HERDR_CONFIG_PATH` で上書き可）。全デフォルト出力: `herdr --default-config`（docs より優先）
- 検証・反映: `herdr config check`（正常時 `config: ok`、`HERDR_CONFIG_PATH=<候補>` で本番非破壊検証可）→ `herdr server reload-config`（startup-only 項目のみ再起動必要）。不正値は安全なデフォルトへ fallback し `~/.config/herdr/herdr-server.log` に warning が出る
- version / 更新 / キー初期化: `herdr --version` / `herdr update`（stable 最新は `curl -fsSL https://herdr.dev/llms.txt` の `Current stable release:` 行）/ `herdr config reset-keys`
- client / server 分属: theme・sidebar レイアウト・copy・keybindings は **client**、pane defaults・worktrees・integrations・custom command は **server**

## Configuration workflow

1. 既存 `~/.config/herdr/config.toml` を先に読み、コメントの設計判断（prefix、Ghostty 互換、JIS の `¥` 等）を維持する
2. 項目確認は [references/configuration.md](references/configuration.md)（stable 0.9.1 基準）。未掲載・疑問点は `herdr --version` と `curl -fsSL https://herdr.dev/llms.txt` → 機械可読 config-reference JSON を `jq` でキー指定取得（コマンド形は references 冒頭）。構造解説が必要時のみ https://herdr.dev/docs/configuration/ を読む。未知キー拒否時は回避策を書かず `herdr update` を確認する
3. 既存セクション順とコメントを維持して最小編集（新規作成時も `--default-config` を丸写ししない）
4. `herdr config check` → `herdr server reload-config` → `herdr-server.log` 末尾に新規 config warning が無いことを確認

## Keybinding safety rules

- prefix-first 原則: 意図的な直接バインド以外は `prefix+` 必須（プレーン印字キー単独は禁止）。直接バインドは `ctrl+alt` 系推奨、prefix バインドと配列併記可（`["prefix+n", "ctrl+alt+]"]`）
- 例外: `navigate_workspace_*` / `navigate_pane_*` は navigate-mode 専用でプレーンキー可（`prefix+`, `esc`, `enter`, `tab`, `shift+tab`, `left`, `right`, 無修飾 `1`–`9` 不可）
- インデックス指定は `prefix+1..9`（legacy `[keys.indexed]` 不使用）、解除は `""`。既存デフォルトを上書きするときは元アクションの退避を検討する。copy mode でも設定 prefix が効くため `ctrl+b` を page-up に使うなら別 prefix にする
- 記法: `ctrl+a` / `shift+n` / `alt+1` / `cmd+k`、特殊キー・名前付き記号対応。JIS の `¥` は `|` でなく `¥`（U+00A5）で指定する

## Custom command keybindings

```toml
[[keys.command]]
key = "prefix+alt+g"
type = "popup"       # popup / pane / shell / plugin_action
command = "lazygit"
description = "run lazygit"
width = "80%"        # popup のみ（省略で半分）
height = "80%"
```

- `popup`: tab レイアウトを変えない session-modal popup（ad-hoc シェルやレビュー TUI の第一候補。`HERDR_PANE_ID` は渡らないので `HERDR_ACTIVE_PANE_ID` を使う）
- `pane`: 一時 zoom pane（終了時クローズ） / `shell`: バックグラウンド detached（`/bin/sh -lc`） / `plugin_action`: プラグイン action id（重複時は qualified id）
- 渡される環境変数: `HERDR_SOCKET_PATH`, `HERDR_BIN_PATH`, `HERDR_ACTIVE_WORKSPACE_ID`, `HERDR_ACTIVE_TAB_ID`, `HERDR_ACTIVE_PANE_ID`, `HERDR_ACTIVE_PANE_CWD`（詳細 references/configuration.md）

## Runtime control

**runtime 操作前に必ず `herdr --skill` を実行してその内容に従う**（version 差防止のため本スキルは runtime コマンド契約を持たない。herdr が「skill が context にあれば SKIP」と出しても本スキルには当てはまらない）。group ヘルプは `herdr <group>`（bare `herdr` は TUI 起動のため不可）。前提: `HERDR_ENV=1` の pane 内でのみ実行（Herdr 外では runtime 操作しない）。

### Agent を探す・段階を集計する

raw JSON 推論せず同梱スクリプトを使う（読み取り専用）:

```bash
"$HOME/.agents/skills/herdr/scripts/find-agent.sh"                       # 全 session 横断一覧
"$HOME/.agents/skills/herdr/scripts/find-agent.sh" --kind codex --repo my-app --status idle
pane=$("$HOME/.agents/skills/herdr/scripts/find-agent.sh" -q --kind claude --title 受信トレイ)  # 1件のみ pane_id（0件 exit 1、複数 exit 3）
"$HOME/.agents/skills/herdr/scripts/herd-status.sh"                      # STATUS 行の段階別表（自 pane 除外）
"$HOME/.agents/skills/herdr/scripts/herd-status.sh" --json               # 操作用 JSON（session / pane_id を使用）
```

`pane_id` は session 固有。別 session 操作時は `herdr --session <name> agent ...` を明示する（pane 内では `HERDR_SOCKET_PATH` が `HERDR_SESSION` より優先）。`herd-status.sh` は前ターンの `STATUS:` が残り得るため、判断前に気になる行は画面で確認する。

`STATUS: <段階> | <一言>` の出力規則（発火条件と子プロセス除外は共通ガイドが常時ロード）の段階定義と記載例:

- 段階の 5 語: `判断待ち`（ユーザー返答待ち）/ `CI待ち`（CI・デプロイ等外部処理待ち）/ `作業中`（ターン後も裏で処理継続）/ `完了`（残作業なし）/ `停止`（失敗・制約で停止、原因報告済み）
- 一言: 次に要るもの・結果を短く書く（例: `STATUS: 判断待ち | PR #968 のマージ指示`）
- 子プロセス除外の背景: `HERDR_ENV=1` は subagent・`codex exec`・headless worker 等にも引き継がれ、末尾 `STATUS:` が `VERDICT` 等の別契約と衝突するため、トップレベル対話セッション限定とする

### House rules

- 外部チャネル（inbox 等）で常駐 agent へ送ったら、必ず `find-agent.sh` で name/pane を読み直したうえで `herdr agent prompt <name> "..." --wait` で起こす（**送信成功 ≠ 到達**。delivery 未設定の Codex 常駐等は自動で読まない）
- 同一 checkout の並行作業は共通ガイド・`orchestrator-worker` に従う（重なりうる／不明なら隔離 worktree、共有ツリーで他セッション差分を消さない、完了は idle でなく明示の完了合図 `DONE` 等を正とし独立確認はそのあと）
- server を勝手に再起動・stop・kill しない（互換エラー時も `herdr status` と失敗コマンドを報告して確認）
- 自分が作っていない workspace / tab / pane / session を閉じない。ユーザー明示なしに新しい workspace / tab / worktree / cwd を作らない（「ペインを作って」は同 tab の `herdr pane split --current`）
- 背景作業は `--no-focus`。ID は JSON レスポンスから読む（表示位置から推測しない）
- shell 待機中の pane にだけコマンド起動する（agent / TUI 動作中は上書きしない）。起動後は `herdr pane process-info --pane <pane_id>` で読み戻し、報告には `pane_id` + workspace label + 絶対 cwd + 実プロセスを併記する
- `tuicr` / `lazygit` 等の interactive TUI は agent の PTY でなくユーザーが見える Herdr pane で起動する

### Agent を起動する

新規 pane での起動は同梱の `scripts/spawn-agent.sh` を使う（`--no-focus` split → shell 待機 → `agent start` → `agent list` / `process-info` 読み戻し照合。`HERDR_ENV=1` の pane 内からのみ実行、自分で `HERDR_ENV` を捏造しない）:

```bash
scripts/spawn-agent.sh --kind codex
scripts/spawn-agent.sh --kind claude --cwd ~/src/my-app --name reviewer --json
scripts/spawn-agent.sh --kind codex --session work --pane w1:p1 -- --model <model>
```

名前省略時は `<kind>-N`。exit code: `0` 成功、`1` herdr 失敗、`2` 引数/検証エラー、`3` shell 待機 timeout、`4` 読み戻し不一致、`5` `herdr agent start` が `agent_not_ready` を返し入力未準備（pane は閉じず、`--json` は `ready: false` と `reason` を返す。`agent_status` から readiness を推定せず `find-agent.sh --name <name>` と `herdr --skill` に従う）。

キーバインドからの手動起動は `scripts/spawn-picker.sh`（popup、`fzf` / `ghq` / `jq` 必須、`command = "bash \"$HOME/.agents/skills/herdr/scripts/spawn-picker.sh\""`）。
