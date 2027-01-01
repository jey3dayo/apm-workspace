---
name: apm-deploy-verify
model: haiku
context: fork
agent: implementer
background: false
description: >-
  APM workspace の「検証して」「配布一致を確認して」依頼で full source
  validation、docs/skill の `--light` checks、配布比較を行う。変更判断は
  `apm-usage`。配布はせず、既定は check のみ。整形は `--format` 明示時に限る。
---

# APM Deploy Verify

標準モードは全体、`--light` は対象を絞って検証する。どちらも既定では作業ツリーを書き換えない。配布比較は source 条件を満たす場合のみ行う。配布手順は [runbook](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md)。

## 共通の作業場所と対象指定

- `<checkout>` は現在の作業ツリー。ただし `git -C <checkout> rev-parse --path-format=absolute --git-common-dir` が primary checkout の `.git`（`~/src/github.com/jey3dayo/apm-workspace/.git`）と一致しなければ primary checkout を使う。一致時の作業ルートは `git -C <checkout> rev-parse --show-toplevel`。
- 全コマンドを `<checkout>` で実行する。結果は標準出力・標準エラーで確認し、作業ツリーにログを作らない。
- 標準モードの位置引数は skill ID。省略時は作業ツリーの差分から選ぶ。削除済み skill は `--removed <skill-id>` を指定し、base があれば削除前の存在も確認する。
- `--light` は `--base <ref>` と対象を取る。対象は catalog/workspace-only skill ID または `AGENTS.md`、`README.md`、`docs/*.md`、`docs/**/*.md`。skill ディレクトリ内なら Markdown 以外も可。対象省略時は base との差分に staged/unstaged/untracked のパスを加える。
- base 省略時は `origin/main`、なければ `--base <ref>` が必要。clean post-distribution checkout では差分がないため配布確認する ID を明示する。
- 例: `apm-deploy-verify --light apm-usage apm-deploy-verify` は指定した catalog skill を確認し、pin 一致の clean primary checkout なら両配布先も比較する。

## 標準モード: full source validation

既定では `mise -C <checkout> run check` のみを実行する。整形違反も含め、失敗したら修正せずに停止して報告する。

`--format` を明示した場合のみ、検証の前に `mise -C <checkout> run format` を実行する。対象 ID にかかわらず checkout 全体を整形するため、`--light` との併用時や呼び出し元から別の checkout に切り替わる場合は実行前に停止する。整形に失敗したら検証に進まない。

その後、[共通の配布比較](#共通の配布比較)へ進む。

## `--light`: docs / skill focused verification

配布前の feature worktree / 配布後の primary checkout で使える。`mise run format`、`mise run check`、Bats は実行しない。現ツリーを検証し、deployed pin を推測して source-only 差分を配布済みと扱わない。

1. [共通の作業場所と対象指定](#共通の作業場所と対象指定)に従い、base・対象を確定する。committed/staged/unstaged/untracked の add/change/delete と base 上の削除を含める。選択 skill 内の全 Markdown を format check に含める。対象外のパスがあれば停止し標準モードを案内する。
2. `<checkout>` で `git diff --check <resolved-base>...HEAD` と `git diff --check`、`git diff --cached --check` を実行する
3. 現存する対象 Markdown を `mise -C <checkout> exec -- prettier --check --log-level warn <files>` で確認する。catalog skill の現存するパスでは `mise -C <checkout> exec -- tsx scripts/replace-bold-headings.ts <paths...> --dry-run` も実行する。
4. catalog skill の変更では、存在する影響ディレクトリに `mise -C <checkout> exec -- tsx scripts/lint-frontmatter.ts <skill-dirs...>` と `mise -C <checkout> exec -- tsx scripts/lint-catalog-leaks.ts <skill-dirs...>` を実行する。skill 追加/削除時は `mise -C <checkout> run validate:catalog` も実行する。
5. source checks 後、対象 skill ID がある場合は [共通の配布比較](#共通の配布比較)へ進む

## 共通の配布比較

両モードとも workspace-only skill では `.claude/skills/<id>` と `.agents/skills/<id>` の `readlink -f` が同じ絶対 workspace-only source のパスに解決し、その source に `SKILL.md` があることを確認する。以下の比較は catalog skill のみ。

配布比較は、`<checkout>` が `~/src/github.com/jey3dayo/apm-workspace` の clean `main` checkout で、`~/.apm/apm.yml` の先頭行が次の形式と完全一致し、`<sha>` が `<checkout>` の `HEAD` と一致する場合のみ実行する:

```text
# Rendered by scripts/native.sh from apm.yml with this repository pinned at <sha>. Do not edit; re-render.
```

`head -1 ~/.apm/apm.yml` と `git -C <checkout> rev-parse HEAD` で確認する。header/SHA 不一致、feature worktree、dirty tree なら比較を skipped とし、source validation は報告する。

Claude Code 専用の `memory-audit` は `catalog/claude-skills/.apm/skills/memory-audit` と `~/.claude/skills/memory-audit` の再帰一致を確認する。`~/.agents/skills/memory-audit` は symlink も含め存在しないことを確認し、共有元からの削除として扱わない。

共有 catalog の source に skill ディレクトリがある場合は、対象ごとに 3 つの配布先を再帰比較する:

```bash
diff -rq <checkout>/catalog/.apm/skills/<skill> ~/.claude/skills/<skill>
diff -rq <checkout>/catalog/.apm/skills/<skill> ~/.agents/skills/<skill>
diff -rq <checkout>/catalog/.apm/skills/<skill> ~/.gemini/config/skills/<skill>
```

- 再帰比較で 3 つの配布先がすべて存在し、`SKILL.md`、`references/`、assets、追加・削除ファイルを含め source と一致することを確認する。
- source ディレクトリがなく base に存在する場合は削除扱い。clean post-distribution では `--removed <skill-id>` を明示し、`[ ! -e ~/.claude/skills/<skill> ] && [ ! -L ~/.claude/skills/<skill> ]` と `[ ! -e ~/.agents/skills/<skill> ] && [ ! -L ~/.agents/skills/<skill> ]` と `[ ! -e ~/.gemini/config/skills/<skill> ] && [ ! -L ~/.gemini/config/skills/<skill> ]` を確認する。
- catalog skill の配布比較を行った後に負の条件を確認する: `[ ! -e ~/.config/opencode/skills ]`, `[ ! -e ~/.config/opencode/agents ]`, `! grep -qx '  - opencode' <checkout>/apm.yml`

## 報告

- モード、整形の実施有無、`<checkout>`、base、対象のパス・ID、実行コマンドと結果を報告する。
- 比較時は pin 根拠と skill ごとの全ファイル一致/不一致を報告し、skip 時は満たさなかった primary/branch/clean/header/pin 条件を示す。
- 失敗を自分で修正しない。
