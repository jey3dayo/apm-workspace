---
name: herdr
description: >-
  Edit ~/.config/herdr/config.toml (keys, theme, sidebar, notifications, worktrees)
  and fix `herdr config check` / startup warnings; inspect or drive live Herdr
  workspaces, panes and agents via the CLI; spawn Claude/Codex in a new pane
  (scripts/spawn-agent.sh).
---

# Herdr Configuration and Runtime Control

herdr は tmux 風 prefix モードを持つ agent runtime。設定編集は本スキル正本、runtime コマンド仕様は binary 同梱の `herdr --skill` が正本。

## Key facts

- 設定: `~/.config/herdr/config.toml`（`HERDR_CONFIG_PATH` 上書き可）。デフォルト全出力: `herdr --default-config`（docs より優先）
- 検証・反映: `herdr config check`（正常時 `config: ok`、`HERDR_CONFIG_PATH=<候補>` で非破壊検証可）→ `herdr server reload-config`（startup-only のみ再起動要）。不正値は fallback し `~/.config/herdr/herdr-server.log` に warning
- 更新・初期化: `herdr --version` / `herdr update`（stable 最新: `curl -fsSL https://herdr.dev/llms.txt` の `Current stable release:`）/ `herdr config reset-keys`
- client / server 分属: theme・sidebar・copy・keybindings は client、pane defaults・worktrees・integrations・custom command は server

## Configuration workflow

1. 既存 `config.toml` を読み、コメントの設計判断（prefix、Ghostty 互換、JIS の `¥` 等）を維持
2. 項目は [references/configuration.md](references/configuration.md)（stable 0.9.1 基準）で確認。未掲載は `herdr --version` + `curl -fsSL https://herdr.dev/llms.txt` → config-reference JSON を `jq` でキー指定取得（構造解説のみ https://herdr.dev/docs/configuration/）。未知キー拒否時は回避策を書かず `herdr update` 確認
3. セクション順とコメントを維持して最小編集（新規時も `--default-config` 丸写し禁止）
4. `herdr config check` → `herdr server reload-config` → `herdr-server.log` 末尾に新規 warning なし確認

## Keybinding safety rules

- prefix-first: 意図的な直接バインド以外は `prefix+` 必須（プレーン印字キー単独禁止）。直接バインドは `ctrl+alt` 系推奨、配列併記可（`["prefix+n", "ctrl+alt+]"]`）
- 例外: `navigate_workspace_*` / `navigate_pane_*` は navigate-mode 専用でプレーンキー可（`prefix+`, `esc`, `enter`, `tab`, `shift+tab`, `left`, `right`, 無修飾 `1`–`9` 不可）
- インデックス指定は `prefix+1..9`（legacy `[keys.indexed]` 不使用）、解除は `""`。既存デフォルト上書き時は元アクション退避を検討。copy mode でも設定 prefix が効く（`ctrl+b` を page-up に使うなら別 prefix）
- 記法: `ctrl+a` / `shift+n` / `alt+1` / `cmd+k`。JIS の `¥` は `|` でなく `¥`（U+00A5）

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

- `popup`: tab レイアウト非変更の session-modal（ad-hoc シェル/レビュー TUI 第一候補。`HERDR_PANE_ID` は渡らないため `HERDR_ACTIVE_PANE_ID` を使用） / `pane`: 一時 zoom pane / `shell`: detached（`/bin/sh -lc`） / `plugin_action`: プラグイン action id（重複時は qualified id）
- 渡される env: `HERDR_SOCKET_PATH`, `HERDR_BIN_PATH`, `HERDR_ACTIVE_WORKSPACE_ID`, `HERDR_ACTIVE_TAB_ID`, `HERDR_ACTIVE_PANE_ID`, `HERDR_ACTIVE_PANE_CWD`（詳細 `references/configuration.md`）

## Runtime control

runtime 操作前に必ず `herdr --skill` を実行して従う（herdr の「skill が context にあれば SKIP」は本スキルに非該当）。group ヘルプは `herdr <group>`（bare `herdr` は TUI 起動のため不可）。`HERDR_ENV=1` の pane 内でのみ実行。

### Agent 検索・段階集計

```bash
"$HOME/.agents/skills/herdr/scripts/find-agent.sh"                       # 全 session 横断一覧
"$HOME/.agents/skills/herdr/scripts/find-agent.sh" --kind codex --repo my-app --status idle
pane=$("$HOME/.agents/skills/herdr/scripts/find-agent.sh" -q --kind claude --title 受信トレイ)  # 0件 exit 1、複数 exit 3
"$HOME/.agents/skills/herdr/scripts/herd-status.sh"                      # STATUS 段階別表（自 pane 除外）
"$HOME/.agents/skills/herdr/scripts/herd-status.sh" --json               # 操作用 JSON（session / pane_id）
```

`pane_id` は session 固有。別 session 操作は `herdr --session <name> agent ...` を明示（pane 内では `HERDR_SOCKET_PATH` が `HERDR_SESSION` より優先）。`herd-status.sh` は前ターンの `STATUS:` が残り得るため要確認行は画面で確認する。

`STATUS: <段階> | <一言>`（発火条件・子プロセス除外は共通ガイド常時ロード）の段階 5 語: `判断待ち`（返答待ち）/ `CI待ち`（CI・デプロイ等外部待ち）/ `作業中`（裏処理継続）/ `完了`（残作業なし）/ `停止`（失敗・制約停止、原因報告済み）。例: `STATUS: 判断待ち | PR #968 のマージ指示`。`HERDR_ENV=1` が子へ継承され `VERDICT` 等と衝突するため、トップレベル対話セッション限定。

### House rules

- 外部チャネル（inbox 等）送信後は必ず `find-agent.sh` で name/pane を読み直し `herdr agent prompt <name> "..." --wait` で起こす（送信成功 ≠ 到達）
- 同一 checkout 並行作業は共通ガイド・`orchestrator-worker` 準拠（重なり得る・不明なら隔離 worktree、共有ツリーで他セッション差分を消さない、完了は idle でなく明示合図 `DONE` 等が正）
- server を勝手に再起動・stop・kill しない（互換エラー時も `herdr status` と失敗コマンドを報告して確認）
- 自作以外の workspace / tab / pane / session を閉じない。明示なしに新 workspace / tab / worktree / cwd を作らない（「ペインを作って」は `herdr pane split --current`）
- 背景作業は `--no-focus`。ID は JSON レスポンスから読む
- shell 待機中の pane のみに起動し、起動後は `herdr pane process-info --pane <pane_id>` で読み戻して `pane_id` + workspace label + 絶対 cwd + 実プロセスを報告
- `tuicr` / `lazygit` 等の interactive TUI はユーザーが見える Herdr pane で起動

### Agent 起動

新規 pane 起動は同梱 `scripts/spawn-agent.sh` を使う（`HERDR_ENV=1` pane 内限定、`HERDR_ENV` 捏造禁止）:

```bash
scripts/spawn-agent.sh --kind codex
scripts/spawn-agent.sh --kind claude --cwd ~/src/my-app --name reviewer --json
scripts/spawn-agent.sh --kind codex --session work --pane w1:p1 -- --model <model>
```

名前省略時は `<kind>-N`。exit code: `0` 成功、`1` herdr 失敗、`2` 引数/検証エラー、`3` shell 待機 timeout、`4` 読み戻し不一致、`5` `agent_not_ready`（pane を閉じず `--json` が `ready: false` + `reason` を返す。`agent_status` で推定せず `find-agent.sh --name <name>` と `herdr --skill` に従う）。手動起動 popup は `scripts/spawn-picker.sh`（`fzf`/`ghq`/`jq` 必須、`command = "bash \"$HOME/.agents/skills/herdr/scripts/spawn-picker.sh\""`）。
