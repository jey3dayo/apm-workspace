# Herdr config.toml リファレンス

全キーの型・デフォルト・許容値は **binary の `herdr --default-config` と機械可読 JSON が正本**。手元 binary が stable より古いことがあるため、編集後は必ず `HERDR_CONFIG_PATH=<候補> herdr config check` を通す。

```bash
herdr --version
V=$(curl -fsSL https://herdr.dev/llms.txt | awk '/Current stable release:/{print $NF}')
curl -fsSL "https://raw.githubusercontent.com/herdrdev/herdr/v$V/docs/next/website/src/data/config-reference.json" \
  | jq --arg key 'ui.sidebar_width' '.sections[].keys[] | select(.key == $key)'
```

セクション一覧は `jq -r '.sections[] | "\(.title) (\(.keys|length))"'`、前方一致は `select(.key|startswith("theme.custom"))`。

## セクション別の要点とハマりどころ

- `[terminal]`: `default_shell`・`shell_mode`（`auto`/`login`/`non_login`）・`new_cwd`（`follow`/`home`/`current`/固定パス、CLI `--cwd` 優先）・`kitty_graphics = true`（正本。legacy `[experimental] kitty_graphics` より優先。変更は server 再起動か client 再 attach 要）。
- `[worktrees]` / `[remote]` / `[update]`: `worktrees.directory`（既定 `~/.herdr/worktrees`）、`remote.manage_ssh_config = true`（Linux/macOS は OpenSSH control socket 再利用）、`update.channel`（`stable`/`preview`、Homebrew/mise/Nix 経由は無視）。
- `[keys]`: `navigate_workspace_*` / `navigate_pane_*` は navigate-mode 専用（プレーンキー可・`prefix+` 不可、同キー衝突時は navigate 側優先）。`resize_pane_*` は resize mode なしの直接リサイズ用。legacy `[keys.indexed]` は新規 config で使わない。
- `[[keys.command]]`: `popup`（`HERDR_PANE_ID` は渡らないので `HERDR_ACTIVE_PANE_ID` を使う、`command = "exec \"${SHELL:-sh}\""` で ad-hoc 端末）/ `pane` / `shell` / `plugin_action`。渡る環境変数: `HERDR_SOCKET_PATH`, `HERDR_BIN_PATH`, `HERDR_ACTIVE_{WORKSPACE,TAB,PANE}_ID`, `HERDR_ACTIVE_PANE_CWD`。
- `[theme]`: 適用順は組み込みテーマ → `[theme.custom]` → `auto_switch = true` 時のみ `[theme.custom.light|dark]`。`terminal` はホスト端末 ANSI パレット追従。
- `[ui]`:
  - `window_title` は **server 側レンダリング**（`{hostname}`, `{workspace}`, `{tab}`, `{pane}`, `{terminal_title}`、`""` で外側端末タイトル非変更）。
  - `tab_bar_right`（`zoom`/`hostname`/`datetime`/`text`/`command`）も server 側解決。`datetime` は `%z`/`%s` 拒否、`command` は最終行のみ採用・ESC 除去・失敗でクリア。
  - `[ui.sidebar.agents]` / `[ui.sidebar.spaces]`: `rows_by_agent` は canonical agent ID（case-sensitive）で `rows` を**置換**。トークンは `{ token, fg, bold, dim, rules }` で条件付きスタイル可（`equals`/`contains`/`starts_with`/`gt`/`lt`、最大 16 rules）。`$name` は `herdr pane|workspace report-metadata` で投入。展開デスクトップ sidebar のみ有効。
- `[ui.toast]` / `[ui.sound]`: `delivery` は `off` | `herdr` | `terminal`（SSH 越し有用）| `system`（macOS は `terminal-notifier` → `osascript`）。アクティブタブ通知は抑制。`[ui.sound.agents]` の canonical id は実行ファイル名と異なるものあり（`open_code`, `github_copilot`）。音は mp3 のみ、`HERDR_DISABLE_SOUND` で強制無効。
- `[session]` / `[experimental]`: `resume_agents_on_restore = true` は official integration 導入済み agent のみ復元（`herdr integration install|status`）。日本語入力では `reveal_hidden_cursor_for_cjk_ime` + `cjk_ime_agents` と `switch_ascii_input_source_in_prefix` が重要。

## 環境変数・ローカル上書き・ログ

- 環境変数: `HERDR_CONFIG_PATH` / `HERDR_SESSION` / `HERDR_SOCKET_PATH` / `HERDR_PROCESS_DETECTION`（Linux: `native`|`child-groups`）/ `HERDR_AGENT`（wrapper 越し明示）/ `HERDR_LOG` / `HERDR_DISABLE_SOUND`。pane 内注入: `HERDR_ENV=1`, `HERDR_{WORKSPACE,TAB,PANE}_ID`, `HERDR_BIN_PATH`, `HERDR_SOCKET_PATH`。
- agent detection ローカル上書き: `~/.config/herdr/agent-detection/<agent>.toml` が最優先（`herdr server reload-agent-manifests`、`herdr agent explain <target>`）。
- ログ: `~/.config/herdr/herdr{,-client,-server}.log`（config warning は server log）。
