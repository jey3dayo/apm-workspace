# Verdict Review の起動と受理

`orchestrator-worker`「Reviewer の tier」から参照される verdict review（`codex exec -s read-only`）の起動コマンド、フラグ契約、受理条件の詳細。モデル ID と effort の既定値は [models.md](models.md) を参照。

## 起動コマンド

対象 repo を `-C` で渡し、次のフラグをすべて付けた新規セッションで起動する。

```sh
codex exec --ephemeral --ignore-user-config --ignore-rules \
  --disable hooks --disable plugins --disable apps \
  -c 'mcp_servers={}' -s read-only \
  -m <Reviewer-model-ID> -c model_reasoning_effort=<effort> \
  -C <対象 repo> --json - < <prompt ファイル> > <ログ> 2>&1
```

- `-s read-only`: shell コマンドと `apply_patch` の書き込みを repo 内外とも sandbox で拒否
- `--ignore-user-config`: `$CODEX_HOME/config.toml` の MCP・plugin・hooks・projects trust を読まない（auth は `CODEX_HOME` のまま）
- `--disable hooks` / `plugins` / `apps` と `-c 'mcp_servers={}'`: 既定で有効な拡張を止め MCP サーバを空にする
- `--ignore-rules`: sandbox 外実行を許す execpolicy の `.rules` を読まない
- `--ephemeral`: セッションを残さない
- git 管理外の対象は `--skip-git-repo-check` を追加する（未指定だと起動拒否され exit 0 のまま `turn.completed` が出ないことがあるため、成否は exit code でなくログの `turn.completed` と verdict 行で判定する）。ただし SHA・checksum 固定を満たせないため結果は advisory に留め、出荷通過根拠にしない

## Prompt と diff 配置

- prompt には固定したレビュー対象（適用元 `HEAD` の SHA、diff ファイルの絶対パス・checksum）と「その diff ファイルだけをレビューし、読んだ diff の checksum と `HEAD` SHA を報告に書くこと」「外部サービスへ書き込まないこと（ファイル sandbox は外部書き込みを制限しないため）」を明記する
- prompt・ログは対象 repo の外に置く。diff ファイルは read-only の reviewer が読めるよう対象 worktree 内の未追跡パス（例: `tmp/review/`）に置き、開始時の `git status` に含めて前後比較し、レビュー終了後に削除する

## 受理条件

次の共通 3 条件と `codex exec` 経路条件をすべて満たしたときだけ verdict として受理する。条件が欠けた結果は advisory とし、出荷工程の通過根拠にしない。

1. 独立性: 作者と別 identity・新規 session・別 context で起動している
2. 対象一致: 固定した SHA と diff checksum が prompt・reviewer 報告の両方と一致する。終了後に実 `HEAD` が固定 SHA と一致すること、diff ファイルの checksum 再計算および実ツリーから再生成した diff checksum も一致すること、`git status --short` と `git ls-files --others --exclude-standard` が開始時と一致することを確認する（未追跡ファイルを対象に含む場合は内容も固定・照合）
3. 正常終了と明示 verdict: ログに MCP・子 agent 実行がなく正常終了し、最終行に `VERDICT: APPROVE` または `VERDICT: REQUEST_CHANGES`（blocking 1 件以上なら後者）と findings が返っている
4. 起動境界の記録: 起動側が `codex --version` と起動引数をログに残し、使用中 version の公式文書・help でフラグ対応を確認する。`codex --disable hooks --disable plugins --disable apps features list` で 3 つが false であること、起動引数に全フラグが揃うことを確認する

境界の再検証は、sandbox・迂回経路に影響する起動設定を変えた場合、または書き込み成功・無効化経路の実行など境界異常の具体的証拠がある場合だけ保留して実施する（version 更新やログ形式変更だけでは再計測不要）。境界診断には `scripts/measure-readonly-sandbox.py` を使える。
