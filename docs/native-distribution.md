# APM native の配布

APM CLI は `mise.toml` で固定したバージョンを使う。通常の配布は `mise run --skip-tools native:distribute` で `main` の更新から配布後の確認まで行う。配布本体の `native:sync` は plan → backup → migrate rehearsal → migration → MCP 配布 → OpenCode → doctor / intake → retention を順に実行する。migration は正常な rehearsal がある場合だけ実 HOME へ書き込み、失敗時は退避した root を自動 rollback する。

実 HOME は 2026-11-10 に native へ切替済みで、authoring checkout は `~/src/github.com/jey3dayo/apm-workspace`（`~/.apm` は consumer 状態のみ）。Issue #68 の移行・旧 writer 退役・`native:sync` 集約は完了済み。`claude-md-design` は scoped instruction へ移行済み（#136）、`model-policy` は手動配置を継続（#137）。

テストは `mise run test:sh` が `tests/native-distribution-{design,lifecycle,lock-hashes}.bats` を実行する（`catalog/` と `manual-skills/` を fixture repo に入れて使い捨て HOME へ実 APM 配布。macOS は `sandbox-exec` で通信・fixture 外書込みを遮断、`APM_NATIVE_FIXTURE_ROOT` で配置先変更可）。

Windows の PowerShell では APM 1.0.0 の user-scope install を使い捨て HOME で確認し、`browser-harness` を含む依存がインストールされた。一方、この検証は実 HOME への配布やブラウザ操作の実行を保証しない。Windows の実 HOME では `~/.apm` が checkout の場合があり、既存ファイルとの競合やバックアップを確認せず `apm install -g` を実行しない。下記の `native:sync` は Windows 対象外のまま。

## 入口

authoring checkout で `mise run --skip-tools native:distribute` を実行する。clean な `main` を `origin/main` へ fast-forward してから `native:sync` を実行する。`--skip-tools` は mise が事前検知より先に自動インストールを始めるのを防ぐ。配布に必要なツールは事前に揃えておく（詳細は [実 HOME を切り替える手順](#実-home-を切り替える手順) B 参照）。

このタスクがまだない checkout では、初回に `git pull --ff-only origin main` で導入する。

- **排他ロック**: sync と内部 stage は HOME ごとに `<HOME>/.cache/apm-native-operation.lock` を取得する（退避対象 `.cache/apm` 外、親 symlink・hard link 拒否、異常終了含めプロセス終了で OS 解放。保持中の移動・削除禁止）。
- **事前検知**: 別の native 操作や mise のインストールロックを検知すると、保持者の PID・コマンド・経過時間を表示して停止する。mise の共有キャッシュで保持中のロックに PID の記録がなければ、保持者を `unknown` と表示して停止する。
- **backup / rehearsal 対象パス**: `~/.apm/{apm.yml,config.json,apm.lock.yaml,deployment-receipts}`、`~/.claude/{skills,agents,rules,commands,CLAUDE.md}`、`~/.codex/{AGENTS.md,rules}`、`~/.cursor/{agents,rules,AGENTS.md}`、`~/.agents/skills`、`~/AGENTS.md`、`~/.config/opencode/AGENTS.md`、`~/.gemini/config/{skills,AGENTS.md}`。

### consumer manifest の生成と pin

root `apm.yml` の `jey3dayo/apm-workspace/catalog#main` と `manual-skills#main` の 2 行を指定 commit SHA へ書き換え、同一ディレクトリ内で原子的リネームする。外部依存（SHA pin 済み・plugin 形式も subdirectory pin 済み）と MCP はそのまま通す（root `apm.yml` / `apm.lock.yaml` は非変更、`--workspace-only` は workspace の 2 package のみ残す）。sync が pin を自動前進させることはない。

### 書き込み前の安全ガード

- **既存 manifest 退避**: `<HOME>/.apm/apm.yml` に差分があれば `apm.yml.<UTC>.bak` へ保全してから置換（既存 `.bak` 非上書き）。
- **編集済み生成 root の停止**: `~/.claude/CLAUDE.md`・`~/.codex/AGENTS.md`・`~/.cursor/AGENTS.md`・`~/.gemini/config/AGENTS.md` が APM 目印を残したまま compile 後に編集されていたら停止する（APM 同一の Build ID 照合のため末尾改行のみの差は非検出）。
- **`claude-md-design.md` の検証**: 既存 `~/.claude/rules/claude-md-design.md` が、移行前管理元（`f011e52`）・指定 source SHA の生成結果・更新前 consumer lock（`scripts/lock-hashes.py` 検証済み）の SHA256 のいずれかと一致しない場合（または指定 SHA が読めない場合・リンクの場合）は停止する。
- **symlink / hard link 遮断**: HOME 外を指す symlink・壊れたリンク・通常ファイルの hard link があれば停止する。rehearse は複製前に 5 つの root（`.agents/skills`・`.claude/skills`・`.claude/agents`・`.cursor/agents`・`.gemini/config/skills`）を `migrate` と同じ `escaping_link_line` で検査し、root 外リンクは複製内へ向け直し・欠損リンクは外して再検査してから install する。
- **ego lite 例外**: ego lite が起動ごとに `.agents/skills`・`.claude/skills`・`.gemini/config/skills` 直下へ張る `ego-browser` リンクだけは、直接の指し先が `<HOME>/.local/share/ego/` または `/Applications/ego lite.app/` 配下なら停止せず通し、退避・入れ直し時も中身コピーにせず同じリンクのまま戻す（壊れたリンクや範囲外リンクは停止。rehearsal 複製内では空ディレクトリへ向ける。[決定記録](package-decisions-packages-and-mcp.md#ego-browser-の-pin-を外しアプリの管理へ戻す2026-12-02)）。
- **`config.json` / `<HOME>/apm.yml` ガード**: `<HOME>/.apm/config.json` に `default_client`・`prefer_ssh`・`executables` 以外のキーがある、または `<HOME>/apm.yml` が存在する場合は停止する（user scope で `executables.allow` の読込先が変わるため）。

### APM 実行環境の隔離

apm は `env -i` 相当で必要最小限（`HOME`・`PATH`・ロケール・Git 設定・`APM_NON_INTERACTIVE=1`・HOME 内 `TMPDIR=.cache/apm-native-tmp`）のみ渡して起動し、`APM_CACHE_DIR` / `XDG_*` 等の汚染を防ぐ。

## 切り替えのあとの authoring checkout

ブランチと worktree の運用は [AGENTS.md](../AGENTS.md) を参照。

`scripts/apm-workspace.sh` は `APM_WORKSPACE_DIR` 未設定時、`<HOME>/.apm` に `.git`（worktree のファイル含む）か `catalog/` があればそちらを、なければこの repo root を `$WORKSPACE_DIR` に選ぶ。

## native と手動の境界

分類: **native**（APM 配布）/ **手動（レイアウト / APM 非対応）** / **APM 外の補完**（`native:sync` が別 stage で配置・保全）/ **first cut の外**（配布対象外）。手動項目のための新規同期処理は追加しない。

- **`catalog/.apm/skills`・`manual-skills/.apm/skills`**（native）: 使い捨て HOME で Claude・`~/.agents/skills` の `SKILL.md` が byte 一致を確認済み。
- **catalog エージェント定義**（native）: Claude Code・Cursor へ配布。Codex には配らない（[理由](package-decisions-distribution-and-maintenance.md#codex-の-agents-face-を-opt-out2026-09-24)）。
  例外は [Codex ネイティブ TOML の管理方針](package-decisions-distribution-and-maintenance.md#codex-ネイティブ-toml-3-本は例外として管理する2026-12-19) を参照。
- **`catalog/.apm/instructions/ai-collaboration.instructions.md`**（native）: `compile` が Codex / Cursor / Antigravity の `AGENTS.md` を生成、Claude へは rule として配布（手書き `~/.claude/CLAUDE.md` は残る）。
- **`catalog/.apm/instructions/claude-md-design.instructions.md`**（native）: `applyTo` を Claude `paths`（`~/.claude/rules/claude-md-design.md`）と Cursor `globs`（`~/.cursor/rules/claude-md-design.mdc`）へ変換。global root には入らない。
- **root `apm.yml` 外部依存**（native）: CI `dependency-install` で `apm.yml` / `apm.lock.yaml` 変更時に使い捨て HOME install を検証（配布内容と `executables.allow` 実効性は CI 外）。
- **root `apm.yml` `dependencies.mcp` / Cursor `~/.cursor/mcp.json`**（native）: migrate は `--only apm` のため配らず、後続 MCP stage（B5a: `apm install -g --only mcp`）が配布。書換前に `~/.codex/config.toml`・`~/.claude.json`・`~/.gemini/config/mcp_config.json` を `<ファイル>.pre-apm-mcp-<UTC>` へ退避する。`~/.cursor/mcp.json` も同期・stale 除去対象だが**退避しないため手編集前提にしない**（[決定記録](package-decisions-packages-and-mcp.md#cursor-user-scope-mcp-cursormcpjson)）。
- **Antigravity（`~/.gemini/config/`）**（native）: skills・`AGENTS.md`・`mcp_config.json`（事前退避あり）を配布。APM 非管理の skills は退避・入れ直しで保全。instructions / hooks / agents / commands は target 非提供（agy CLI 確認済み、IDE/App 読込元は未確認）。
- **OpenCode（`~/.config/opencode/AGENTS.md`）**（APM 外の補完）: opencode target は agent 互換問題で除外し、`native:sync` の `sync:opencode` が手書き保護つきでガイドを配置。
- **Codex agents**（APM 外の補完）: `native:sync` の `sync:codex-agents` が `catalog/codex/agents/` の explorer、fixer、checker を `~/.codex/agents/` にコピーする。配布先での編集は次回の同期で上書きされる。
- **`catalog/claude/rules/model-policy.md`**（手動・レイアウト）: APM が instruction 単位 `targets: [claude]` を使わないため `~/.claude/rules/model-policy.md` へ手動配置（下節「ルールの更新」）。
- **host-local MCP / rex / ego lite**（手動・APM 非対応）: host-local MCP は `mise bootstrap`（`setup:mcp:host`）、rex は `mise run setup:rex:host`（`bootstrap` 外）、ego lite 本体と `ego-browser` はアプリ管理（安全ガード例外）。
- **private skills / Pi（`~/AGENTS.md`） / `.apm/skills`・`optional-skills/`**（first cut の外）: private skills は consumer `~/.apm/skills/` へ配置、Pi は手動配置、workspace 専用と optional は global 配布対象外。

### ルールの更新

- **`claude-md-design`**: 管理元を PR で更新し通常の `native:sync` で配布する。配布先が lock 記録と一致すればそのまま更新され、独自編集や lock 異常で止まったときは差分を管理元へ取り込んだうえ既存ファイルを一意な `.bak` へ移して再実行する（旧経路が置いた Codex / Cursor / OpenCode の `rules/claude-md-design.md` は自動削除しない）。
- **`model-policy`**: `native:sync` は更新しないため手動更新する。(1) マージ済み SHA から `git show <SHA>:catalog/claude/rules/model-policy.md` を `tmp/` へ書き出す (2) 既存 `~/.claude/rules/model-policy.md` と `diff -u` で比較（リンク・ディレクトリは非上書き） (3) 既存を `model-policy.md.<UTC>.bak` へ保全してからコピーし `cmp` で一致確認。`.apm/instructions` への移動や他ツール root へのコピーはしない。

## 既知の問題

- **`~/.apm` が checkout のままの汚染防止**: `migrate` は `<HOME>/.apm` に `.git` か `catalog/` がある場合や repo がその中にある場合は停止する（`mise run check` は一時ディレクトリ使用のため影響なし）。
- **旧 `smoke:catalog` の孤児 receipt**: 2026-11-10 以前の `apm-catalog-smoke.*` receipt は APM 0.38+ の install が掃除するため、rehearsal は snapshot 前に同条件（記録 root が絶対パス・不在・親ディレクトリ存在）の孤児 receipt を複製から除き `retired-receipts.txt` に記録する。
- **旧経路の目印なし root**: 旧 sync が置いた目印なし `~/.claude/CLAUDE.md` 等は `compile -g --clean` が上書きしない。必要なら手動で `<名前>.<UTC>.bak` へ退避する（`migrate:roots` は 2026-11-10 に退役、旧ツールは commit `0bcce09`）。
- **`ego-browser` の orphaned package 表示**: pin 撤去後も doctor が `citrolabs/ego-lite/skills/ego-browser` を孤児表示し `apm prune` を案内することがあるが既知であり、この件で `apm prune` は実行しない（[書き込み前の安全ガード](#書き込み前の安全ガード)）。

## 実 HOME への切り替えの解き方

2026-11-09 の初回 apply 失敗（stale-file cleanup による削除と `no trustworthy local deployment baseline`、manifest 外 entry 消失）を踏まえ、`migrate` は次の設計を採る。

- **5 root 退避と空 root への install**: `~/.agents/skills`・`~/.claude/skills`・`~/.claude/agents`・`~/.cursor/agents`・`~/.gemini/config/skills` を install 前に `<root>.bak-<UTC>` へ移動（非削除。rules と compile root は移さない）。
- **`reinstate_entries` による入れ直し**: compile 後に「`.bak` にあり install 後 root にない top-level entry」を戻す（既存は非上書き、root 外 symlink は checkout 非依存のため実体コピー、ただし `ego-browser` のみリンク維持、壊れたリンクは失敗）。
- **subdirectory pin**: `browser-use/browser-harness` は repo 全体展開を避けるため subdirectory pin（`.../skills/browser-harness#<SHA>`）をそのまま通す。
- **Codex CLI 制約**: APM で Codex プラグインをネイティブ登録するには、Codex CLI 0.163.0 以上が必要（`MINIMUM_CODEX_VERSION`）。

### bin/ の許可（`executables.allow`）

root `apm.yml` の `executables.allow`（短いキー `<owner>/<repo>[/<path>]`、`bin: true` または `mcp: true`。hooks / LSP / canvas は非承認）を管理元とし、通常配布時に render が出力する（`--workspace-only` では外部承認なし）。`scripts/lib/native-manifest.sh` は `bin: true` の許可先が依存に含まれることを確認する。

- APM 0.36.1+ は新名 `executables.allow` のみ読み込み（旧名 `allowExecutables` 無視）、0.38.1+ は host 接頭辞なしの短いキーのみ一致する。内容 pin なしの型承認では警告が出るが配布は進む。
- ブロック記述時は未承認 executable が default-deny（`gated_pending_approval`）となり、該当ファイルがあれば rehearse の `lost` に出る。
- `apm install` には `--trust-bin` を固定付与する（非 TTY の rehearse と TTY の migrate の挙動差を防ぐため。許可範囲は `executables.allow` が制御）。個人環境の追加承認は `apm approve --user`（`~/.apm/config.json`）で可。

### rehearse --migrate が見ること

backup 複製内で `migrate_roots` と `reinstate_entries` を通し、allowlist（`scripts/lib/native-roots.sh` の `allowed_lost_reason`）外の消失 `lost=0` と `baseline_skips=0` を必須とする。

- **allowlist（`allowed-lost.txt`）**: 退避 root 内の `.apm-pin` / `.claude/skills/synced`（Claude 同期 cache）/ `__pycache__`・`*.pyc` / `.codex-plugin` / 前回 native lock（`deployed_files`）にあり今回配られない top-level entry / 継続配布 entry 内で前回 lock（`deployed_file_hashes`）が記録していた削除済み upstream ファイル（`exec_status` が `gated_pending_approval`/`denied` の場合は対象外、lock 外の手置きファイルが消えれば失敗）。
- **入れ直し・skip・pristine 判定**: 入れ直しは `reinstated.txt`、同名で内容が異なる非入れ直しは `skipped.txt` に記録する（`.apm-pin`・`.claude/skills/synced` は比較外）。実 HOME の更新前 lock（`scripts/lock-hashes.py` が厳密 YAML 検証）の `deployed_file_hashes` と全ファイル sha256 が過不足なく一致する通常ファイル構成の entry は **pristine**（`pristine-entries.txt`）とし、`skipped.txt` でなく `auto-approved-skips.txt` へ分類する（root や親が symlink なら pristine 空、lock 不正時も警告し空）。`migrate` 実行前に実 HOME で再計算し 1 行でも違えば停止・rollback する。
- **dropped / result.txt**: 前回 lock にあり今回未配布の entry は `dropped.txt` に記録する。`result.txt` は `mode=migrate`・`home`・`source_ref`・`workspace_only`・各 status・`lost`・`allowed_lost`・`dropped`・`baseline_skips`・`previous_lock`・`home_apm` を保持し、現在の HOME 状態や `--workspace-only` が食い違えば停止する。

### migrate の順序と rollback

1. `<HOME>/.apm` が checkout でないことを確認し、rehearsal の `result.txt` 一致・共有ガード・リンク検査（`--real-home` は APM 書込先のみ）を通す。
2. `~/.codex/config.toml` と `~/.claude/settings.json` を `.untouched/` へ保全コピーし、5 root の snapshot を取る。
3. manifest 描画 → 5 root を `<root>.bak-<UTC>` へ退避し `native-migrate-<UTC>.txt` に `moved`/`done` 記録 → `apm install -g --only apm --trust-bin` → `apm compile -g --clean` → 親・root リンク再検査 → `reinstate_entries`。
4. `.dropped.txt` / `.skipped.txt` / `.auto-approved-skips.txt` を rehearsal と照合し、5 root の before/after で allowlist 外消失が 0 件であること、手順 2 の 2 ファイル不変を確認する。
5. 失敗時は自動 rollback して非 0 終了（手順 2 の 2 ファイルが変化していれば復元し変更版を `.changed-<UTC>` へ退避）。成功時は `.untouched/` を削除し stamp と rollback コマンドを表示する。

**rollback とセッション注意**:

- rollback が戻すのは 5 root のみ（現行は `<root>.native-<UTC>` へ残る）。manifest・lock・rules・compile root は sync backup と `apm.yml.<UTC>.bak`、MCP 設定は `mcp-distribution.log` 記載の退避ファイルから戻す（`~/.cursor/mcp.json` は退避なし）。
- `moved` / `done` / `restored` 記録により途中中断した rollback は再実行で再開可能（ただし install 前に失敗し `<root>.native-<UTC>` が無い状態で `restored` 書込前に中断した場合のみ手動追記が必要）。
- `migrate` 中は Claude Code / Codex セッションを閉じる（`.codex/config.toml`・`.claude/settings.json` 変化で rollback されるため。symlink の場合はリンク先へ書き戻す）。
- 既知の制約: `rehearse` は `~/.apm/apm_modules` を実 HOME から直接複製するため backup 後の変化は反映される / `ego-browser` リンク保持は root・親が実ディレクトリの場合のみ検証済み / Windows 対象外。

### 旧 HOME の初回切替（実 HOME は完了済み）

別の旧経路 HOME を切り替える場合のみ実施: `~/.apm` は `mv` せず別場所へ clone し直し `apm_modules/` コピー・mise 設定更新・旧 `~/.apm` を `~/.apm.checkout-<UTC>` へ退避・worktree を `git worktree repair` する（手順全文と旧 `migrate:roots` は commit `0bcce09`）。拒否されたリンクはコピーへ置換（`cp -RL`）または HOME 内実体へ張り直す（`ego-browser` は不要）。

## 実 HOME を切り替える手順

手順 B は切り替え・通常更新とも共通。`mise run --skip-tools native:distribute` が checkout の更新から配布後の pin 照合、rehearsal の `lost`・`allowed_lost`・`dropped`・`baseline_skips`・`skip`、5 root の前後件数の表示まで行う。更新済みの checkout で配布本体を直接呼ぶ場合は `mise run --skip-tools native:sync` を使う。

- **オプション**: SSH 不可環境は `mise run --skip-tools native:distribute -- --https`（checkout の `tmp/native-https/` に専用 Git config を生成し既存設定非変更）。`--rehearse-only` は `main` の fast-forward を行い、backup と rehearsal で停止する。`native:sync` では `--source-ref <SHA>` で SHA を指定できる。
- **rehearsal は本来の HOME の ssh 設定を使わない**: rehearsal は仮 HOME で動くため、`~/.ssh/config` の `Include` が仮 HOME 基準で展開され、port 22 遮断のネットワークでは clone が落ちる。この場合は `--https` を使う（標準手順として定着済み）。ssh 設定だけ本来の HOME を使わせる仕組みは、仮 HOME の隔離を崩すため作らない（2026-12-04 決定）。
- **承認オプション**: `dropped.txt` / `skipped.txt` に未承認のパスがあれば、実 HOME を書き換える前に停止する。drop ごとの旧名の根拠と候補パスを確認し、意図した変更だけ完全一致する `--allow-drop <root>/<entry>` / `--allow-skip <root>/<entry>` を指定して再実行する（pristine な `auto-approved-skips.txt` と `.claude/skills/synced` は指定不要・指定すると拒否。allowlist 外 `lost` と `baseline_skips` は許可不可）。
- **ログと世代間引き（`retention`）**: 実行ログ・backup・rehearsal は `tmp/native-sync/<UTC>.<suffix>/` に作られる。全 stage 完走後、成功世代（`after-counts.txt` / `before-counts.txt`、`migrate.log` の stamp と完了行、`native-migrate-<UTC>.txt` の `moved`/`done` 一致・symlink 不使用・rollback/失敗痕跡なし、manifest 退避整合、一意 stamp をすべて満たす世代）のうち、**直近 3 世代にも直近 7 日以内にも入らない世代**（実行ディレクトリ・`<root>.bak-<UTC>`・`native-migrate-<UTC>.*`・`apm.yml.<UTC>.bak`）を削除し `retention-report.txt`（`pruned` / `retained` / `unjudged`）を残す（cache 退避・`*.pre-apm-mcp-*`・`tmp/native-https` は対象外。retention 失敗は配布完了済みのため rollback 不要）。
- **migrate 前に停止した run の回収（`retention-reclaim`）**: migrate 前に止まった sync の run ディレクトリは HOME に何も残さない。`after-counts.txt` が無いため、retention はこの run を `unjudged`（理由は `no sign of migrate in the run directory`）のまま残す。回収は `bash scripts/native.sh retention-reclaim` で行う。
  - 既定は一覧と KiB の表示だけで、何も消さない。HOME は既定で実 HOME で、`--home DIR` / `--real-home` は他の native コマンドと同じ。確認後に `--apply` を付けると、その時点で条件を再判定し、通った run だけを削除する。他の native 操作と同じ HOME ロックを取るので、実行中の操作があれば動かない。
  - 対象は、次をすべて満たす run だけ。
    - `migrate.log`・`cache-aside.txt`・`after-counts.txt` のいずれも無い。
    - 名前が run 形式で、`backup/complete` が対象 HOME を指し、7 日より古い。
    - HOME に同時期の migrate の記録が無い。「同時期」は、その run の時刻から同じ HOME の次の run の時刻（同じ秒を含む）までの stamp を持つ `native-migrate-<stamp>.*`、`<root>.bak-<stamp>`、`<root>.native-<stamp>`。
    - その run が退避した cache（`<HOME>/.cache/apm.native-aside-<run 名>`、`<HOME>/Library/Caches/apm.native-aside-<run 名>`）の痕跡が HOME に無い。
  - 次の run は対象外で、手動判断に残す。理由が `stopped after the caches were set aside, before migrate`（`cache-aside.txt` がある、または HOME に退避先がある）のものと、`stopped after migrate began`（`migrate.log` がある）のもの。

B1〜B6 は `mise run --skip-tools native:sync` が一括実行する内部 stage、B7 は異常時の手動復旧:

- **B1**: merge 済み SHA の manifest と手順を plan log へ出力。
- **B2**: 非秘密対象の backup 作成。
- **B3**: backup 複製で migrate rehearsal を実行し `lost=0`・`baseline_skips=0`・`allowed-lost.txt`・`dropped.txt`・`skipped.txt` を検証。
- **B4**: 壊れた symlink を避けるため、`~/.cache/apm` と、存在すれば `~/Library/Caches/apm` をそれぞれ `<名前>.native-aside-<UTC>.<suffix>` へ退避する。復旧時は実行ディレクトリの `cache-aside.txt` で退避先を確認し、install が再生成したキャッシュを別名に移してから元に戻す。
- **B5**: 同一 SHA と B3 rehearsal で migration 実行、stamp 記録。
- **B5a**: `mcp-distribution`。通常ファイルの `~/.codex/config.toml`・`~/.claude.json`・`~/.gemini/config/mcp_config.json` を `.pre-apm-mcp-<UTC>` へ退避（`~/.cursor/mcp.json` は非退避）し、`apm install -g --only mcp --trust-bin` を実行（ログ `mcp-distribution.log`）。
- **B6**: OpenCode ガイド配置（手書き保護、`APM_OPENCODE_OUTPUT` 非継承）、doctor・intake 実行、5 root の前後 entry 数表示、retention 実行。
- **B7（手動復旧）**: 問題時は sync が表示した `bash scripts/native.sh migrate-rollback --real-home --stamp <UTC>` を実行する（`<root>.native-<UTC>` が残る世代は自動削除対象外）。

### 切り替えたあとの更新

2 回目以降は前回 lock にあり今回消えた catalog skill を入れ直さず `allowed-lost.txt` に記録し、private skill など APM 非管理の entry は引き続き入れ直す。

## 確かめていないこと

- 外部依存の配布内容詳細・各ツールによる rule / guide 実読込・`executables.allow` の CI 自動検証（`tt-a1i/archify/archify` は APM 0.38.1 で 2026-11-25 実測済み、Bats は fixture で検証）。
- Linux（`sandbox-exec` なし）での強制通信・書込遮断（HOME ガードと `env -i` 隔離まで）。
- `ego-browser` リンクを残したままの実 HOME `native:sync`（Bats fixture で検証済み）。
- Windows（対象外）。
