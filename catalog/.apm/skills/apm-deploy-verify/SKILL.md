---
name: apm-deploy-verify
model: haiku
context: fork
agent: implementer
background: false
description: >-
  APM workspace の full source validation と、docs / skill に絞る --light verification を実行する。
  「検証して」「配布一致を確認して」で使う。配布そのものは実行しない。
  何を変更するか・どこが正本かの判断は apm-usage が正本。本スキルは検証と結果報告だけを担う。
---

# APM Deploy Verify

標準モードは full source validation、`--light` は docs / skill の read-only focused verification に使う。配布比較はどちらのモードでも source 条件がそろう場合だけ行う。配布手順は [runbook](https://github.com/jey3dayo/apm-workspace/blob/main/docs/native-distribution.md) を参照する。

## 共通の作業場所と対象指定

- `<checkout>` は apm-workspace の現在の作業ツリー。`git rev-parse --path-format=absolute --git-common-dir` が primary checkout（`~/src/github.com/jey3dayo/apm-workspace`）と一致する場合は `git rev-parse --show-toplevel` を使う。それ以外の cwd から呼ばれた場合は primary checkout を使う
- 全コマンドは `<checkout>` を cwd として実行する。ログが必要なら `<checkout>/tmp/` に置く。`tee` 併用時は `set -o pipefail` を立てる（zsh では `PIPESTATUS` でなく `pipestatus`）
- 標準モードの ARGUMENTS は確認対象 skill ID。省略時は現在の作業ツリーの git 差分から求める。削除済み catalog skill は `--removed <skill-id>` で指定し、base があれば削除前にその ID が存在したことも確認する
- `--light` は `--base <ref>` と対象を受け取れる。対象は catalog skill ID、workspace-only skill ID、または `AGENTS.md`、`README.md`、`docs/*.md`、`docs/**/*.md` の path。skill directory 内の変更は Markdown 以外のファイルも許可する。省略時は base との差分に staged / unstaged / untracked paths を加えて求める
- `--base <ref>` がなければ存在する `origin/main` を使う。`origin/main` がない場合は `--base <ref>` を指定する
- post-distribution の clean primary checkout では git 差分が無いため、配布確認する skill ID を明示する。削除 skill は `--removed <skill-id>` で指定する
- 例: `apm-deploy-verify --light apm-usage apm-deploy-verify` は指定 skill を focused check し、配布 pin が一致する clean primary checkout なら両配布先も確認する

## 標準モード: full source validation

対象 source に対して次を実行し、失敗した時点で停止する。これらは呼び出し元の現在の worktree で実行し、pre-PR source validation も行う:

1. `mise -C <checkout> run format`
2. `mise -C <checkout> run check`

その後、[共通の配布比較](#共通の配布比較)へ進む。

## `--light`: docs / skill focused verification

`--light` は配布前の feature worktree と配布後の primary checkout の両方で使える。`mise run format`、`mise run check`、Bats は実行しない。現在の作業ツリーを検証し、deployed pin を推測して source-only 差分を配布済みと扱わない。docs paths は Markdown のみとする。

1. `<checkout>` と対象 paths を確定する。`--base <ref>` があれば使い、なければ存在する `origin/main` を使う。base との committed diff、staged / unstaged diff、untracked files を含め、削除・追加・変更をすべて対象にする。選択した skill ID は source directory 全体を対象とし、その下の全 Markdown files を source format checks に加える。deletion は base にあった source directory の削除として記録する。対象外の path があれば停止して標準モードを案内する
2. `<checkout>` で `git diff --check <resolved-base>...HEAD` と `git diff --check`、`git diff --cached --check` を実行する
3. 対象のうち現存する Markdown files を `mise -C <checkout> exec -- prettier --check --log-level warn <files>` で確認する。catalog skill の対象パスが現存する場合は `mise -C <checkout> exec -- tsx scripts/replace-bold-headings.ts <paths...> --dry-run` も実行する
4. catalog skill に変更があれば、存在する影響 skill directories に対して `mise -C <checkout> exec -- tsx scripts/lint-frontmatter.ts <skill-dirs...>` と `mise -C <checkout> exec -- tsx scripts/lint-catalog-leaks.ts <skill-dirs...>` を実行する。skill の追加・削除では `mise -C <checkout> run validate:catalog` も実行する
5. workspace-only skill は配布面を比較せず、該当する `.claude/skills/<id>` と `.agents/skills/<id>` symlink の link target と `SKILL.md` の存在を確認する
6. source checks 後、対象 skill IDs がある場合は [共通の配布比較](#共通の配布比較)へ進む。docs paths だけなら配布比較は不要

## 共通の配布比較

標準・`--light` の source checks 後に共通で適用する。対象 catalog skill ID がない docs-only changes は配布先を持たないため比較しない。

配布比較は `<checkout>` が `~/src/github.com/jey3dayo/apm-workspace` と同じ primary checkout で、branch が `main`、working tree が clean であり、さらに `~/.apm/apm.yml` の先頭行が次の形式と完全一致して、`<sha>` が `<checkout>` の `HEAD` と一致する場合だけ実行する:

```text
# Rendered by scripts/native.sh from apm.yml with this repository pinned at <sha>. Do not edit; re-render.
```

`head -1 ~/.apm/apm.yml` と `git -C <checkout> rev-parse HEAD` で確認する。別形式の header、別 SHA、feature worktree、dirty tree では比較を skipped と報告し、source validation の結果はそのまま報告する。

source に skill directory がある場合は、対象ごとに両方の配布先を再帰比較する:

```bash
diff -rq <checkout>/catalog/.apm/skills/<skill> ~/.claude/skills/<skill>
diff -rq <checkout>/catalog/.apm/skills/<skill> ~/.agents/skills/<skill>
```

- 再帰比較は `SKILL.md`、`references/`、assets、および追加・削除されたファイルを含む。両方の配布先ディレクトリが存在し、source と一致することを確認する
- source directory がなく、base に同 skill がある場合は削除として扱う。clean post-distribution checkout では base に削除前の内容がない場合があるため、削除 ID は `--removed <skill-id>` で明示する。`[ ! -e ~/.claude/skills/<skill> ] && [ ! -L ~/.claude/skills/<skill> ]` と `[ ! -e ~/.agents/skills/<skill> ] && [ ! -L ~/.agents/skills/<skill> ]` を確認する
- catalog skill の配布比較を行った後に負の条件を確認する: `[ ! -e ~/.config/opencode/skills ]`, `[ ! -e ~/.config/opencode/agents ]`, `[ ! -e ~/.codex/agents ]`, `! grep -qx '  - opencode' <checkout>/apm.yml`
- workspace-only skill (`.apm/skills/<id>`) は native 配布比較の対象外。両ランタイムの symlink があり、`readlink -f` の結果が同じ workspace-only source の absolute path と一致し、`SKILL.md` があることを確認する

## 報告

- 実行モード、`<checkout>`、base ref、対象 paths / skill IDs、実行コマンドと結果を報告する
- 配布比較を行った場合は pin 一致根拠と skill ごとの再帰一致 / 不一致を列挙する。追加・削除・`references/` を含む全ファイルの比較結果を含める
- 配布比較を skip した場合は primary / branch / clean state / header / pin のどの条件によるかを報告する
- 失敗があっても自分で修正しない
