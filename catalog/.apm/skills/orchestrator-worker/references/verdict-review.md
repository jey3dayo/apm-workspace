# Verdict Review の起動と受理

`orchestrator-worker`「Reviewer の tier」から参照される verdict review（`codex exec -s read-only`）の起動コマンド、フラグ契約、受理条件の詳細。モデル ID と effort の既定値は [MODELS.md](MODELS.md) を参照。

## 起動コマンド

起動と受理確認の機械的な部分は `scripts/verdict-review.py` が担う。起動フラグの一覧は同スクリプトを唯一の置き場とし、ここには列挙しない。対象 repo を `-C` で渡す新規セッションで、`prepare` → `run` → `check` の順に実行する。

```sh
python3 catalog/.apm/skills/orchestrator-worker/scripts/verdict-review.py prepare \
  --repo <対象 repo> --base <base ref> --prompt-draft <prompt 素案> \
  --manifest <manifest JSON> --prompt <prompt ファイル> --log <ログ>
python3 catalog/.apm/skills/orchestrator-worker/scripts/verdict-review.py run --manifest <manifest JSON>
python3 catalog/.apm/skills/orchestrator-worker/scripts/verdict-review.py check \
  --manifest <manifest JSON> --log <ログ> [--independent]
```

- `prepare` は diff を `tmp/review/` へ固定し、`HEAD` の SHA・diff の sha256・開始時の `git status` と未追跡一覧を manifest に記録して、固定値入りの prompt を出力する
- `run` は `codex --version` と `codex --disable hooks --disable plugins --disable apps features list`（3 つとも false）を確認し、`codex --version` と起動引数をログへ残してから起動する。version が想定と違う場合や false でない場合は起動を拒否する
- `check` は受理条件のうち機械確認できるものを確認し、`verdict-review: ACCEPT` / `verdict-review: ADVISORY: <理由>` / `verdict-review: REJECT: <理由>` のいずれか 1 行だけを標準出力へ出す。独立性は機械確認できないため、起動側が `--independent` で申告しない限り `ACCEPT` にしない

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

起動と受理確認の機械的な部分（起動境界の記録と、対象一致・正常終了の確認）は `scripts/verdict-review.py` の `run` と `check` が担う。受理条件の定義は同スクリプトへの移行で変えない。

境界の再検証は、sandbox・迂回経路に影響する起動設定を変えた場合、または書き込み成功・無効化経路の実行など境界異常の具体的証拠がある場合だけ保留して実施する（version 更新やログ形式変更だけでは再計測不要）。境界診断には `scripts/measure-readonly-sandbox.py` を使える。
