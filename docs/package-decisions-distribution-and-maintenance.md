# Package Decisions: Distribution and Maintenance

[Back to index](package-decisions.md)

## `architecture-boundary-docs` の撤去（2026-09-02）

- 撤去理由: 生成先 `docs/architecture-boundaries.md` を持つリポジトリが `ghq list -p`
  全体で 0 件で、2026-05-23 の導入以降に産物が残っていない。層構造・依存方向の
  文書化は `codebase-design` / `docs-manager` で賄える。
- 再導入する場合: 境界ドキュメントを実際に必要とするリポジトリ名と、
  `codebase-design` で不足した観点を本ファイルに追記してから戻す

## `baton` の撤去（2026-09-02）

- 撤去理由: `agmsg-delegation` の「引き継ぎ（handoff）メッセージ」セクションが正本となり、薄いラッパースキルを別に持つ必要がなくなった。

## `mcp-tools` の撤去（2026-09-02）

- 撤去理由: 配置判断は `~/.claude/CLAUDE.md`「MCP 配置方針」/ `catalog/AGENTS.md` / `apm-usage` に既にあり重複している。references 3 本（計 2,100 行超）は汎用知識で stale しやすく、context7 / 公式 docs で代替できる。固有価値だった起動失敗の切り分け手順は `apm-usage` に吸収した。

## `polish` / `design-system-review` の撤去（2026-09-02）

- `polish`: 利用実績が 0 で、lint→fix→再実行のループは `CLAUDE.md` の DoD に手順として吸収済み。
- `design-system-review`: 汎用観点は `optional-skills/review-board/references/review-lanes.md` の lane 1 "Design System Review" が持つ。`SKILL.md` は特定 repo のパス（`src/design-system/index.ts` 等）と画面名を決め打ちしていて他 repo では空振りするため、repo 固有値は当該 repo の steering へ置く。

## `apm-deploy-verify` を workspace-only lane へ移動（2026-09-02）

- 移動理由: 手順が `mise run format / check / deploy:fresh` と `~/.claude/skills` ↔ `~/.agents/skills` の diff で構成され、これらは `~/.apm/mise.toml` にしかない。他 repo へ global 配布しても実行不能である。AGENTS.md ownership 表の Workspace-only skills に該当する。
- 後続: [2026-10-10 に `apm-deploy-verify` を catalog 配布に戻した](#apm-deploy-verify-を-catalogglobalへ戻す2026-10-10)。

## `scheduled-audit-ops` を optional-skills へ移動（2026-09-02）

- 移動理由: `SKILL.md` が `docs/prompts/config.toml` を必須とし、該当 repo は `work-site` の 1 件のみである。global 配布しても他 repo では起動即失敗する。会社 repo に個人ツールを持ち込まず個人 workspace で版管理するため `optional-skills`（repo-scoped lane）に置き、消費側 repo は `apm.yml` に direct ref を追加する。

## `gh-address-comments` / `gh-fix-ci` を manual-skills へ移動（2026-09-02）

- 移動理由: 上流退役で外部依存として参照できないが、中身は改変しないコピーであり自作スキルではない。catalog を自分の成果物に限定するため `manual-skills`（コピー済み upstream の手動レーン）へ分離する。
- 配布結果: root `apm.yml` の `jey3dayo/apm-workspace/manual-skills#main` からの配布結果は不変。

## `stablyai/orca` の 3 スキルを global-dependency として採用（2026-09-03）

- 採用: `stablyai/orca/skills/orca-cli`, `stablyai/orca/skills/computer-use`,
  `stablyai/orca/skills/orchestration`
- 理由: Orca はデスクトップアプリと `orca` CLI（brew cask）を機材単位で導入する
  横断ツールで、repo 固有の runtime や credential に依存しない。upstream は
  `skills/<id>/SKILL.md` 単体構成で APM の path ref がそのまま通るため、
  上流公式の `npx skills add` ではなく `apm.yml` で管理し配布を一本化する。
- 注意: upstream repo に `apm.yml` は無く、APM 対応は「レイアウト互換」であって
  公式サポートではない。skills 以外に `skill-stubs/` `skill-guides/` `docs/site` が
  あるが配布対象にしない。
- upstream の性質: 公式 docs（onorca.dev/docs/cli/skills）によれば配布物は
  「discovery stub」で、本体ガイドは `orca skills get <id>` が起動中の CLI から
  version-matched に返す。SKILL.md 自体は薄く、CLI 更新で drift しにくい。
- 更新: Orca アプリは `npx skills update --global` を促すが、APM 管理下の
  コピーはそれで書き換えず `mise run upgrade` で追随する。アプリ側の
  "Needs attention" 表示は APM 管理の結果として容認する。
- 同名衝突: Codex 同梱プラグイン `computer-use@openai-bundled`（macOS Computer Use）と
  Orca の `computer-use` が同名で Codex 側に両方見える。用途が近いため容認し、
  呼び分けに支障が出たら Orca 側だけ外す。
- 再検討するなら: Orca を使わなくなった時点で 3 件まとめて撤去する。
- 追記（2026-09-23）: `orca-cli` / `orchestration` / `computer-use` の3件を撤去した。
  ユーザーが Orca を使わなくなり、上の再検討条件に合致した。description が
  1,015 / 866 / 422 字とスキル一覧の予算を圧迫し、trigger も `agmsg` / `git wt`
  の運用と衝突していた。
  restore: `apm install -g <ref>`（apm-usage Fast Path 6）、その後 `mise run check` と `mise run deploy` を実行し、`mise run doctor` で agmsg roster を確認する。（前提: ~/.apm の変更が commit → push → `mise run install:catalog` 済みであること。未 push のまま実行すると古い catalog が一時的に再配布される）

## Nix external skill sources (`agent-skills-sources.nix`)

- Status: 廃止（意図して空のまま維持）
- 理由: external skill の配布を APM（root `apm.yml` / `apm.lock.yaml`）へ一本化したため、
  `~/.config/nix/agent-skills-sources.nix` は intentionally empty。空であることは
  ミスではなく撤去の結果。
- 再検討するなら: Nix 側で skill 配布を復活させる場合のみ。通常は APM レーンを使う。

## 第三者 skill の既定レーン（2026-09-08）

- 決定: 第三者 skill は alias 付き外部依存を既定とする。`apm.yml` に object form で
  `git: <clone URL>` + `ref: <full commit SHA>` + `alias: <skill 名>` を書く。
  repo 名や gist ID が skill 名として不適でも `alias` が配布名を決めるため、
  名前を理由に vendor しない。`catalog/` を自分の成果物に限定する原則は変えない。
- vendor（`manual-skills/.apm/skills/**` + `upstreams/<name>/PROVENANCE.md`）へ落とすのは
  次のいずれかのときだけ。(a) 上流を意図的に改変して使う (b) 上流の消失・改竄リスクを
  引き受けられない (c) 上流が git で取得できない形式で公開されている。
- 根拠: apm 0.29.0 で gist 依存を `alias` 付きで解決させ、`.claude/skills/<alias>/` と
  `.agents/skills/<alias>/` へ正しい名前で配布されることを実測した（2026-09-08）。
  alias は `apm_cli/install/phases/integrate.py:619` と `download.py:58` が
  `apm_modules/<alias>/` の staging を決め、lockfile の `deployed_files` にも実配布パスが残る。
  upstream（`microsoft/apm`）の一次情報でも object form + `alias` が唯一の公式手段で、
  文字列 shorthand の `@alias` は非対応。gist 専用の仕組みは存在しない。
- 外部依存が優位な理由: 上流追随が `ref` の SHA 更新だけになる、ローカル改変を持たないので
  house style 整形との恒久差分が生じない、provenance を `resolved_commit` と
  `deployed_file_hashes` で機械検証できる（手書きの PROVENANCE.md より強い）。
- 前提: `scripts/apm-workspace.sh` / `.ps1` が `alias` を無視して `repo_url` から配布名を
  決める間は、外部依存にすると gist ID 名で配置される。この adapter 修正が入るまでは
  既存 vendor をそのまま維持する（`todo.txt` に起票済み）。
- 追記（2026-12-04）: adapter 修正は同日（2026-09-08）に実装済み（commit `9d820b3`、`done.txt` に完了記録）。「修正が入るまでは vendor を維持する」は解消し、`japanese-tech-writing` は alias 付き外部依存へ移行済み

## opencode の agents face を opt-out（2026-09-14）

- Status: 採用。`managed_catalog_runtime_targets` の5フィールド目（agents face）を追加し、
  opencode を `-` にした。opencode が受け取るのは commands のみ（2026-10-05 以降。config の
  扱いは下の理由を参照）。
  `scripts/apm-workspace.sh` / `.ps1` の両方に反映。
- 理由: `catalog/agents/*.md` は Claude 形式（`tools` はカンマ区切り文字列、`color` は
  `blue` などの名前色）で、opencode 1.18.29 は起動時に frontmatter を strict 検証する。
  実測（再現済み）:
  `Configuration is invalid at ~/.config/opencode/agents/<file>.md`
  `Expected object | undefined, got "Bash, Glob, ..." tools` /
  `Expected a regex-hex color, got "blue" color`。
  1ファイル混入するだけで opencode 全体が起動を拒否する。
- config も配らない（2026-10-05）: 3フィールド目の config file 名も `-` にした。OpenCode の
  global rules は `~/.config/opencode/AGENTS.md` で、これが無く Claude 互換が無効でない
  （`OPENCODE_DISABLE_CLAUDE_CODE` / `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` 未設定）ときだけ
  `~/.claude/CLAUDE.md` を読む。`~/.config/opencode/CLAUDE.md` は rules ファイルとして
  認識されない（opencode.ai/docs/rules で確認）。以前の apply が置いた
  `~/.config/opencode/CLAUDE.md` は 2026-10-05 に手作業で削除した。`doctor` は `config=n/a` を返す。
- 経緯: `fc02ee2` が opencode の deploy root を `~/.opencode`（opencode が読まない path）から
  `~/.config/opencode`（実際に読む path）へ変えたことで、Claude 形式 agents が初めて
  実際にロードされ、起動不能として顕在化した。`.ps1` は root が `.opencode` のままで
  この変更が未mirrorだったため、今回そろえた。
- 代替案を却下した理由: frontmatter を deploy 時に opencode スキーマへ変換する案は変換
  ロジックとメンテが増えるが、ほぼ使わない agents に払うコストが見合わない。catalog agents
  自体を両対応形式にする案は `tools` の型（Claude=文字列 / opencode=object）が非互換で不可。
- 実装: `sync_managed_catalog_runtime_assets` は agents face が `-` のとき配布先
  `agents/` を削除し、それ以外は従来どおり full-tree swap。`cmd_doctor` は `agents=n/a` を
  返し、欠落を失敗にしない。目印は skills の `-` と同じ。
- 検証: `tests/apm-workspace.sh.bats`（agents face の配布/削除、doctor の `n/a`）と
  `tests/apm-workspace.Tests.ps1`（opencode の root / face マッピング）で固定した。

## `review-board` を optional-skills へ移動（2026-09-16）

- 移動理由: UI レビューの起動は組み込み `/code-review`、`review-fix-loop`、`agmsg-delegation` の review 外注が埋めており、global 配布層として選ばれない。レーン表自体は UI 作業のあるリポジトリで有効なため撤去せず optional へ移す。
- 正本: `optional-skills/review-board/`
- 再導入: 利用リポジトリで `jey3dayo/apm-workspace/optional-skills/review-board#main` を追加する。
- 影響: `design-system-review` 撤去（2026-09-02）の受け皿だった lane 1 は global からは参照できなくなる。

## `polish` を新規追加（2026-09-18）

- 2026-09-02 に撤去した旧 `polish`（lint / format / test の自動修正ループ）とは別物。旧版の本体は DoD に吸収済みで復活させない。
- 追加理由: PR 前に「diff のコメント圧縮・テストの実装詳細依存の除去」を毎回プロンプト手打ちで依頼していた。原則は global `AGENTS.md` にあるが、いまの diff へ適用する導線が無かった。
- 形: user-invoked（`disable-model-invocation: true`）で context load ゼロ。原則本文は写さず `AGENTS.md` を正本とし、skill は範囲確定・観点表の全行適用・報告の手順と完了条件だけを持つ。観点は 1 行 = 1 観点の表で、追加は行追加のみ。
- 初期観点: コメント / テスト / lint disable / 型逃げ / エラー握りつぶし / 過剰な差分 / 不要ファイル。依存・lockfile の無断変更、設定ファイルのメタコメント、既存テスト削除は該当 PR が少なく目視で拾えるため初期から外した。

## 利用実績の無いスキルを撤去（2026-09-23）

- 撤去: `wizard` / `diagnosing-bugs`（mattpocock/skills）、`work-event-skill`（work marketplace）、catalog の `quiet-command-auditor`。
- 理由: 2026-09 の Claude セッション 527 件と 2026-08 以降の Codex セッションで、Skill 起動と `SKILL.md` の読み込みが 0〜1 回。他スキルと global `AGENTS.md` からの参照も無く、ユーザーが不要と判断した。
- 残した判断: 同じく実績 0 の `domain-modeling` / `research` / `prototype` / `setup-matt-pocock-skills` は、残す `wayfinder` が Skill tool で呼ぶ前提（`improve-codebase-architecture` も `domain-modeling` を参照）なので、`wayfinder` と一緒でなければ外さない。`research` は 2026-09-09 に subagent から 5 回起動されており、他の3件と違って実績 0 ではない。
- 再導入: 利用場面ができたら `apm.yml` へ同じ ref を戻す。`quiet-command-auditor` は `git show 5bebf6a:catalog/skills/quiet-command-auditor/SKILL.md` から復元できる。

## `diagram-design` / `humanizer-ja` / `tdd` の撤去（2026-09-23）

- 撤去: `cathrynlavery/diagram-design`。
  - 理由: 同梱の `commands/doctor.md` が組み込み `/doctor` を上書きしていた（transcript で観測）。3か月の Claude Code 利用が 0 件で、本体が約 13k tk あった。図生成は `archify` でカバーする。
  - restore: `apm install -g <ref>`（apm-usage Fast Path 6）、その後 `mise run check` と `mise run deploy` を実行し、`mise run doctor` で agmsg roster を確認する。（前提: ~/.apm の変更が commit → push → `mise run install:catalog` 済みであること。未 push のまま実行すると古い catalog が一時的に再配布される）
- 撤去: `gonta223/humanizer-ja`。
  - 理由: `natural-japanese` に統合した。`natural-japanese` は上位互換（superset）。
  - restore: `apm install -g <ref>`（apm-usage Fast Path 6）、その後 `mise run check` と `mise run deploy` を実行し、`mise run doctor` で agmsg roster を確認する。（前提: ~/.apm の変更が commit → push → `mise run install:catalog` 済みであること。未 push のまま実行すると古い catalog が一時的に再配布される）
- 撤去: `mattpocock/.../tdd`。
  - 理由: 「テスト前にシームをユーザーへ確認する」手順が停止・確認ポリシーと矛盾する。参照元が無く、3か月の利用が1件のみ。
  - restore: `apm install -g <ref>`（apm-usage Fast Path 6）、その後 `mise run check` と `mise run deploy` を実行し、`mise run doctor` で agmsg roster を確認する。（前提: ~/.apm の変更が commit → push → `mise run install:catalog` 済みであること。未 push のまま実行すると古い catalog が一時的に再配布される）

## `i-have-adhd` を撤去し `explain-before-shorten` を manual-skills へ取り込み（2026-10-29）

- 撤去: `ayghri/i-have-adhd/skills/i-have-adhd`。ユーザーの指示。restore は `apm install -g ayghri/i-have-adhd/skills/i-have-adhd#723af7d9afaf43eb871dbcce6129e2bf80de90d5`（`apm-usage` Fast Path 6）。
- 取り込み: `manual-skills/.apm/skills/explain-before-shorten/`（manual レーン）。出典は https://zenn.dev/microsoft/articles/explain-before-shorten に載った SKILL.md 全文で、upstream の package が無い。ユーザーが貼った全文を改変せずに置き、来歴は `manual-skills/upstreams/explain-before-shorten/PROVENANCE.md` に残した。skill 名は記事の frontmatter のまま。
- 注意: 「関連スキルとの分担」の `slide-review` / `markdstage` / `markdstage-local` はこの環境に無いので、取り込み後に参照を外した。それ以外は原文のまま。
- 更新: 記事が 2026-10-29 に否定形のルールを追加している。再取り込みするときは記事の更新履歴を確認する。

## `i-have-adhd` / `last30days` を global-dependency として採用（2026-09-23）

- 採用: `ayghri/i-have-adhd/skills/i-have-adhd`、`mvanhorn/last30days-skill/skills/last30days`。いずれも upstream の `skills/<id>/` を path ref で SHA pin し、配布名は upstream のまま通る。
- 理由: 前者は回答の出力スタイル、後者は直近 30 日の多ソースリサーチで、どちらも repo や credential に依存せず横断的に使う。upstream が正本なので catalog へ写さない。
- 注意（i-have-adhd）: upstream は Claude Code plugin としても配布し、SessionStart hook で常時 ADHD モードにする always-on を持つ。APM の skill 配布に hook は含まれないので `/i-have-adhd` の明示起動のみ。常時化が要るなら別途判断する。
- 注意（last30days）: `skills/last30days/` に画像・mp3 の `assets/` が同居し、apm は upstream の `.skillignore` を読まないため `~/.claude/skills` と `~/.agents/skills` の両方へそのまま配布される。deploy 時の「Referenced file not found: url」警告は SKILL.md 内のプレースホルダリンクで、動作に影響しない。エンジンは `python3`（3.12+）と `node` を要し、鍵無しでも Reddit / HN / Polymarket / GitHub は動く。
- 更新: 両方 SHA pin。`apm.yml` の pin を手で上げ、`mise run deploy:pins`（`apm-usage` Fast Path 5）。`mise run upgrade` では動かない。
- 再検討するなら: 利用実績が 0 のまま次の棚卸しを迎えたら撤去する。last30days は配布サイズが問題になれば `assets/` 抜きで manual-skills へ vendor する。
- 後続: 2026-10-29 に [`i-have-adhd`](#i-have-adhd-を撤去し-explain-before-shorten-を-manual-skills-へ取り込み2026-10-29) と [`last30days`](#last30days-を撤去2026-10-29) を撤去した。

## `apm-repo-manifest` を `apm-usage` へ統合（2026-09-23）

- 統合: `catalog/skills/apm-repo-manifest/` を削除し、Policy / Workflow / Safety を `catalog/skills/apm-usage/references/repo-manifest.md` へ移した（`recommendations.md` / `preinstall-checklist.md` も同ディレクトリへ移動）。
- 理由: 3経路とも直近3か月の利用実績が 0 で、description が 409字と常時読み込みのコストだけがあった。
- 復元: 削除前の内容は `git log` の当該コミット以前の `catalog/skills/apm-repo-manifest/` から復元できる。
- 併せて修正: Workflow 4 の `apm install --dry-run --target codex` / `apm install --target codex` を `--target` 指定なしに変更した（`targets: [codex]` 固定が `apm-usage` の targets gate と矛盾していたため）。

## codex の agents face を opt-out（2026-09-24）

- Status: 採用。`managed_catalog_runtime_targets`（`scripts/apm-workspace.sh`）と
  `Get-ManagedCatalogRuntimeTargets`（`.ps1`）の codex 行を agents face `-` にした。opencode と
  同じ仕組みで、codex が受け取るのは config（`AGENTS.md`）と skills（`.agents`）のみになる。
- 理由: codex-cli 0.154.0 は `~/.codex/agents/*.toml` しか読まない。コード上の根拠
  （`codex-rs/agent-roles/src/discovery.rs`）は拡張子を `extension == "toml"` でしか集めておらず、
  `catalog/agents/*.md` は Claude 形式のまま置いても静かに無視される。加えて3か月間、codex 側の
  agents face に利用実績が無い。
- 変換案を却下した理由: `.md` を `.toml` へ変換して配っても、10件の role 説明を codex の spawn
  ガイダンスへ注入することになり、本文は Claude のツール名（`Bash` / `Glob` / `Read` など）を
  前提にしているため codex では意味を持たない。さらに role 名が codex の組み込み role と衝突する
  ものがある。変換ロジックとメンテのコストに見合わない。
- 実装: opencode と同じ agents face `-` の目印を使う。`sync_managed_catalog_runtime_assets` は
  face が `-` のとき配布先 `agents/` を削除し、`cmd_doctor` は `agents=n/a` を返す。
- 検証: `tests/apm-workspace.sh.bats` と `tests/apm-workspace.Tests.ps1` に opencode と同型の
  codex ケース（doctor の `agents=n/a`、deploy 後に `~/.codex/agents` が残らないこと）を追加した。

## Codex ネイティブ TOML 3 本は例外として管理する（2026-12-19）

Codex が Claude 形式の `.md` を無視するため、共通 agents の opt-out は維持する。
この制約は Codex ネイティブの TOML には当てはまらない。

`catalog/codex/agents/` の explorer、fixer、checker を正本とする。
`.agent.md` 経由の標準変換では `sandbox_mode` などが失われる可能性があるため、
`native:sync` の `sync:codex-agents` で TOML をそのまま `~/.codex/agents/` にコピーする。
この補完配布は backup・retention・rollback の対象外とする。

組み込み explorer と同名で、カスタム優先は意図どおり。

## `mise run upgrade` の封印と SHA pin の手動更新（2026-09-25）

- Status: 部分解除（2026-09-28）。`ibelick/ui-skills` を `ref: main` にしたうえで `mise run upgrade` を再開。それ以外の SHA pin は引き続き revision-pin 書き換えの後退リスクがあるため、意図しない後退が出たら手動 pin bump を優先する。
- 理由: apm 0.31.0 の `apm update` は SHA pin の依存を最新タグへ書き換え、タグが pin より古くても戻す。2026-09-25 の global dry-run では対象8件中6件が後退だった（mattpocock/skills 41 commit、millionco/react-doctor 29、tt-a1i/archify 21、ibelick/ui-skills 263、coji/natural-japanese 13、mvanhorn/last30days-skill 6）。前進は benjitaylor/agentation（v3.1.2）と modem-dev/hunk（v0.22.0）だけで、この2件は同日に手動で適用した。
- 併発する失敗: 同じ SHA を共有する複数行を update が書き換えると `Expected exactly one apm.yml entry for <sha>, found 2` で止まる（agentation 2行で再現）。object 形式の `git:` + `ref:` + `skills:` へ畳めば apm 単体では回避でき、pin 時点の配布内容も byte 一致した。workspace スクリプトは当初 `.apm/skills` 構造しか解決できず素の `skills/<name>/` bundle が `Missing external skill cache` になったが、同日 `external_package_skills_root`（`.ps1` は `Get-ExternalPackageSkillsRoot`）に、virtual_path が空で manifest が `skills:` subset を宣言したレコードに限って `<cache>/skills/` を package root とするフォールバックを入れた（`.apm/skills` があればそちらを優先）。
- 畳み込みの適用範囲: 同じ repo・同じ SHA の複数行は `skills:` subset で1エントリに畳む。2026-09-25 に `mattpocock/skills`（apm が plugin.json の `skills` 配列から `.apm/skills` を生成する型）と、素の bundle である `benjitaylor/agentation` / `emilkowalski/skills` / `ibelick/ui-skills` を畳み、配布内容の一致を確かめた（配布先から消えたのはキャッシュ由来の `.apm-pin` だけ）。畳めないのは、ルートが `marketplace.json` だけで subset を指定しても何も配布されない `<work-marketplace>`。この repo はルートに `skills` 配列付きの `.claude-plugin/plugin.json` を足せば畳める（scratchpad の複製で確認済み、upstream は未変更）。畳めるかどうかは、隔離 fixture に対して `APM_WORKSPACE_DIR=<fixture> bash -c 'source ./scripts/apm-workspace.sh; collect_external_skill_records'` を実行して確かめられる。
- 更新手順: `apm.yml` の SHA を同じ repo の全行で揃えて上げ、`mise run install:pins` → `mise run deploy:fresh`。
- 前回の「ibelick/ui-skills の新構成と互換しない」は誤認だった。update の行き先が 2026-01 の古いタグ `v0.0.7`（`src/SKILL.md` だけの構造）だったためで、pin と HEAD の `skills/` は同一。
- 再検討するなら: apm の update が pin より古いタグへ戻さなくなったとき。
- 追記（2026-12-15）: 現在は [`apm.yml`](../apm.yml) の SHA を手動で更新し、[`mise run upgrade:deps`](../mise.toml) で `apm.lock.yaml` を再生成する。

## `ibelick/ui-skills` を `ref: main` で追跡（2026-09-28）

- 変更: 畳み込み済みの `git: ibelick/ui-skills` エントリを 40 文字 SHA から `ref: main` に切り替えた。`skills:` subset は従来どおり 5 件。
- 理由: apm 0.31.0 の revision-pin 書き換えは annotated tag だけを見る。upstream の annotated tag は `v0.0.7` までしかなく（`v0.2.3` 以降は lightweight）、SHA pin の `apm update` は毎回 `28b74ce5` へ戻して skill bundle 検証に失敗する。`ref: main` は revision-pin 対象外のため `mise run upgrade` が通る。lock の `resolved_commit` はブランチ先端（2026-09-28 時点 `ee4596c4`）を記録する。
- 検証: `apm update -g --yes ibelick/ui-skills` と `mise run upgrade` が exit 0、`mise run check` が通ること。
- 追記（2026-12-15）: [2026-11-03 に SHA 固定に戻した](#2026-11-03-使われていない-fixing-metadata-を撤去しibelick-を-commit-固定にした)。現在の [`apm.yml`](../apm.yml) では `ibelick/ui-skills` を 40 文字の SHA で固定し、`fixing-accessibility` だけを配布する。

## 社内イベント用スキルを global から撤去（2026-09-25）

- 撤去: `<work-org>/<event-repo>/.agents/skills/<event-skill>#main` を root `apm.yml` から外した。
- 理由: 対象イベントが終了したため。
- 手順: 行を消したあと `apm lock -g` で lock を manifest に合わせ、`mise run deploy` で `~/.claude/skills` / `~/.agents/skills` から配布を消した。lock で他に動いたのは `jey3dayo/apm-workspace/catalog#main` のブランチ再解決だけ。

## `polish` を自動起動へ変更（2026-09-26）

- 変更: `disable-model-invocation: true` を外し、`ship` の polish 工程から自動で呼ばれるようにした。
- 理由: PR 前・作業終わりに毎回手動で `/polish` を起動していた。出荷の流れは `ship` に置いた（下の節）。
- 代償: description 1 行が常時 skill 一覧に載る。2026-09-18 の「context load ゼロ」は撤回。
- 実行形: `context: fork` + `agent: implementer` + `background: false`。polish はコメント清掃などの掃除で親が中身を知る必要がなく、fork なら `model: sonnet` がサブエージェントだけに効き親の後続作業（full gate・独立レビュー）を降格させない。`background: false` は polish の書き換え後に full gate を回す順序のため。Codex は skill 単位の model 指定が無く呼び出し側のモデルで動く。対象は ship から引数で渡し、削除候補の判断は親へ返す。

## `model:` 指定スキルを fork 実行へ変更（2026-09-26）

- 対象: `apm-deploy-verify` / `atomic-commit` / `docs-manager`（`polish` は上の節）。
- 理由: `context: fork` の無い `model: sonnet` は、Opus / Fable の親が途中で呼ぶとそのターンの残り作業まで sonnet へ落とす。3件とも実行して結果を返すだけで親が中身を知る必要がないため、fork + `background: false` でサブエージェントだけを sonnet にする。
- 代償: fork は会話履歴を見ないので対象は ARGUMENTS と git 状態から決める。`atomic-commit` の「意図不明の変更はユーザーに確認」は「保留して報告」へ変えた。
- agent: `atomic-commit` は `general-purpose`（`implementer` は git index の変更を禁じる）、`docs-manager` は同名 agent（skill 本文が prompt のときは Skill で読み直さない）、他は `implementer`。

## `ship` を新規追加（2026-09-26）

- 追加理由: 実装後の polish → full gate → 独立レビュー → commit → push → PR → CI がほぼ固定の流れになり、毎回工程ごとに依頼していた。個別の skill 名と順序を global `AGENTS.md` に並べると他 repo へ持ち出しにくいため、流れは `ship` に閉じ、`AGENTS.md` には「仕上がったら `ship`」の案内と、停止・確認ポリシーでの常設の許可だけを置いた。
- 形: 自動で出荷へ入るため model-invoked。範囲の判断・herdr での持ち主への依頼・承認待ちを親が担うので fork にせず `model:` も付けない。契機は「作業終わり」ではなく、観測できる行為（最終報告を書く前、commit / push / PR / deploy に進むとき）にした。
- 許可: 引数・依頼文 > remote / gh が無ければ独立レビューまで > 自分が owner で fork ではない repo は PR まで（停止・確認ポリシーが常設の依頼として扱う）> それ以外は独立レビューまで。終点は repo の AGENTS.md が定めれば読み替えるが、許可は広げない。fork を除くのは `gh pr create` が既定で上流へ PR を作るため。
- 含めないもの: PR のマージとレビュー指摘への対応。指摘は PR 作成直後には届いておらず、`gh-address-comments` / `gh-fix-ci` は途中で承認を待つ作りのため。
- 後続: [2026-11-27 に `ship` を廃止した](#catalog-skill-ship-を廃止2026-11-27)。

## `nanaism/yomiyasu` を追加（2026-10-02）

- 追加理由: ユーザー依頼。AI が生成した日本語を自然な文章へ推敲するスキルで、同梱の lint / diff スクリプト（`python3`）で書き直しの増減を点検できる。
- 配置: `global-dependency`、`engineering / writing` グループ。repo 直下と `skills/yomiyasu/` に同じスキルがあり、後者を参照する。
- 注意: `natural-japanese` と守備範囲が重なる。upstream の SKILL.md は類似スキルとの同時有効化で出力が乱れるおそれがあると書いている。
- 再検討するなら: 両方が同じ依頼で発火して出力が混ざるとき、どちらかを外すか `skillOverrides` で抑える。

## `mattpocock/skills` の `retro` を追加（2026-10-05）

- 追加理由: ユーザー依頼。セッションを読み直し、エージェントの環境（ナビゲーション・自動チェック・規約・AGENTS.md・ツールの燃費・情報アクセス）の改善案を重大度順に挙げる。`disable-model-invocation: true` のため `/retro` で明示したときだけ動く。
- 手順: `retro` は v1.3.0 で入ったため、pin を v1.2.3（`6acc160`）から v1.3.1（`24fe0ef`）へ上げ、`skills:` に足した。既存10スキルの v1.3.1 での存在を確かめてから `apm install -g --only apm` と `mise run deploy` を回した。lock で `resolved_commit` が動いたのは `mattpocock/skills` だけ。同梱スキルの更新も一緒に入り、`domain-modeling` の `CONTEXT-FORMAT.md` は upstream で `GLOSSARY-FORMAT.md` に改名されている。
- 注意: `learning-intake` と守備範囲が近い。`retro` は改善案を提示して終わり、`learning-intake` は owner を1つ決めて反映まで行う。

## `MiniMax-AI/MiniMax-H3` の撤去（2026-08-10）

- 撤去: `h3-prompt-writing` と各種動画ジェネレーターの 9 スキル（`f8adddf`）。
- 理由: 撤去時の記録が無い（commit メッセージにも理由が無い）。

## `hunk-review` の撤去（2026-10-02）

- 撤去: `modem-dev/hunk/packages/hunk/skills/hunk-review`。
- 理由: `tuicr` と役割が重なり（どちらも人間が TUI で diff を見て agent とコメントをやり取りする）、ユーザー判断で `tuicr` に寄せた。`tuicr` は vim キーで人間が主導し、レビューを GitHub などへ push できる。`hunk` は agent が人間の画面に注釈を付ける向きが中心。
- 手順: `apm.yml` から外し、`apm lock -g` で lock を合わせ、`mise run deploy` で `~/.claude/skills` / `~/.agents/skills` から消した。lock で動いたのは `hunk-review` の記録だけ。
- 再導入: `apm install -g modem-dev/hunk/packages/hunk/skills/hunk-review#<sha>`（apm-usage Fast Path 6）。

## `refactoring` から `codebase-design` を参照（2026-10-05）

- 配線: `refactoring` の Phase 1-D に deletion test（候補 helper を消して複雑さが N 箇所の呼び出し元へ戻るか）、Phase 3-3 に seam の規律（adapter が1つなら仮の seam、2つで本物）と replace, don't layer、関連スキル表に `codebase-design` と `improve-codebase-architecture` を足した。用語は `codebase-design` のものをそのまま使う。
- 参照にした理由: upstream は root `apm.yml` で pin され全体に配布済みのため、名前で読み込ませれば足りる。用語集を `refactoring` へ写すと upstream の更新から乖離する。
- 残す理由: `codebase-design` は `wayfinder` / `improve-codebase-architecture` に加え、`refactoring` からも参照される。
- 見送り: `polish` は diff の行単位の機械的なチェックリストで、「過剰な差分」の行が呼び出し元1つの helper を既に扱うため配線しなかった。
- 後続: [2026-12-04 に参照先の `codebase-design` と `improve-codebase-architecture` を撤去した](package-decisions-packages-and-mcp.md#外部スキル-7-本の撤去2026-12-04)。

## apm 0.33.0 を見送り 0.31.0 に据え置く（2026-10-08）

- 見送り理由: 0.33.0 の `apm deps list`（`-g` / `--all` を含む）が、lock に `local_deployed_files` がある限り `Invalid local package path '': path segments must not be empty` で exit 1 になる。`mise run doctor` が呼ぶため `mise run deploy` も exit 1 になる（apply は通る）。
- 原因: lock 読み込み時に `local_deployed_files` から合成される self エントリ（キー `.`、`local_path: .`）を、`commands/deps/cli.py` の `_resolve_scope_deps` が除外せずにインストール先を計算する。install・prune・drift は `_SELF_KEY` を除外している。0.31.0 でも同じ計算は失敗していたが `except Exception: pass` で隠れており、#2876（v0.33.0）が `except PathTraversalError: raise` を足して表に出た。`apm.yml` と `.apm/skills/<id>/SKILL.md` だけの新規プロジェクトで再現するため、workspace 固有の問題ではない。同じ最小構成で install・prune・audit・outdated・update・compile・`deps tree` は通った。
- もう1件: 0.33.0 の `apm prune --dry-run` は、0.31.0 が見逃していた本物の orphan 20 件を拾う一方、`alias:` 付きの gist 依存（`japanese-tech-writing`）も orphan と判定する。キャッシュを消すと `mise run deploy` は取り直さない（配布済みの SKILL.md は残る）。`deploy:fresh` は先頭で `apm prune` を回すため影響する。
- 0.33.0 でも外せない既存の回避策（ソース比較）: Codex の MCP `id` 除去（`adapters/client/codex.py` が引き続き出力）、revision-pin が annotated tag だけを見る件（`deps/revision_pins.py` は 0.31.0 と同一）、`apm uninstall` の `.apm-pin` 中断（同じエラー文が残る）。
- upstream（2026-10-08 時点）: 両件とも該当する issue / PR は無く、main にも修正は無い。prune の open PR #3158 は alias を対象外としている。`local_deployed_files` の別件として #3179（改名・削除した local skill の `.agents/skills` 行が残る）が open。
- 再検討するなら: `apm deps list -g` が exit 0 になり、`apm prune --dry-run` が alias 付き gist を orphan に挙げないリリース。`mise.toml` と `~/.config/mise/config.workstation.toml` の両方を上げる。

## `show-me` と `archify` を両方残す（2026-10-08）

- 判定: ユーザーが両方を使っており、用途が違う。`show-me` は会話の中の軽い説明、`archify` は見せるための HTML 図。`docs/skill-overlaps.md` の「検証中の競合スキル」表から「図解」行を外した。
- 現状の起動条件: `show-me` は `disable-model-invocation: true` でモデルの一覧に出ず、メッセージ先頭の `/show-me` でだけ動く。`archify` は `skillOverrides` で `name-only`。

## `polish` を残し、組み込み `/simplify` と併用する（2026-10-08）

- 判定: ユーザーが `polish` を残すと決めた。`/simplify` は Claude Code の組み込みで撤去の対象にならず、Codex には無い。同じ diff で比べる判定は不要になった。`docs/skill-overlaps.md` の「検証中の競合スキル」表から「PR 前の掃除」行を外した。
- 境界: `polish` は AGENTS.md の開発原則（コメント、テスト、型逃げ、握りつぶし、過剰な差分）を、`/simplify` は再利用・効率・altitude を見る。`polish` の本文に記載済み。
- 併用: `polish` は `context: fork` で動くので、中から `/simplify` を呼ばない。両方かけるときはメインセッションで順に呼ぶ。

## `apm-deploy-verify` を catalog（global）へ戻す（2026-10-10）

- 変更: 2026-09-02 の workspace-only 移動を取り消し、`catalog/skills/` へ戻した。コマンドはすべて `mise -C ~/.apm` / `git -C ~/.apm` で `~/.apm` を明示し、呼び出し元の cwd に依存しない。
- 理由: 移動理由の「他 repo では実行不能」はコマンドが cwd 前提だったためで、`~/.apm` を明示すれば解消する。一方 `learning-intake` / `agmsg-delegation` / `orchestrator-worker` は global に配布されたまま本スキルを名前で呼んでおり、スキル調整を `~/.apm` 外のセッションで行うと `Unknown skill` で失敗していた。
- 代償: description が全 repo の skill 一覧に常時載る。

## `last30days` を撤去（2026-10-29）

- 撤去: `last30days`（mvanhorn/last30days-skill）。2026-09-23 の節の「利用実績が 0 のまま次の棚卸しを迎えたら撤去する」に従う。
- 理由: 2026-09-07 以降の Claude transcript、`history.jsonl`（2025-09 以降のスラッシュ起動）、2026-06 以降の Codex セッションの `SKILL.md` 読み込みのいずれにも使用が 0 回。Claude 側は `skillOverrides` で `off` だった。保持基準（verb 導線・弱いランタイムの保険・社会的理由・思い入れ）のどれにも当たらない。
- 残した判断: `agentation` / `agentation-self-driving` は、使っていた時期があるためユーザー判断で残す。
  - 追記（2026-11-03）: `agentation` / `agentation-self-driving` は global から撤去した。プロジェクトの `package.json` に `agentation` を依存として入れないと動かないため、使うプロジェクトの repo-local スキルとして持つ。戻すときは `benjitaylor/agentation`（`7982d83aa2d2ba46d0f68f257759ba527ba401a8`、`skills:` subset）を `apm.yml` へ戻す。
- 再導入: 使う場面ができたら `mvanhorn/last30days-skill/skills/last30days#7fac0fc31ba5212b5ddaa29252d9f7148cec8423`（v3.30.0）を `apm.yml` の dependencies.apm へ戻す。

## 2026-10-31 重なっているスキルを間引いた

- 撤去：baseline-ui（ibelick）、frontend-design（anthropics）。74→72。
- 残す：emilkowalski の5つ（apple-design、emil-design-eng、review-animations、improve-animations、find-animation-opportunities。アニメーション系3つは評判がよいので off から on に戻した）、transitions-dev、ui-ux-pro-max、improve-ui、fixing-motion-performance。improve-ui と fixing-motion-performance は skillOverrides の off を外し、手で呼べるようにした。
- domain-modeling と improve-codebase-architecture は wayfinder と refactoring から呼ばれるので残す。
- 根拠：直近60日の利用ログで、撤去した2つは呼ばれていないか、emil-design-eng / improve-ui と役割がほぼ重なっていた。
- 後続: `fixing-motion-performance` と `transitions-dev` の撤去は [11 月 3 日の節の追記](#2026-11-03-使われていない-fixing-metadata-を撤去しibelick-を-commit-固定にした)を参照。[2026-11-10 に `improve-ui`](#2026-11-10-ibelickui-skills-の重複スキルを外した) を、[2026-12-04 に `domain-modeling` と `improve-codebase-architecture`](package-decisions-packages-and-mcp.md#外部スキル-7-本の撤去2026-12-04) を撤去した。
- 追記: デザイン選定と Apple 向け UI 設計は[2026-12-15 の配布方針](#2026-12-15-スキルの棚卸しで共通配布の範囲を決めた)でプロジェクトごとの導入に変更した。

## 2026-10-31 emilkowalski/skills に animation-performance と break-ui を足した

- ref を `e8a175de` → `a81dbca07f2217b7103e510c0f13f8d5b017afc9`（上流 main）に上げ、`animation-performance`（アニメーションのフレーム落ちの原因調査と軽いプロパティ選び）と `break-ui`（長い名前・空・多言語などの最悪データで UI を壊して直す）を追加。
- 入れない：`remove-animations`（同じ ref で追加されたもの）。
- 既存5つは ref 間で中身の変更なし。`animation-performance` は `fixing-motion-performance`（ibelick）と領域が近いので、重なりすぎたらどちらかに寄せる。

## 2026-11-03 使われていない fixing-metadata を撤去し、ibelick を commit 固定にした

- 撤去：`fixing-metadata`（ibelick）。直近60日の Claude transcript と Codex セッションで、`Skill` 起動・`SKILL.md` 読み込みとも 0 回（棚卸し時の監査読みを除く）。
- 残す：`wayfinder` も利用 0 回だったが、使いたいのでユーザー判断で残す（2026-11-03）。`wayfinder` が呼ぶ `prototype`・`setup-matt-pocock-skills`・`domain-modeling` も合わせて残す。`fixing-motion-performance` と `transitions-dev` は 2026-10-31 に手で呼べるよう残すと決めたばかりなので、次の棚卸しで判断する。
- `refactoring` の委譲表から `/improve-codebase-architecture` を勧める行を削除した。
- 追記（2026-12-04）: 上の「次の棚卸しで判断する」は決着済み。`fixing-motion-performance` は 2026-11-10 に撤去（下記「2026-11-10 ibelick/ui-skills の重複スキルを外した」）、`transitions-dev` は 2026-12-04 に撤去（[`package-decisions-packages-and-mcp.md`](package-decisions-packages-and-mcp.md) の「外部スキル 7 本の撤去（2026-12-04）」）
- ibelick/ui-skills の ref を `main` から lock 済みの `4907a526b07943b3a338177558d42fae4fdf0a86` に固定した（上流 main の追従は ref 更新で行う）。
- 再導入：ibelick/ui-skills（`4907a526`）の `skills:` に `fixing-metadata` を戻す。

## 2026-11-06 日本語の推敲を `yomiyasu` に寄せた

- 決めたこと（ユーザー判断）: 推敲の担当を1つにする。他者が読む長い日本語の文書は、これまでどおり `explain-before-shorten` のあとに `yomiyasu` を明示して呼ぶ（`catalog/AGENTS.md` の推敲規則のまま）。
- `natural-japanese`: `~/.claude/settings.json` の `skillOverrides` で `user-invocable-only` にした。自動では選ばれず、名前で呼べば使える。外してはいない。
- `japanese-tech-writing`: description では技術文書の執筆・推敲・リライトにも当たり、自動で選ばれることは止めていない。ただ `catalog/AGENTS.md` の推敲の流れには入れず、技術記事や技術書の論証（段落の構成、因果、反論への備え）を点検したいときに名前で呼んで使う。
- 理由: `yomiyasu` は名前を出して頼んだときか、`catalog/AGENTS.md` の推敲規則で呼ばれたときだけ動く。一方 `natural-japanese` の description は「推敲」「AI っぽい」「読みやすくしたい」など名前の無い依頼にも当たる。そのため、推敲規則で `yomiyasu` を呼んだ場面で `natural-japanese` も自動で選ばれ、2つの指示が同時に効くことがある。`yomiyasu` の upstream も、似た校正スキルを一緒に有効にすると指示が食い違う場合があると書いている。一緒に有効にして壊れたという再現例は見つからず、比べたデータも1件ずつしかないので、優劣ではなく役割の重なりを理由にした。
- 残ること: Codex には `skillOverrides` に当たる設定がないので、Codex では `natural-japanese` がこれまでどおり自動で選ばれることがある。英語向けの unslop 系を日本語の標準の流れから外すかは、まだ決めていない。
- 戻し方: `~/.claude/settings.json` の `skillOverrides` から `"natural-japanese": "user-invocable-only"` の行を消す。
- 再検討するなら: 仕事の文書を書くのが中心になり、`natural-japanese` の lint を毎回使いたくなったとき。そのときは `natural-japanese` を担当にして、仕上げの検査に textlint の AI 文検出ルールを足す案がある。
- 追記: 日本語の推敲に使うスキルは[2026-12-15 の配布方針](#2026-12-15-スキルの棚卸しで共通配布の範囲を決めた)で見直した。

## 2026-11-10 旧経路の writer と mise task を削除した

- 削除したもの：旧経路の writer（`scripts/apm-workspace.sh` と `.ps1` の `apply`・`apply:skills:local`・`refresh`・`install-pins`・`repair:local-package-cache`・`pin-external`・`prune:cache`・`prepare:catalog`・`install:catalog`・`check:roots`・`migrate:roots`）、それを呼ぶ mise task（`apply`・`deploy`・`upgrade`・`refresh`・`refresh:deploy`・`deploy:fresh`・`deploy:pins`・`install:pins`・`prune:cache`・`apply:skills:local`・`prepare:catalog`・`install:catalog`・`repair:local-package-cache`・`migrate:roots`・`check:roots`）、`config/preserved-skills-root-entries.txt`、これらを確かめるテスト。
- 理由：実 HOME は 2026-11-10 に native へ切り替え済みで、旧経路が前提にしていた「checkout が `~/.apm` にある」配置が無くなった。native の HOME では旧経路のコマンドはすでに拒否されていたので、拒否するための guard（`refuse_on_native_home`）も一緒に削除した。
- `native:*` は `deploy` の中身に置き換えなかった（ユーザー判断で、置き換えずに削除した）。切り替えは `docs/native-distribution.md` の B を手で通す。
- 旧経路が配っていた HOME を保守する必要が出たときは、削除前の commit `0bcce09` の旧ツールを使う。
- SHA pin 更新後の lock 再生成は `mise run upgrade:deps` で行う（dry-run は `mise run upgrade:deps -- --dry-run`）。held packages（`docs/dependency-holds.txt`）は手動 pin の対象外とし、`validate:workspace` が pin と lock の不一致で検出する。

## 2026-11-10 使っていない PowerShell の lane を削除した

- 削除したもの：`scripts/*.ps1`、`tests/*.Tests.ps1`、`scripts/run-pester.sh`、mise の `run_windows` 行、`test:ps` task、lefthook と CI の `pwsh` 手順。`test` は `test:sh` だけを呼ぶ。
- 理由：実 HOME は macOS の native 配布で動いていて、Windows は対象外としている。PowerShell 版には native 用の guard も無く、使っていない lane を保守するコストだけが残っていた。
- 削除前の版が要るときは、削除の直前の commit を git history から辿る。

## 2026-11-10 ibelick/ui-skills の重複スキルを外した

- 撤去：`improve-ui` と `fixing-motion-performance`。`fixing-accessibility` は残す。
- モーション性能の診断は `animation-performance` に寄せる。`fixing-motion-performance` と `improve-ui` を残した過去の判断は今回の選択で更新し、ほかの依存は変更しない。

## 2026-11-12 agmsg を v1.5.1 に戻した

- Status: 保留（v1.7.2 への更新を取り消し、`4a712f2a`（v1.5.1）に固定）
- 理由: v1.7.1 から同梱された `app/addons/fileview/app-panes/fileview/web/assets/index-*.js`
  に U+202E などの双方向制御文字があり、apm 0.35.x が `fujibee/agmsg contains critical
hidden character(s)` で install を止める。rehearsal が失敗し、`native:sync` が通らなかった。
- v1.5.1 を選んだ理由: 最後に成功した `native:sync` が実 HOME へ配った版で、戻しても配布内容は
  変わらない。v1.7.0 は該当 JS を含まないが、未検証。
- 保留は `docs/dependency-holds.txt` で強制する（pin が変わると `validate:workspace` が落ちる）。解除するときは同じ PR でその行を消す。
- `--force` を使わない理由: install 全体の critical 判定を外すことになるため。
- 再検討するなら: 上流で該当 JS が外れるか、apm がパッケージ単位で例外を許せるようになったとき。
- 追記（2026-12-04）: `agmsg` は依存ごと撤去済み（PR #150）。現行の `apm.yml` と `docs/dependency-holds.txt` のどちらにも残っておらず、本エントリの保留は解消

## `t3dotgg/tstack` を追加し、レビュー・出荷まわりを整理（2026-11-19）

- 追加: `t3dotgg/tstack` を root `apm.yml` に object 形式（`git:` + `ref: 11e37a74d0a6868c121cd0910ab2b3bd9873b92a` + `skills:` subset）で pin し、8件を入れた。`full-send`（実装してマージまで）/ `full-stop`（実装して PR で止める）/ `sol-loop`（レビューループ）/ `council`（複数プロバイダの合議レビュー）/ `babysit-pr`（PR 監視）/ `file-pr`（PR 提出）/ `takeover`（引き継ぎ）/ `modernize`（古い PR・引き継ぎの判定）。
- 入れない: `leaving-pr-comments`。PR コメントの書式だけのスキルで、返信の書き方は `pr-followup` が推敲込みで持っている。`babysit-pr` / `file-pr` が同スキルを参照する箇所は、`ship` の上書きで `gh-address-comments`（取得）と `pr-followup`（返信・resolve）へ読み替える。
- 撤去: catalog の `self-review` と `review-fix-loop`。どちらも `sol-loop`（heavy な変更は `council`）へ移行できる二重持ちだったため。参照は付け替えた: 共有ガイドの post-PR レビューと `orchestrator-worker` の案内は `sol-loop` / `council`、`refactoring` の review-loop mechanics は `sol-loop`。`orchestrator-worker` の「self-review 禁止」はスキルではなく概念（作者自身のレビューは approval gate を通らない）なので残す。
- 撤去: `mattpocock/skills` の subset から `wait-what` を外した。手動起動のみで開発動線に組み込まれておらず、伝わらなかった説明の言い直しはスキルなしで足りる。
- `ship` のエイリアス化: 名前とトリガーだけ互換で残し、中身は `ship` / `ship pr` → `full-stop`、`ship merge` → `full-send` への委譲にした。本体に残す上書きは4点だけ: 出荷前の `polish` 前段（過剰なコードコメントの圧縮を含む）、マージ gate は `t3-stack` の厳しい方を優先、コメントは取得が `gh-address-comments` で返信・resolve が `pr-followup`、レビューは `sol-loop`（heavy 時は `council`）。旧来の commit / push だけの終点は落とし、受け皿は `atomic-commit`。慣れたら `ship` 自体を廃止する方向。あわせて `pr-followup` の `ship` の工程への参照を、委譲先（`full-stop` / `full-send`）への参照に付け替えた。
- 残す: `retro` は今回触らない（残すか `learning-intake` に絞るかは別途判断）。
- 追記（2026-12-04）: 上の「慣れたら `ship` 自体を廃止する方向」は実施済み。`ship` は 2026-11-27 に廃止した（下記「catalog skill `ship` を廃止（2026-11-27）」）

## 2026-11-23 archify を after v3.2.0 に保留した

- Status: 保留（after v3.3.0 への更新を取り消し、`44781293`（after v3.2.0）に固定）
- 理由: after v3.3.0（`6cafc5a`）で上流が `.agents/skills/archify/examples/` と `.claude/skills/archify/examples/` の生成済み example files を削除した。スキル自体は残るため `scripts/lib/native-roots.sh` の喪失自動許可（スキル全体の消失）に当たらず、`native:sync` の rehearsal が `lost=32` で失敗し、週次 pin 更新（b686ada）の配布が止まった。
- 対応: archify の pin だけを `44781293` へ戻す follow-up（93556fa）を main へ直接 push し、残り7件の pin 更新とあわせて `native:sync` を通した（rehearsal lost=0、配布完了）。
- 保留は `docs/dependency-holds.txt` で強制する（pin が変わると `validate:workspace` が落ちる）。解除するときは同じ PR でその行を消す。
- 注意: 週次の dependency-holds ワークフローが見る「apm が受け入れるか」では after v3.3.0 は合格する（lock 再生成は通った）。解除の可否は apm の受理ではなく rehearsal の lost 判定で見ること。
- 再検討するなら: example files の削除を正として取り込む判断をするとき（`native-roots.sh` の allowlist 追加とセットで）、または上流が example files を戻したとき。
- 追記（2026-12-07）: 保留を解除し pin を v3.3.5（`9045d283`）へ上げた。週次の dependency-holds ワークフローが Issue #302 で v3.3.5 の `apm install` 通過を知らせた。`docs/dependency-holds.txt` の行は同じ変更で消した。

## `cursor/plugins` の pstack から `no-comments` 一式を採用（2026-11-25）

- 追加: root `apm.yml` に subdirectory 形式で5件を pin（`ca782ed8`、pstack v0.15.48）。対象の `no-comments` と、そこと `comment-sicko` が直接参照する `why` / `architect` / `principle-fix-root-causes` / `principle-redesign-from-first-principles`。同 repo の `cursor-team-kit` と同じ pin 形式で、隔離した APM プロジェクトで5件とも install が通ることを実測してから入れた。
- agent: `no-comments` の実働は `Task` で spawn する `comment-sicko` エージェントで、スキル pin では届かない。`agent-curation` の手順で `catalog/.apm/agents/comment-sicko.agent.md` へ curation した（provenance はファイル冒頭と `docs/agents-provenance.md`、台帳は agent-curation の registry）。配布は catalog 経由で Claude / Cursor のみ（Codex へ agents は配られない既定どおり）。
- 入れない: `poteto-mode`。返信様式・自律ルールまで含む作動様式そのもので、この workspace の `orchestrator-worker` の方針と衝突する。モデル選択も Cursor 専用の `~/.cursor/rules/pstack-models.mdc`（`setup-pstack` が書く）前提で配布できない。`no-comments` からの参照は subagent の reasoning level 付けの1点だけで、そこは `orchestrator-worker` の models 表で代替する。あわせて `architect` の任意分岐先 `arena` も入れない（`poteto-mode` と追加の principle 群を引くため）。残りの pstack スキル（全57件）も一括では入れない。
- 制約として残るもの: 制約コメント（`do not remove` 等）を型・テスト・lint へ encode する提案は `no-comments` 手順5の対話承認が前提。この workspace では従来どおり判断は利用者側に残る。
- 再検討するなら: `poteto-mode` 式の作動様式を採りたくなったとき（その場合は衝突する既存方針の棚卸しとセット）、または上流が `comment-sicko` を APM で配れる形にしたとき。
- 再検討の記録（2026-11-27）: relay ルール（`reframe` → `sharpen`）の導入を機に、作動様式としての採用を再検討した。一次資料（`SKILL.md` 全文、`worker.md`、playbooks）と `orchestrator-worker` を対照した結果、衝突は委譲の既定（fresh subagent 既定 vs Worker 再利用）、自律の範囲（人に質問を見せない主義 vs 質問スペース集約・リリースゲート）、返信様式、`worker.md` の伝播規則に及ぶことを確認した。あわせて frontmatter の `disable-model-invocation: true` によりエージェントからは起動できないため、「呼び出して空振りしたら入れる」式の運用は成立しないことも確認した。結論は見送り維持で確定し、再検討条件は従来どおりとする。
- 追記（2026-12-04）: 本エントリで `catalog/.apm/agents/comment-sicko.agent.md` とした配置先は、その後の target 別配布への変更で `catalog/agents/{claude,cursor}/.apm/agents/comment-sicko.agent.md` へ移っている

## `cursor/plugins` の pstack から `reframe` / `sharpen` を追加採用（2026-11-25）

- 追加: root `apm.yml` に subdirectory 形式で2件を pin（`ca782ed8`、pstack v0.15.48、既存 pstack pin と同 commit）。`reframe` は上流で 2026-11-23 に追加された新スキル（`2dd5c0c` / `9e278fe`）で、既存 pin の commit に既に含まれていたため pin の版上げは不要だった。
- `reframe`: やりたいことは分かっているが言語化が曖昧なときに、専門用語を教えて隣接分野の語彙を借り、説明文を書き直す。単体で完結し、他の pstack スキルを参照しない。
- `sharpen`: タスクを大きくではなく深くしてプロンプトを書き直す。利用者本人が「`reframe` と組み合わせると効果抜群」という紹介を受けて追加を指示した組み合わせで、`reframe` だけではその動線が成立しないため同時に入れた。こちらも単体で完結する。
- 残りの pstack スキルは従来どおり一括では入れない。個別に必要になったものだけ再検討する。

## `cursor/plugins` の pstack から `correct` セットと `how` を追加採用（2026-11-26）

- 追加: root `apm.yml` に subdirectory 形式で5件を pin（`ca782ed8`、pstack v0.15.48、既存 pstack pin と同 commit）。残りの pstack スキルを精査して利用者が選んだものだけを入れた（一括採用はしない従来方針のまま）。
- `correct`: エージェントが繰り返すミスを、アーキテクチャ→型→lint→テストの順で再発不可能に寄せる。利用者の「教訓は構造へ encode する」運用と一致するため採用。
- `principle-test-behavior-not-implementation`: テストは振る舞いを守り、実装や正本データの鏡写しを固定しない。利用者のテスト方針（鏡写しテストは守る価値がない）と同旨。
- `principle-prove-it-works`: 完了宣言の前に実物（実値・diff・実走）で確かめる。利用者の実測主義と、stg 検証を完了条件にする運用と一致。
- `blast-radius`: 出荷前に変更の影響範囲を作文でなく実コードの実行で証明する。参照先の `how` / `why` のうち `why` は採用済み、`how` は本 PR で同時採用。任意分岐の `arena` と清書先の `unslop`（pstack 版）への参照は任意のものとして扱い、従来どおり `arena` は入れない。
- `how`: 「どう動くか／どこに置くべきか」の walkthrough。採用済み `why`（意図）と対になり、`blast-radius` の companion でもあるため同時に入れた。
- 見送り（精査済み）: `reflect` は考え方が `learning-intake` と一致するが、編集先が `.cursor/skills/` の配布コピー前提で、正本はチェックアウトというこの workspace のルールと衝突する。`recall` は transcript の置き場所が Cursor 前提で、subagent の推論レベルを `poteto-mode` に参照する。`ketchup` は参照先の `bro` / `/visualize` が未採用で、判断待ちの集約は既存の仕組みで足りる。`interrogate` / `swarm` / `figure-it-out` は `council` / `sol-loop` / `orchestrator-worker` と重なる。
- 残りの pstack スキル（47 of 59）は未採用のまま。個別に必要になったものだけ再検討する。

## catalog skill `learning-intake` を `intake` へ改名（2026-11-26）

- 理由: 利用者が短い名前を希望した。`intake`（学びの受け入れ窓口）で意味は変わらない。中身・契約は無変更で、名前と参照だけの改名。
- 対象: スキル本体（`catalog/.apm/skills/learning-intake/` → `intake/`）、doctor 用スクリプト（`scripts/lib/learning-intake.sh` → `intake.sh`、関数・閾値変数・警告文も追随）、drop box の path（`tmp/learning-intake/` → `tmp/intake/`）、名前で参照する現行文書（instructions、`apm-usage`、`backlog-sweep`、`rule-propagation`、README、AGENTS.md、`docs/learning-ledger.md` の運用ルール部、`docs/apm-task-coverage.md`、`llms.txt`、`mise.toml` の doctor 説明）。
- 触らないもの: `docs/package-decisions.md` の過去エントリ、`docs/learning-ledger.md` の過去行、`done.txt` / `todo.txt` の記録は履歴として旧名のまま残す。
- 配布上の注意: 配布面では旧名が消えて新名が生える。マージ後は native:sync で配布するまで、他リポジトリのセッションから旧名 `/learning-intake` で呼ぶと Unknown skill になる。あわせて root は catalog を `jey3dayo/apm-workspace/catalog#main` のリモート依存として消費しているため、`apm.lock.yaml` の配布ファイル一覧が新名へ切り替わるのは、マージ後に main で lock を再生成した時点になる（本 PR では lock は無変更）。
- pstack の `reflect` は引き続き未採用（考え方は本スキルと一致するが、編集先が `.cursor/skills/` の配布コピー前提で、正本はチェックアウトというルールと衝突するため）。

## catalog skill `ship` を廃止（2026-11-27）

- 理由: Claude Code 組み込みの `/ship` に遮られて Not loaded になっていた。中身は `full-stop`（PR まで）/ `full-send`（マージまで）への委譲だけの互換エイリアスで、残す価値がない。
- 対応: `catalog/.apm/skills/ship/` を削除し、現役の参照を `full-stop` / `full-send` への直接参照に置き換えた（共有ガイド、`apm-usage`、`orchestrator-worker`、`pr-followup`、`rule-propagation`、`AGENTS.md`、`gh-address-comments` の description）。
- 上書きの移設: `ship` §2 の (a)〜(d) は、すべて `orchestrator-worker` の「出荷（full-stop / full-send）時の上書き」へ移した。(a) `polish` を前段で呼ぶ、(b) マージ gate は `t3-stack` の厳しい方、(c) PR コメントの取得は `gh-address-comments`・返信と resolve は `pr-followup`（担い手は両スキル自身で、`leaving-pr-comments` の読み替えだけを移設）、(d) レビューは `sol-loop`・heavy は `council`（既存の言及は反復運用の文脈だったので、出荷の文脈を補った）。
- 触らないもの: 過去エントリ、`docs/learning-ledger.md`、`done.txt` の `ship` の言及は履歴として残す。
- 配布上の注意: root は catalog を `jey3dayo/apm-workspace/catalog#main` のリモート依存として消費しているため、`apm.lock.yaml` の配布ファイル一覧から `ship` が消えるのはマージ後に main で lock を再生成した時点になる（本 PR では lock は無変更）。

## catalog skill `cccc` / `pwa-layout` と `llms.txt`・冗長リファレンスを整理（2026-12-04）

- 理由:
  - `cccc`（`moznion/cccc` 複雑度計測）と `pwa-layout`（PWA safe-area レイアウト）は、リポジトリ内からの参照が無く、全リポジトリへ常時配布する global catalog に置くには用途が限定的だったため撤去した（履歴は git に残る。必要になれば個別リポジトリまたは optional として再導入する）。
  - `llms.txt` は `README.md` と `AGENTS.md` の重複縮小版であり、SSoT でもスクリプト・テスト参照対象でもないため削除した。
  - 大型自作スキル（`mise`、`docs-manager`、`git-worktree`、`design-md-workflow`、`linear-task-ops`）から、対象外の Windows 向けリファレンス（`windows-shells.md`）、完了済み移行メモ（`asana-to-linear-mapping.md`）、汎用ボイラープレート・重複サンプル群を削除・統合した。
- 残したもの: 現役参照のある `terminal-browser`、PR #278 で境界整理済みの `docs-manager`（大幅圧縮）、直近保守中の `.apm/skills/skill-auditor` は維持した。
- 配布上の注意: マージ後に `native:sync` を実行すると、`cccc` と `pwa-layout` が `dropped.txt` に現れるため、`--allow-drop` で意図した削除として承認して反映する。
- 追記（2026-12-04）: 本エントリの `cccc` 撤去・`terminal-browser` 維持・`docs-manager` 維持は、同日の後続判断で置き換え済み。現行は `cccc` 復元、`terminal-browser` 撤去、`docs-manager` の `optional-skills` 降格（[`package-decisions-skill-reorganization.md`](package-decisions-skill-reorganization.md) の「`docs-manager` 降格・`terminal-browser` / `drawio` 撤去・`cccc` 復元（2026-12-04）」）

## `upgrade:deps` の lock 揺れは解消済みとして閉じる（2026-12-04）

- 実測: APM 0.39.2（現行 pin）で、隔離コピーに pin 変更なしで `apm lock` を実行すると、`generated_at` を除いて差分 0 件だった。`version` の書き換えも `carried_licenses` の追加も再現しない。
- 結論: 0.35 / 0.36 系で見えた揺れは現行 APM では出ないため、`scripts/upgrade-deps.sh` への書き戻し処理は足さない。再発したら lock の確認は `resolved_commit` を見る。

## 常時ロード文書 2 件を最小ハーネスへ縮めた（2026-12-05）

- 決めたこと: 常時ロードに残すのは、忘れると実害が出る停止条件・ハードな環境事実・正本へのポインタだけにする。`catalog/.apm/instructions/ai-collaboration.instructions.md` は 16,262 bytes から 7,003 bytes、ルートの `AGENTS.md` は 7,057 bytes から 1,608 bytes になった。
- 削除: 「事実確認」（`principle-prove-it-works` と重複）、「コマンド選択」（CLI 選好表）、`chrome-devtools` 配布の完了済み履歴。
- 移管: 検証粒度（DoD）・独立レビュー・並行セッション・依存変更の規約は `orchestrator-worker` へ、YAML 内ロジック・設定コメント・コメント不要の原則・回帰テストの観点は `polish` へ、「issue / PR は本文が正本」は `pr-followup` へ最小限だけ追記した。それ以外（開発原則・MCP 配置・Git 規約・ownership 表・rollout）は既存の `apm-usage` / `atomic-commit` / `pr-followup` / `git-worktree` / `docs/native-distribution.md` を正本とし、本文へ写していない。
- 矛盾の解消: 推敲は `explain-before-shorten` → `yomiyasu` の 1 本にし、`natural-japanese` は名前で呼ばれたときだけにした（2026-11-06 の決定に合わせた）。削除済みの `llms.txt` を知識レイヤー優先順（`apm-usage`）から外した。コメントは「書かない」側に寄せ、`polish` へ移した設定コメントの契約だけを残した。
- 要確認: `AGENTS.md` の `~/.config/mise/config.dev.toml` と、本ファイルの `~/.config/mise/config.workstation.toml` は名前が食い違う。repo 内では確定できず、`AGENTS.md` の表記は変えていない。作者の Mac（2026-12-05 時点）には `config.dev.toml` だけがあり、`config.workstation.toml` は無かった。他のホストの構成は未確認。

## 2026-12-15 スキルの棚卸しで共通配布の範囲を決めた

- `unslop`（別名 `unslop-ui`）は共通配布に残す。`refactoring` で UI の改善候補を探したいときだけ呼び出し、広範囲に自動適用しない。
- 日本語の推敲は `explain-before-shorten` → `yomiyasu` で足りるため、`natural-japanese` を削除した。復元するときは Git 履歴から削除直前のピンをルートの `apm.yml` に戻し、`mise run upgrade:deps` で lock を再生成する。
- `ui-ux-pro-max` と `apple-design` は使う機会が少なく、常に全プロジェクトに配布するコストに見合わないため、必要なプロジェクトだけで導入する。

導入先の `apm.yml` の `dependencies.apm` に、次のうち必要な行を追加する。どちらも共通配布から外す直前のピンを使っている。対象の設定とインストール後の確認は [apm-usage の手順](../catalog/.apm/skills/apm-usage/SKILL.md#skill-placement--install-gate)に従う。

```yaml
- nextlevelbuilder/ui-ux-pro-max-skill/.claude/skills/ui-ux-pro-max#b9f48bb1bfda323a5fc64a9f0fdcb9870183be88
- emilkowalski/skills/skills/apple-design#cdc447ac47ade70daa931b5134a56f9ba0b26e95
```

## pstack の `no-prose` と `in-your-own-words` を採用（2026-12-15）

- 旧ピンには `no-prose` がないため、採用済みのスキルも含めて pstack v0.15.51（`f99500fa`）に揃えた。
- `no-prose` は、エージェント向けの指示を一つずつ調べる。コード中のコメントを見直す `no-comments` と対象が異なり、ルールや仕様書に書いた制約を型やテストで守れるか、残った説明が実際の作業に役立つかを確かめる。
- `no-prose` が参照する `principle-encode-lessons-in-structure` も採用した。同じ注意を繰り返すときは、違反を検出できる仕組みに置き換える。人の判断が必要な場合は、失敗例を添えて指示を目立たせる。
- `poteto-mode` は [11 月 25 日の決定](#cursorplugins-の-pstack-から-no-comments-一式を採用2026-11-25)どおり採用しない。`no-prose` の Step 3 では、指示の一部を外して成果を比較する。参照先の `poteto-mode` の評価手順は、当面は既存のブラインドテスト流儀で代替する。
- `in-your-own-words` は、依頼の目的と解決したい問題をエージェントが自分の言葉で言い直し、着手前に認識のずれを見つけるために使う。説明を伝わる形にしてから短くする `explain-before-shorten` と、日本語の表現を整える `yomiyasu` は、文章を仕上げる段階で使う。
- 追記: [試作の方針](#2026-12-19-試作の方針とプロジェクト単位で導入するスキル)に沿って、設計案を比較する `principle-exhaust-the-design-space` も採用した。

## 2026-12-19 試作の方針とプロジェクト単位で導入するスキル

- 本人の方針「時代は matt よりも pstack。似たものがあれば pstack を優先」に従い、`prototype` を取り下げ、既存の pstack と同じコミットから `principle-exhaust-the-design-space` を採用した。前例のない UI 操作や設計判断で複数の案を試作し、並べて比較する。`arena` は採用しない。
- `prototype` 固有の、単一の使い捨て試作を作る用途は pstack 側に残らない（集計期間内に発火実績が 1 回ある）。
- 直近 30 日間の集計を 2 回行い、`archify`、`fixing-accessibility`、`japanese-tech-writing`、`grilling` はいずれの期間も発火が 0 回だった。本人の判断で共通配布をやめ、必要なプロジェクトだけで導入する。
- `animation-performance`、`improve-animations`、`break-ui` は共通配布を続ける。`cccc`、`prepare-goal`、`unslop-ui`、`retro`、`writing-for-agents` も残す。

導入先の `apm.yml` の `dependencies.apm` に、共通配布から外す直前のピンから必要な項目を追加する。[apm-usage の手順](../catalog/.apm/skills/apm-usage/SKILL.md#skill-placement--install-gate)に従い、導入後の状態を確認する。

```yaml
- tt-a1i/archify/archify#9045d28304f325409b5170198633bb653fc203b9
- git: ibelick/ui-skills
  ref: 4d766c65fc3c63c611ecbc375882231152dea8c4
  skills:
    - fixing-accessibility
- git: https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d.git
  ref: 8f2d57610a73efc97d743c9b0b0ecb1002e09fa4
  alias: japanese-tech-writing
- mattpocock/skills/skills/productivity/grilling#fe3b143d813e0d9f0b22531e4e4c5f239745d643
```

`archify` と `fixing-accessibility` の導入時は、実行ファイルを確認したうえで、導入するものに限って `executables.allow` に次の許可を追加する。

```yaml
tt-a1i/archify/archify:
  bin: true
ibelick/ui-skills:
  bin: true
```

## 2026-12-23 APM と外部スキルの更新

- APM CLI を 1.0.0 に更新し、直接依存する外部スキルを各 upstream の既定ブランチ HEAD に揃えて lock を再生成した。変更しない pin はそのまま残す。
- Windows の使い捨て HOME で APM 1.0.0 を使い、`browser-harness` を含む user-scope install が成功した。実 HOME への配布とブラウザ操作は未検証。

## 2026-12-31 emilkowalski/skills の marketplace plugin 形式には追随しない

- 上流が marketplace plugin 形式（package 名 emil、全スキル入り）へ移行したが、追随しない。現行は subdirectory pin（animation-performance / break-ui / emil-design-eng / find-animation-opportunities / improve-animations の5スキル、82d613b）で消費を継続できており、実害はない
- plugin 形式で消費分だけを選べるかは未検証で、全スキル入りは過剰
- 再検討は、subset 配布が可能になったこと自体ではなく、具体的な移行メリットが生じた場合に限る
