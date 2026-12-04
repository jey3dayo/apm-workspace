---
name: terminal-browser
description: >-
  `terminal-browser` CLI でターミナルペイン内に実ブラウザを開き、ページや自作 HTML を
  会話の隣に表示・操作する。「ペインでページを見せて」「作った HTML を隣に開いて」
  「terminal-browser のタブを操作して」「リモートの localhost をプレビューして」で使う。
  ヘッドレス自動化・スクレイピングは `browser-harness`、通常の Chrome 操作は
  `claude-in-chrome` を使い、本スキルは使わない。
---

# terminal-browser

`terminal-browser open <url|path>` でターミナルペイン内に実 Chromium を開く（ローカル HTML パスも可）。正確な仕様は `terminal-browser --help` / `terminal-browser action --help` が正本。

## 使い分け

- 隣に見せる: `terminal-browser open --split right <url>`（`down`/`left`/`up` 可）。`--split` なしは現在ペインを乗っ取るためエージェント起動では必ず付ける
- タブ確認・自動操作: `terminal-browser ls`（`browser key` / `tab id` 取得）→ `terminal-browser action -- <cmd>`（agent-browser 互換: `snapshot` / `click @e14` / `fill @e3 "text"` / `eval "expr"` 等）
- リモート localhost プレビュー: `terminal-browser open --ssh <user@host> <url>`（ローカル描画・ネットワークのみリモート経由。リモート側直接導入は全フレーム転送になり非推奨）
- ターミナルアプリ化: `--app-mode`（`--preload` / `--main-script` 併用。例: `zenbu-labs/terminal-code`）

## 注意・検証への組込み

- kitty graphics protocol 対応ターミナル必須（ghostty / kitty / cmux / VSCode 等。Terminal.app・Windows 不可）
- `action` が別 Chrome を叩く場合は `terminal-browser ls` で selector を確認し `--browser <key> --tab <id>` を明示
- Herdr / 非 macOS Ghostty では split が壊れることがあるため専用タブで開く
- Codex sandbox 内は pane 検出がブロックされるため escalated permissions で実行
- ユーザーが一緒に見たいと頼んだときはスクショで終えず `--split right` で開く。頼まれていない自己確認は `action -- snapshot` / `eval` で行いペインを作らない
