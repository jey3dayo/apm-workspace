# Skill Inventory

スキル・MCP の配置レーン一覧。使い分けと競合検証は [`skill-overlaps.md`](skill-overlaps.md)、残作業は [`todo.txt`](../todo.txt)、採用・撤去理由は [`package-decisions.md`](package-decisions.md) を参照。

## レーン一覧

- **global（外部）** (`apm.yml` `dependencies.apm` / `apm.lock.yaml`): 横断外部スキル。全 repo 自動 rollout。名前は転記せず manifest / lock を直接確認する。
- **global（自作 [catalog](../catalog/README.md)）** (`catalog/.apm/skills/**`): 個人の横断ワークフロー。全 repo 自動 rollout。名前はディレクトリで直接確認する。
- **Claude Code 専用** (`catalog/claude-skills/.apm/skills/memory-audit/`): Claude の自動メモリ用。共有スキルとしては配布しない。
- **global MCP** (`apm.yml` `dependencies.mcp`): `native:sync` が Cursor `~/.cursor/mcp.json` を含む各ホストへ配布（手編集非前提。[経緯](package-decisions-packages-and-mcp.md#cursor-user-scope-mcp-cursormcpjson)）。
- **host-local MCP** (`mise.toml` + `scripts/apm-workspace.sh`): `mise bootstrap` で整合を取る（ランタイム設定は手編集しない）。
- **workspace-only** (`.apm/skills/**`): この workspace 内の symlink bridge のみ。
  - `agent-curation`（エージェント定義・採用記録。共通 `catalog/.apm/agents/`、target 別 `catalog/agents/{claude,cursor}/.apm/agents/`）、`find-skills`（スキル探索）。
- **manual** (`manual-skills/.apm/skills/**`): 上流から直接 APM 依存として導入できない、来歴付きコピーの配布レーン。[manual-skills パッケージ](../manual-skills/README.md)で全 repo に配布する。
  - パッケージの不備や上流の退役に伴うコピー、記事由来のコピーは、上流の原意を保つ取り込み調整にとどめる限り manual で扱う。独自の仕様・運用を継続保守する場合は catalog へ昇格する。
  - `gh-address-comments`・`gh-fix-ci`（OpenAI 由来退役コピー）、`explain-before-shorten`（Zenn 記事の `SKILL.md` を取り込み、3 点だけローカル調整。来歴は `manual-skills/upstreams/explain-before-shorten/PROVENANCE.md`）。
- **optional** (`optional-skills/<id>/**`): [導入手順](../optional-skills/README.md)に従い、利用するリポジトリごとに個別の ref を指定する。
  - `google-forms-survey-builder`（例: `tech-talks`）、`slack-app-ops`（Slack App repo）、`scheduled-audit-ops`（`docs/prompts/config.toml` を持つ repo）、`review-board`（UI レビューレーン）、`docs-manager`（`.docs-manager-config.json` を使うリポジトリでの OKF / YAML フロントマター、タグ、文書サイズ、リンクの検証）。
- **private** (`private-skills/.apm/skills/**`, gitignored、正本 `github.com/jey3dayo/private-skills`): native 非配布、consumer `~/.apm/skills/` へ配置。
  - `work-reports`, `work-log-maintenance`（社内情報を含むため分離）。
- **repository-local**（各 repo の `apm.yml`）: ランタイム・認証・ブラウザ依存のもの。一覧の複製は置かず `ghq list -p` で各 repo の `apm.yml` を確認する。
  - 移管済み: `internal-api-a`〜`d`（会社マーケット `plugins/service-integrations/<id>` ref を repo-local 導入）。
- **APM 外**: `aws-credential-helper`（2026-10-19 に APM の管理対象から外し、会社マーケットプラグイン管理へ一本化）。`<work-marketplace>` の `plugins/service-integrations/<id>` を plugin として有効化しているものも同じ扱い（有効化の場所と APM へ移す場合の形は [`package-decisions-packages-and-mcp.md`](package-decisions-packages-and-mcp.md#会社マーケットの-service-integration-plugin-を-apm-の外で管理する2026-12-08)）。

## 更新ルール

レーン変更、optional / manual / private の出入り、repo-local 移管時のみ更新（global の追加・撤去だけでは触らない）。移管手順は `apm-usage` の Install Gate に従う（catalog からの移管は Migration Gate、manual からの昇格は Fast Path 8、global 外部依存の撤去は Fast Path 9）。
