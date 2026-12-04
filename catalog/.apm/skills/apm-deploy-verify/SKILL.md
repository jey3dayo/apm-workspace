---
name: apm-deploy-verify
model: haiku
context: fork
agent: implementer
background: false
description: >-
  APM workspace の checkout で catalog を変更した後の機械的な検証一式（format / check /
  配布先の内容一致）を実行する。
  「検証して」「配布一致を確認して」で使う。配布そのものは実行しない（配布は docs/native-distribution.md の B）。
  何を変更するか・どこが正本かの判断は apm-usage が正本。本スキルは実行と結果報告だけを担う。
---

# APM Deploy Verify

catalog 変更後の機械検証を担う。設計判断・修正方針・配布本体（`docs/native-distribution.md` B）は呼び出し元の担当で、手順 3 の配布一致は B6 後に確認する。

- 対象 checkout: cwd によらず常に `~/src/github.com/jey3dayo/apm-workspace`（以下 `<checkout>`、`<catalog>` は `<checkout>/catalog`）。全コマンドは `cd <checkout>` で実行する
- 対象 skill 特定: fork 実行で会話履歴は見えないため、ARGUMENTS があればそれ、無ければ `git -C <checkout> status --short` / `git -C <checkout> diff` から決める
- ログと終了コード: ログは `<checkout>/tmp/` のみ。`tee` 併用時は `set -o pipefail` を立てる（zsh では `PIPESTATUS` が空で `pipestatus` を使う）

## 手順

1. `mise -C <checkout> run format` → `mise -C <checkout> run check`。失敗したら即停止しログを返す
2. 配布済みかを呼び出し元に聞かず実体比較で判定する:

   ```bash
   head -1 ~/.apm/apm.yml
   git -C <checkout> rev-parse HEAD
   ```

   1 行目 `# Rendered by scripts/native.sh ... pinned at <sha>. ...` の `<sha>` が `HEAD` と一致しなければ（別形式含む）、両方の値を添えて「配布前のため未実行」と報告して終了する。

3. 変更 skill ごとに配布一致を確認する:

   ```bash
   diff -rq ~/.claude/skills/<skill> ~/.agents/skills/<skill>
   diff -q <catalog>/.apm/skills/<skill>/SKILL.md ~/.claude/skills/<skill>/SKILL.md
   ```

   - workspace-only skill（`.apm/skills/<id>`）は上を使わず、`.claude/skills/<id>` と `.agents/skills/<id>` が symlink で `readlink -f` がどちらも `.apm/skills/<id>` の絶対パスと一致し、`SKILL.md` が存在することを確認する
   - opencode は `.claude/skills` / `~/.agents/skills` を読むため、上の `~/.agents/skills` 一致が canonical skills face の検証を兼ねる。続けて負の条件を確認する:

   ```bash
   # 二重配布・agents face opt-out（Claude形式はopencode起動失敗・codex無視）・opencode target再混入の防止
   [ ! -e ~/.config/opencode/skills ]
   [ ! -e ~/.config/opencode/agents ]
   [ ! -e ~/.codex/agents ]
   ! grep -qx '  - opencode' apm.yml
   ```

対象外: `mise -C <checkout> run doctor` は `apm-usage` の管轄。

## 報告

- 実行コマンドと結果（通過 / 失敗）、skill ごとの一致 / 不一致を実体確認の根拠付きで列挙する
- 失敗があっても自分で修正せず、失敗ログをそのまま返す
