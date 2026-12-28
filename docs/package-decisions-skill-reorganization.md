# Package Decisions: Skill Reorganization

[Back to index](package-decisions.md)

## 移管候補の提案（2026-07-15）

- Status: 完了（2026-08-21 に候補のレビューを終え、未実施の候補は残っていない）
- 結果: 社内 API 系は撤去して repo-local 化した（下の `internal-api-a` ほか）。`browser-harness` は
  global 維持（global `AGENTS.md` の「ブラウザ操作の選択」でヘッドレス操作を担い、pi / opencode 向けの最低保証でもある）。
  `aws-credential-helper` は複数の AWS リポジトリで同じ認証導線を使うため global 維持（2026-10-05 に repo-local へ移管）
  （移すなら profile / credential の境界を明記してから）。understand 系は観察タスクへ分け、のちに撤去した。
- 2026-07-16 の棚卸しで global 維持を決めたもの: `react-doctor`、`react-best-practices`、
  `baseline-ui` ほか ibelick 系、`transitions-dev`、`frontend-design`、`ui-ux-pro-max`、
  `design-md-workflow`（`web-design-guidelines` と `composition-patterns` は撤去済み）
- 最初の検討対象: `agentation` 系、`browser-harness` / `agent-browser`、React/UI 検証系
- 次の検討対象: UI デザインバンドルの必要サブセット、社内 API 系
- 維持方針: APM 所有権、検証、安全性、横断的な環境運用スキルは global を維持
- 判断方法: 対象リポジトリで repo-local install と実作業を検証してから global 依存を外す。判断基準と手順は `apm-usage` の Install Gate と Fast Path 9

### agent-browser

- Status: global 撤去実施（2026-07-16）。repo-local では利用継続
  （`work-bff`、`ultra-rss-reader`）。同日に `apm prune` で
  trailofbits 系 3 件の orphan cache も削除。
- 正本: `vercel-labs/agent-browser/skills/agent-browser`
- 理由: `browser-harness` を通常のブラウザ操作の標準にするため。Electron、Slack、Vercel
  Sandbox などの特殊用途が必要になった時だけ repo-local で再導入する。
- 再導入: 対象リポジトリで `apm install vercel-labs/agent-browser/skills/agent-browser`
  を実行する。

### ui-styling

- Status: 保留撤去（2026-07-16）
- 正本: `nextlevelbuilder/ui-ux-pro-max-skill` の upstream bundle
- 理由: `ui-ux-pro-max` と `baseline-ui` に UI/UX 判断と実装ガードレールがあり、
  shadcn/Radix 前提の総合ガイドを常時候補にする必要性が低いため。
- 再導入: 対象リポジトリで `apm install nextlevelbuilder/ui-ux-pro-max-skill --skill ui-styling`
  を実行する。

### ui-ux-pro-max（managed skill 化）

- Status: managed skill として維持
- 正本: `nextlevelbuilder/ui-ux-pro-max-skill/.claude/skills/ui-ux-pro-max`
- 理由: subdir install だと `scripts/` などの相対参照が壊れるため、
  通常の subdir ref ではなく managed skill 化で扱う。
- 追記（2026-12-04）: managed skill 化は置き換え済み。現行は「plugin 形式 package を subdirectory pin へ移行（2026-12-02）」（[`package-decisions-packages-and-mcp.md`](package-decisions-packages-and-mcp.md)）により、`apm.yml` で `nextlevelbuilder/ui-ux-pro-max-skill/.claude/skills/ui-ux-pro-max` を subdirectory pin している

### google-forms-survey-builder

- Status: 個別プロジェクト向けへ移管（2026-07-15）
- 正本: `optional-skills/google-forms-survey-builder/`
- 理由: Google Forms 案件に限定され、global rollout に含める必要がないため。
- 再導入: 利用リポジトリで
  `jey3dayo/apm-workspace/optional-skills/google-forms-survey-builder#main` を追加する。

### slack-app-ops

- Status: 個別プロジェクト向けへ移管（2026-07-15）
- 正本: `optional-skills/slack-app-ops/`
- 理由: Slack App を実装・運用するリポジトリに限定され、通常のリポジトリへ global
  rollout する必要がないため。
- 再導入: 利用リポジトリで
  `jey3dayo/apm-workspace/optional-skills/slack-app-ops#main` を追加する。

### drawio

- Status: 個別プロジェクト向けに追加（2026-11-04）
- 正本: `optional-skills/drawio/`
- 理由: draw.io 図を扱うリポジトリに限定され、global rollout に含める必要がないため。
- 導入: 利用リポジトリで
  `jey3dayo/apm-workspace/optional-skills/drawio#main` を追加する。
- 追記（2026-12-04）: `drawio` は撤去済み（下記「`docs-manager` 降格・`terminal-browser` / `drawio` 撤去・`cccc` 復元（2026-12-04）」）。`optional-skills/drawio/` は現存しない

### premortem

- Status: 削除（2026-11-20、ユーザー判断）
- 旧正本: `optional-skills/premortem/`
- 理由: 実利用がなく、残置する理由が薄いため source を削除する。2026-07-21 に global catalog から optional へ移管した経緯は git history と done.txt に残る。
- 再検討するなら: 実利用するリポジトリを特定してから、git history から復元する。

### predictive-analysis

- Status: global catalog 撤去を commit（2026-07-21、rollout 待ち）
- 追記（2026-12-04）: rollout は完了済み（2026-11-10 の native 切替以降、`native:sync` で配布）。「rollout 待ち」は解消
- 旧正本: `catalog/skills/predictive-analysis/`
- 理由: 全リポジトリへ常時配布する対象から外す判断。後継配置や利用リポジトリは未確定のため、別レーンへ複製せず catalog source を削除する。push 後の catalog install で lock と global target から撤去する。
- 再検討するなら: 実利用するリポジトリを特定してから、optional または repo-local のどちらが適切かを決め、git history から復元する。

### internal-api-a / internal-api-b / internal-api-c / internal-api-d

- Status: global dependency から撤去・repo-local / on-demand 化（2026-07-21）
- 正本: `<work-marketplace>` の各 `plugins/service-integrations/<id>`
- 理由: 社内 API、VPN、認証境界に依存するため、全リポジトリへの自動配布ではなく利用側の `apm.yml` に閉じ込める。workspace catalog へコピーせず upstream を直接参照する。
- 個別導入 ref: `<work-marketplace>/plugins/service-integrations/<id>`。実際の repo と id は公開リポジトリに載せないので、会社マーケットプレイスのプラグイン一覧で確認する。
- 補足: `private-skills` の `internal-api-a` overlay は machine-local な別レーンとして維持していたが、2026-08-14 に撤去した（private repo の `3d3dd0b`、`<work-marketplace>` の ref で置き換えたため）。
- 追記（2026-08-21）: `internal-api-a` だけが root `apm.yml` に残留していた drift を /improve 監査（#5）で検出し、manifest から実撤去した。利用するリポジトリは repo-local `apm.yml` へ上記 ref を追加する（`apm-usage` の `references/repo-manifest.md` 参照）。

### banner-design

- Status: global の skill subset から除外（2026-07-15）
- 正本: `nextlevelbuilder/ui-ux-pro-max-skill` の upstream bundle
- 理由: embedded skill のため workspace から個別削除できないが、global manifest の
  `skills:` サブセットからは外せるため。
- 再導入: banner を使うリポジトリだけで upstream package を `--skill banner-design` 付きで導入する。

## ponytail (DietrichGebert/ponytail)

- Status: 撤去（2026-07-07）
- 経緯: 2026-07-03 に managed lane から manual-skills lane へ移行 → 2026-07-07 に全面撤去。
  skills は `manual-skills/.apm/skills/` から削除、手動管理だった hooks は
  `~/.claude/settings.json` と `~/.claude/hooks/ponytail/` から削除、
  孤児化した `apm_modules/DietrichGebert/ponytail` checkout も削除。
- 撤去理由:
  - `ponytail:` self-tagging コメント規約が実運用で誤発火（実セッションで 3/3 が誤用 —
    「上限付きの近道」ではなく単なる設計理由の説明に使われた）。
    モデルに名前付きトリガーを与えると表層マッチで過剰適用する既知の傾向
    （over-refusal / moderation over-sensitivity 系の研究と同型）に合致。
  - 独自タグはチームメイトに読めない語彙でレビュー時のノイズになる。
  - 有用部分（YAGNI ladder）は短いプロンプトで再現可能。
    検証: https://blog.scottlogic.com/2026/06/16/ponytail-yagni-and-the-problem-with-prompt-benchmarks.html
  - 判断基準: 「悩むぐらいなら使わない」。
- 再検討するなら: コメントタグ指示を除いた trimmed persona にするか、
  設計の壁打ちには `/grilling`（mattpocock/skills）を使う。

### 副産物の教訓: APM は Claude Code hooks 付きパッケージを壊して deploy する

ponytail 固有ではない、hooks を持つ任意のパッケージに再発しうる問題（2026-07-03 時点）:

- APM の managed rollout は package の `copilot-hooks.json` 形式
  (`bash`/`powershell`/`timeoutSec`) を `SessionStart`/`UserPromptSubmit` に変換してしまい、
  package 自身の `claude-codex-hooks.json` (`matcher`+`hooks`+`command`/`timeout`) を使わない。
  結果、`/doctor` が invalid hook JSON を報告する。
- `apm.lock.yaml` の `deployed_files` は hook のエントリポイントだけ追跡し、
  エントリポイントが `require()` する兄弟モジュールを配布しないため、
  deploy 後に `MODULE_NOT_FOUND` でクラッシュする。
- 回避策: hooks を持つパッケージは manual lane 化し、hooks は upstream checkout から
  全ファイルを手動コピーして各 target の hook config を直接管理する。
  信頼する前に `update-config` skill の "Constructing a Hook" の pipe-test を通すこと。

## linear / sentry (openai/skills/skills/.curated/*)

- Status: 撤去（2026-07-10）
- 経緯: `/doctor` の未使用スキル棚卸しで両方とも使用実績ゼロと判明。同時に
  claude.ai 側の managed MCP コネクタで Linear（47 tools）と Sentry（9 tools）が
  接続済みであることを確認し、apm.yml の依存 2 行を削除して deploy。
  ローカルの `linear` MCP サーバー（`npx mcp-remote https://mcp.linear.app/sse`）も
  `~/.claude.json` user スコープから撤去済み。
- 撤去理由と一般則: **claude.ai 側で managed MCP コネクタとして提供される
  サービスは、APM 管理のスキル / ローカル MCP で二重管理しない**
  （claude.ai 側管理 MCP > apm 管理スキル）。認証・トークン更新・ツール定義の
  メンテナンスがコネクタ側に集約され、ローカルの残骸が SSoT ドリフトの温床になるため。
- 判断基準: 対象サービスのコネクタが接続済みで、スキルの中身がコネクタと
  役割被り（API アクセス手順・read-only 照会ラッパー等）なら撤去。
  役割が被らないスキル（例: slack-app-ops は Slack アプリ管理で
  SlackDB コネクタとは別役割）は未使用かどうかだけで判断する。
- 再検討するなら: claude.ai コネクタが使えない環境（headless / cron /
  コネクタ未認証のマシン）での CLI 作業が常態化した場合のみ、
  repo-local への追加を検討する。
- Sentry は当面上記のまま撤去を維持した（2026-11-19 に下記のとおり MCP のみ復活）。Linear は下記のとおり復活した。

## linear MCP + linear-task-ops（復活）

- Status: global 復活（2026-07-27）
- 経緯: claude.ai / ChatGPT のコネクタだけでは実現できない Linear 操作があり、
  CLI 側（Claude Code / Codex）でも同じ tool 群が必要になった。さらに両アプリの
  コネクタは同一の MCP だと想定していたが実際には剥離があり、issue の作成・編集
  （書き込み系）の反映が信頼できないケースが出た。加えて
  `catalog/skills/linear-task-ops`（プロジェクトルーティング・ラベル
  規約・取引ログ書式・GraphQL フォールバック）が `adc2578` の catalog 整理で
  誤って削除されていた。
- 構成: MCP は root `apm.yml` の `mcp:` に `linear`
  （`streamable-http` / `https://mcp.linear.app/mcp`）として登録。旧構成の
  `npx mcp-remote .../sse` は使わない。スキルは `catalog/.apm/skills/linear-task-ops`。
- 二重管理にならない理由: MCP は CRUD だけを担い、スキルは利用者の環境にある対応表を参照する
  ルーティング・書式・運用ルールと MCP に無い操作の GraphQL フォールバックを担う。
  コネクタとの役割被りが無い（「役割が被らないスキルは撤去対象にしない」に該当）。
- 一般則の更新: 「コネクタ提供サービスは二重管理しない」は、**コネクタが
  当該操作を全部カバーしている場合**に限る。CLI 側で必要かつコネクタで
  不足する操作があるなら global APM 管理でよい。

## sentry MCP（復活）

- Status: global 復活（2026-11-19、MCP のみ。スキルは復活しない）
- 経緯: リリース後の error issue 確認が CLI 側（Claude Code / Codex）の
  セッションで必要になったが、アプリ側コネクタは CLI エージェントに
  届かないため、確認が毎回人手に落ちていた。Linear 復活時の一般則
  （CLI 側で必要かつコネクタで不足するなら global APM 管理でよい）に該当する。
- 構成: MCP は root `apm.yml` の `mcp:` に `sentry`
  （`http` / `https://mcp.sentry.dev/mcp`、OAuth はクライアント側）として登録。
  特定の organization / project には scope せず、対象は会話ごとに選ぶ。
- 二重管理にならない理由: アプリ側コネクタはアプリ内チャット専用で、
  CLI セッションにはツール自体が現れない。APM 側は CLI 専用の到達経路であり、
  役割が重ならない。

## skill-auditor / find-skills

- Status: グローバル撤去・APM workspace-only 化（2026-07-13）
- 経緯: もともと外部スキルとして global APM に登録していたが、skill-auditor は APM のスキル棚卸し用途、find-skills はスキル探索用途であり、通常の全リポジトリ作業に常時露出させる必要がないため撤去。
- 正本: `.apm/skills/find-skills/`。`skill-audit` は `catalog/.apm/skills/skill-audit/` を正本とし、catalog で配布する。
- 配布面: `.claude/skills/<id>` と `.agents/skills/<id>` は正本のスキルディレクトリへの symlink。両方の skills ルートは実ディレクトリのままにする。
- 運用ルール: 正本だけを編集し、root `apm.yml` / `apm.lock.yaml` とグローバル `~/.claude/skills` / `~/.agents/skills` には戻さない。詳細な配置契約は `docs/apm-task-coverage.md` を参照。
- 後続: 監査系スキルの配布先をそろえるため、2026-12-06 に [PR #297](https://github.com/jey3dayo/apm-workspace/pull/297) で `skill-auditor` を catalog 配布に戻し、[2026-12-08 に `skill-audit` に改名](#スキル-2-件の改名2026-12-08)した。引き続き明示起動に限る。`find-skills` は workspace-only のまま。
- 追記（2026-12-15）: `apm-task-coverage.md` はタスク実行時の検証範囲を扱う。現在の配置は [レーン一覧](skill-inventory.md#レーン一覧)、正本の管理区分は [apm-usage の Ownership](../catalog/.apm/skills/apm-usage/SKILL.md#ownership) を参照。

## agent-curation

- Status: グローバル撤去・APM workspace-only 化（2026-07-16）
- 正本: `.apm/skills/agent-curation/`
- 理由: `catalog/agents/` と採用台帳を管理する、この APM workspace 自身の運用手順である。通常のリポジトリ作業で常時公開する必要はない。
- 配布面: `.claude/skills/agent-curation` と `.agents/skills/agent-curation` は正本のスキルディレクトリへの symlink。curated agent 自体は引き続き `catalog/agents/` から通常の catalog rollout で配布する。
- 運用ルール: スキル内容は正本だけを編集し、bridge は symlink の作成・付け替えのみ行う。root `apm.yml` / `apm.lock.yaml` と global catalog には戻さない。配置契約は `docs/apm-task-coverage.md`、curated agent の日常的な導線は `docs/agents-provenance.md` を参照。
- 追記（2026-12-15）: `agent-curation` の配置は [レーン一覧](skill-inventory.md#レーン一覧)と [apm-usage の Ownership](../catalog/.apm/skills/apm-usage/SKILL.md#ownership) を参照。`apm-task-coverage.md` はタスク実行時の検証範囲を扱う。

## mermaid-diagrams

- Status: 撤去（2026-07-13）
- 理由: global skill context の常時候補から外し、現在の APM workspace の運用対象にも含めない判断。
- 再導入する場合: global APM に戻す前に、利用頻度と description budget への影響を確認する。

## デザイン / UI・UX / レビュー系スキルの棲み分け（2026-07-16）

- Status: 整理実施（2026-07-16）
- 経緯: `ui-ux-pro-max` の利用頻度低下をきっかけに全量棚卸し。調査の結論は
  「巨大データベース型 → 小さく意見の強い taste 型への重心移動はあるが、
  0→1 選定（ui-ux-pro-max）とポリッシュ（emilkowalski）は役割が違い併用が定番」。

### 変更内容

- `nextlevelbuilder/ui-ux-pro-max-skill` を `ui-ux-pro-max` のみに縮小。
  `brand` / `design` / `design-system` / `slides` / `ui-styling` を撤去
  （claudekit 系メガスキル。shadcn 知識・自作 design 系スキルと重複、計約 6MB）。
- `emilkowalski/skill`（旧・単数形）→ `emilkowalski/skills`（新・複数形、6 スキル構成）へ切替。
  導入は `emil-design-eng` + `review-animations` + `improve-animations` の 3 つ。

- `agentation` / `agentation-self-driving` を global から撤去（repo-local で利用継続:
  `work-bff`、`ultra-rss-reader`）。
  - 追記（2026-09-23）: `benjitaylor/agentation/skills/{agentation,agentation-self-driving}` は
    現在は root `apm.yml` に SHA pin で存在し、global dependency として配布されている。
  - 追記（2026-12-04）: 上の 2026-09-23 の追記は置き換え済み。`agentation` / `agentation-self-driving` は 2026-11-03 に global から撤去した（[`package-decisions-distribution-and-maintenance.md`](package-decisions-distribution-and-maintenance.md) の「`last30days` を撤去（2026-10-29）」の追記）。現行の `apm.yml` に pin は無い

現状の役割マップとレビュー系の使い分けは [`docs/skill-overlaps.md`](skill-overlaps.md)、
repo-local 活用状況は [`docs/skill-inventory.md`](skill-inventory.md) に置く。

## skill 監査に基づく撤去（2026-07-23）

- Status: 撤去（2026-07-23）
- 経緯: skill-auditor のポートフォリオ監査
  （`~/.claude/skill-report/2026-07-23T11-14-21/`）で UI デザイン系 9 スキルの密集と
  重複クラスタが指摘された。監査の注意点として、自動ルーティング活性が全体の約 5% と
  低く「自動発火 0」は無価値の証拠にならないため、撤去判断は「他スキルとの重複」を
  主根拠とした。superpowers 系（obra）は全維持。
- 撤去した 4 スキル:
  - `make-interfaces-feel-better`（jakubkrehel）: emil-design-eng / baseline-ui と
    領域重複。2026-07-16 導入時の再検討条件「emil-design-eng と指摘が重複しすぎる場合」
    に該当と判断。
  - `web-design-guidelines`（vercel-labs）: 一般規範で ui-ux-pro-max /
    frontend-design / design-system-review と広く重複。
  - `grill-with-docs`（mattpocock）: `grilling` とほぼ同機能の重複ペア。grilling を残した。
  - `empirical-prompt-tuning`（mizchi）: operator が名指しで呼ぶときのみのメタスキルで
    起動実績なし。
- 撤去見送り: `transitions-dev` / `ui-ux-pro-max` は bloated 判定だが手動起動実績が
  あるため維持（description トリムを別途検討）。`aws-credential-helper` /
  `1password` / `dotenvx` はインフラ系のため維持。
- 検証継続中のレビュー・アニメーション系スキルの一覧と撤去判断基準は
  [`docs/skill-overlaps.md`](skill-overlaps.md) の
  「検証中の競合スキル」表を正とする。
- 再導入する場合: 表の撤去基準を満たさなくなった実運用上の理由を本ファイルに追記してから戻す。
- 後続: [2026-12-04 に `transitions-dev` を撤去した](package-decisions-packages-and-mcp.md#外部スキル-7-本の撤去2026-12-04)。

## superpowers / mattpocock 系の再編（2026-08-09）

- Status: `obra/superpowers` 全 11 スキルを撤去、`mattpocock/skills` を兄弟込みで揃える
- 撤去: `brainstorming` / `dispatching-parallel-agents` / `executing-plans` /
  `finishing-a-development-branch` / `subagent-driven-development` /
  `systematic-debugging` / `test-driven-development` / `using-git-worktrees` /
  `using-superpowers` / `verification-before-completion` / `writing-plans`、
  および `mattpocock/skills` の `resolving-merge-conflicts` と `handoff`
- 理由: superpowers は「手順を飛ばす・検証せず完了宣言する」世代のモデルへの矯正として
  設計されたもので、その思想は本体の既定挙動と組み込み subagent（Agent tool /
  `spawn_agent`）へ吸収された。`using-git-worktrees` は自前の `git-worktree` と、
  計画系は `prepare-goal` / `review-plan` / `review-fix-loop` と役割が重複していた
- `handoff` の 4 原則（artifact は参照渡し・suggested skills・secrets redact・
  次セッションの目的に合わせる）は `agmsg-delegation` の「引き継ぎ（handoff）メッセージ」
  セクションへ移植した。`baton` は 2026-09-02 に撤去し、handoff は同セクションを直接使う。
  外部 8 行スキルへの依存を解消した
- 追加: `codebase-design` / `domain-modeling` / `research` / `prototype` /
  `setup-matt-pocock-skills`。`wayfinder` と `improve-codebase-architecture` は
  これらを前提に相互参照する設計で、単体では参照先が空振りしていた
- `writing-great-skills` は上流で `writing-for-agents` にリネーム（スキル本文に加え
  AGENTS.md / CLAUDE.md の書き方も対象）。manifest を差し替えた
- 残した判断: `browser-harness`（pi / opencode 向けの最低保証ブラウザ能力）、
  `screenshot`（Win / Mac / Linux 対応。Mac 専用の `peekaboo` を撤去して一本化。upstream の
  `openai/skills` は deprecated だが、2026-09-25 時点で `openai/plugins` に移行先が無いため SHA pin で据え置く）、
  `thermo-nuclear-code-quality-review`（レビュー文化の共通言語）、
  `emil-design-eng`、React 系（`react-doctor` / `react-best-practices`）
- `docs/superpowers/**`（2026-04-21 の APM global distribution 設計・計画文書 2 本）は
  2026-08-10 に `tmp/superpowers/` へ移し、追跡対象から外した。superpowers 由来の
  ワークフロー生成物であり、スキル実行の出力は `tmp/` に集約してコミットしないという
  運用原則に合わせる。内容は git history に残るため、必要なら
  `git show 062960a:docs/superpowers/specs/2026-04-21-apm-global-distribution-design.md`
  のように取り出せる。
- 後続: [2026-12-04 の撤去](package-decisions-packages-and-mcp.md#外部スキル-7-本の撤去2026-12-04)は、この節では `codebase-design`、`domain-modeling`、`improve-codebase-architecture`、`research`、`setup-matt-pocock-skills`、`thermo-nuclear-code-quality-review` が対象。`prototype`、`wayfinder`、`writing-for-agents` は引き続き [`apm.yml`](../apm.yml) に残る。

## review 系スキルの整理（2026-08-14）

- Status: `code-review` と `review-plan` を catalog から撤去、
  `docs-entrypoint-review` を `docs-review` にリネーム
- `code-review` 撤去理由: Claude Code 組み込みの `/code-review`（adversarial verify つき
  バグ検出）・`/security-review`・`/simplify` と直接競合。星評価つき品質アセスメントが
  必要な場合は `thermo-nuclear-code-quality-review` で代替する
- `review-plan` 撤去理由: 実行前ゲートとしての導線が `prepare-goal` / `grilling` /
  組み込み plan mode と重複し、起動実績が乏しかった
- 残した判断: `review-fix-loop`（backlog 管理つき反復ループ）は独自導線ありとして検証継続。
  `review-board`（レーン振り分けハブ）は 2026-09-16 に `optional-skills` へ移動した
  （詳細は [`package-decisions-distribution-and-maintenance.md`](package-decisions-distribution-and-maintenance.md) の「`review-board` を optional-skills へ移動（2026-09-16）」）。
  `docs-review` / `quiet-command-auditor` はドメイン特化で組み込みに代替なし。
  `design-system-review` は 2026-09-02 に撤去し（`review-board` lane 1 で代替）、
  `scheduled-audit-ops` は 2026-09-02 に `optional-skills` へ移動した
- 再導入する場合: 組み込みレビューで賄えない要件（プロジェクト設定統合、
  星評価レポート等）が実運用で必要になった理由を本ファイルに追記してから戻す
- 後続: [2026-09-23 に `quiet-command-auditor`](package-decisions-distribution-and-maintenance.md#利用実績の無いスキルを撤去2026-09-23) を、[2026-11-19 に `review-fix-loop`](package-decisions-distribution-and-maintenance.md#t3dotggtstack-を追加しレビュー出荷まわりを整理2026-11-19) を撤去した。

## `docs-manager` 降格・`terminal-browser` / `drawio` 撤去・`cccc` 復元（2026-12-04）

- Status: 再編（2026-12-04）
- `docs-manager` を `optional-skills/docs-manager/` へ降格（孤立する `catalog/.apm/agents/docs-manager.agent.md` は削除し、スキル単独で動く形へ整理）:
  - 理由: OKF / `.docs-manager-config.json` 運用が全 repo 標準にはならなかったため global 常設から外し、利用 repo だけ個別 install できるようにした。
- `terminal-browser`（`catalog/.apm/skills/terminal-browser/`）を撤去:
  - 理由: 実利用が定着せず、ブラウザ操作は `ego-browser`・`claude-in-chrome`・`browser-harness` / `agent-browser` 系に集約した。共通ガイドの「ブラウザ操作の選択」からも除外した。
- `drawio`（`optional-skills/drawio/`）を撤去:
  - 理由: 図版作成スキルとして利用予定がなくなったため削除した。
- `cccc`（`catalog/.apm/skills/cccc/`）を復元:
  - 理由: PR #280 の整理時に未参照として削除したが、関数複雑度計測スキルとして引き続き使うため git 履歴（`f8e2f03`）から圧縮版で復元した。
- 再検討するなら: `docs-manager` は全 repo で OKF 運用が広がった場合に `catalog/` へ戻す。撤去スキルは git 履歴から復元可。

## スキル 2 件の改名（2026-12-08）

- `skill-auditor` を `skill-audit` に改名した。引き続き `catalog/.apm/skills/skill-audit/` から配布する。
- `slack-app-management` を `slack-app-ops` に改名した。導入先では `jey3dayo/apm-workspace/optional-skills/slack-app-ops#main` を指定する。

## `perspective-audit` を撤去（2026-12-08）

- Status: 撤去（2026-12-08、ユーザー判断）
- 旧正本: `catalog/.apm/skills/perspective-audit/`
- 理由: スキル整理の判断で削除した。監査系スキルの棚卸しで用途が重なり、使わないと判断した。
- 確認: 撤去前に本体以外の参照が無いことを grep で確認した。
- 再検討するなら: 実利用する場面を特定してから、git 履歴から復元する。

## `docs-review` を監査形式へ移行（2026-12-08）

- Status: 形式変更（2026-12-08、ユーザー判断）
- `catalog/.apm/skills/docs-review/` に `disable-model-invocation: true` と Codex 側の `allow_implicit_invocation: false` を付け、監査系スキルと同じ user-invocable only の形式に揃えた。名前は `docs-review` のまま。
- 理由: 性質が監査（変更後のドキュメント drift 検出と更新候補の提示）であり、モデルが文脈から自動発火するより本人が叩くときだけ動く方が回しやすいため。
- 他スキルからの参照（`intake` / `todo-changelog-ops` / `agent-text-audit` / `docs-manager` の所有境界の記述）は所有関係の記録としてそのまま残す。

## 使用実績の実測に基づき show-me・review-animations・wayfinder を取り下げる（2026-12-19）

11 月 14 日〜12 月 14 日と 11 月 19 日〜12 月 19 日のどちらの期間も、`show-me`、`review-animations`、`wayfinder` の発火はそれぞれ 0 回だった。この実績をもとに、本人がこれらのスキルを APM の管理対象から外すと決めた。

`cccc`、`prepare-goal`、`unslop-ui` は引き続き標準で配布する。

## 使用実績の実測に基づき `contact-muse` を撤去（2026-12-28）

- Status: 撤去（2026-12-28、ユーザー判断）
- 旧正本: `catalog/.apm/skills/contact-muse/`
- 理由: 2026-12-28 のスキル棚卸しで、Mac の Claude / Codex ログ（11 月 28 日〜12 月 28 日）を実測したところ、発火・読み取り・送信実行のいずれも痕跡がゼロだった。新設（2026-12-16）以後の使用実績が無いため、本人が削除を決めた。
- 確認: 撤去前に本体以外の参照が無いことを grep で確認した。
- 再検討するなら: 実利用する場面を特定してから、git 履歴から復元する。
