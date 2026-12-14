---
name: polish
model: sonnet
context: fork
agent: implementer
background: false
description: >-
  PR 前の差分を整えるときに使う（「PR 前に差分を整えて」「PR 前の diff を polish して」など）。
  diff を base と比較し、追加・変更行だけ共有ガイドと repo の `AGENTS.md` / `CLAUDE.md` に沿って整える。
argument-hint: "[base-ref] [files...] [intent]"
---

# Polish

このブランチの **追加・変更行だけに全観点を適用して直す**。共通ガイド「禁止事項」「ファイル操作原則」と repo の `AGENTS.md` / `CLAUDE.md` も守る。

対象外: lint/format/test の DoD ループ、再利用・効率・altitude（`/simplify`）、既存コードも含むコメント/suppression 全件監査（`no-comments` / `comment-sicko`。Claude/Cursor のみ、Codex 不可）。コメント関連は追加・変更行の圧縮・suppression のみ扱い、衝突時は `no-comments` 優先。base 以前の行は触らず報告する。

## 1. 範囲確定

base を上から順に解決（trunk 候補は `origin/HEAD`・`origin/develop`・`origin/main`・`origin/master` のうち `git rev-parse --verify` が通るもの）:

1. 引数先頭（`git rev-parse --verify` が通れば base-ref、通らなければ対象ファイル）
2. `gh pr view --json baseRefName -q .baseRefName`
3. HEAD が trunk 候補上なら `@{upstream}`（未設定なら `HEAD`）
4. それ以外は `git rev-list --count origin/<候補>..HEAD` が最小の候補

ARGUMENTS にファイル指定があればそれに限定し、未指定時は共有ツリーで他セッション変更と判別できないファイルを触らず報告へ回す。対象は `git diff "$(git merge-base <base> HEAD)"`（未コミット含む）＋ `git status --porcelain` の `??`。

- `.env*` 保護: diff 本文を出す前に `git -C "$(git rev-parse --show-toplevel)" diff --name-only "$(git merge-base <base> HEAD)"` と `ls-files` を確認し、追跡済みテンプレート（`.env.example` 等）以外の `.env*` は本文を読まずファイル名だけ報告する（未コミットは `atomic-commit`、コミット済みはユーザーへ）。
- diff が空なら「対象なし」で終了。

## 2. 観点全件を適用（追加行のみ、1 観点ずつ確認）

- コメント: 新規・変更コードにコメントを入れず、触った範囲で古くなったコメントは一緒に消す（既存コードの一括削除はしない）。Why・履歴・案比較は PR 本文 / 設計文書 / ADR へ置く。`apm.yml` 等の設定コメントは契約・制約・恒常的理由に限り、一時説明・変更履歴・作業メモ・AI 指示を置かない。
- テスト: 実装をなぞる assertion・根拠のない呼び出し回数/順序/version 固定・ケース間の重複検証を整理し、振る舞い・業務ルール・外部契約を検証する（契約としての固定はテスト名へ根拠）。
- テスト（データ鏡写し）: 定数・baseline・カタログ値のリテラル固定（データ更新と同じ diff でリテラルだけ追随変更されるもの）は、出力形式・照合仕組み・不変条件の検証へ落とす（受理/拒否境界・独立データ源整合・外部契約・固定入力再現性・AGENTS.md 指定の対更新は維持。base から在る assertion は消さず形へ落とすか報告）。
- lint disable: `eslint-disable` / `biome-ignore` / `@ts-ignore` / `@ts-expect-error` / `noqa` / `#[allow(` は設定側ルール調整や型エラー根本修正へ移す（1 箇所だけの真の例外と負例テストの拒否保証は維持し、理由は PR 本文へ）。
- YAML 内ロジック: K8s マニフェスト・CI の `run:` 等に数行超のロジックがあれば、スクリプトへ切り出して lint 対象にする。
- 型逃げ: `: any` / `<any>` / `as X`（`as const` 除く）/ 非 null `!` は narrowing・型定義修正・外部境界の schema 検証へ直す。
- エラー握りつぶし: 空 `catch`・`.catch(() => {})`・`except: pass`・結果破棄・境界外のログのみ続行を、境界処理＋意味ある伝播へ直す。
- 過剰な差分: 呼び出し元・使用分岐とも 1 つの helper/option 引数、未使用 export/props/購読/翻訳キー、テスト専用 helper・再 export、無関係な drive-by 変更、将来用途だけの抽象化を inline 化または削除（公開 API・動的参照・副作用を確認。無関係な改善は別 PR へ）。
- 回帰テスト: 修正前に狙った症状で失敗し修正後に成功することを確認する（旧版実行不可なら限定故障注入、未確認なら限界報告。別理由の red は不可。固定 SHA の隔離 fixture で行い、共有ツリーや `main` を戻さない）。
- 不要ファイル: 要求のない新規 `*.md`・`tmp/`・`plans/` は削除候補として報告し削除判断は親へ渡す。

判定に迷った箇所は直さず報告へ回す。

## 3. 軽い確認と報告

touched file の format と関連テストのみ実行する（full gate は親/ユーザーが実施）。commit / push / PR は行わず（commit は `atomic-commit`、push は呼び出し元、PR は `file-pr` が担当）、次を報告する: base ref（解決段）と対象ファイル数 / 観点ごとの修正・維持件数と理由 / 未判断箇所 / diff 外の既存違反 / 全件監査が要る場合の `no-comments` 提案（残した例外が再判定される旨を添える）/ 回帰テスト red→green 未確認の旨。
