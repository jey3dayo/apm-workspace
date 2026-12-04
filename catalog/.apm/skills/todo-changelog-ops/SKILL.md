---
name: todo-changelog-ops
description: >-
  Decide where a task belongs (todo.txt / issue / docs / TODO.md), and maintain a
  repository's TODO.md and CHANGELOG.md: add, close or prune TODO entries, move
  landed work (from TODO.md, todo.txt, issues or PRs) into CHANGELOG, and set up
  tracking in a repo with none. Release version sections belong to the release
  workflow. For CHANGELOG.md, this skill owns maintenance; see the owner
  table in the body for validation (docs-manager) and drift detection (docs-review).
---

# TODO / CHANGELOG Ops

外部トラッカーなしで作業を追跡するローカル標準。`TODO.md` が未完了、`CHANGELOG.md` が完了済みを持つ。

## 置き場の振り分け

`todo.txt` や GitHub Issues を併用するリポジトリでは、寄せる前に次で振り分ける。

1. 完了したら消えていい単発タスク → `todo.txt`（`tuxedo`）
2. 経緯・判断理由・議論を辿りたいもの → GitHub Issues（`todo.txt` から `note:<issue URL>` 参照可）
3. 恒常的に参照するルール・手順 → `docs/` / `AGENTS.md` 系
4. 上記を使わないリポジトリ → `TODO.md` + `CHANGELOG.md`

`todo.txt` の項目が設計判断を要するほど育ったら issue へ昇格し、`todo.txt` 側は閉じるか削除して一本化する。

## 書式と TODO 必須項目

書式は標準化しない。既存ファイルの書式に合わせ、必須項目が読み取れることだけを要求する。

| 項目   | 意味                                                                           |
| ------ | ------------------------------------------------------------------------------ |
| 優先度 | リポジトリ定義の記号（未運用なら省略可）                                       |
| 対象   | write scope（触るファイル・ディレクトリ・リソース）                            |
| 検証   | 完了条件（code audit / focused test / manual verification / CI gate のどれか） |
| 起票日 | `YYYY-MM-DD`                                                                   |

- 判断理由・計測結果が本体の項目は要約せず散文で残す
- 検証手段が無い懸念は起票しない。既存項目と重なるものは新規追加せず検証条件へ統合する

## CHANGELOG の担当と 2 モード

| やりたいこと                         | 使うスキル                         |
| ------------------------------------ | ---------------------------------- |
| エントリの追加・移動・整理（保守）   | `todo-changelog-ops`（このスキル） |
| 書式・リンク・frontmatter の規則検証 | `docs-manager`                     |
| 変更後の陳腐化検出                   | `docs-review`                      |

1 リポジトリ 1 モードで、本文は日本語・過去形・利用者/運用者視点の結果を書く（実装手段やファイル名を主語にしない）。

- `versioned` — リリース版があるリポジトリ。[Keep a Changelog](https://keepachangelog.com/) の `## [Unreleased]` 配下に `### Features` / `### Bug Fixes` / `### Documentation` / `### Maintenance` で積む（バージョン節の切り出しはリリース手順の担当）
- `dated` — 継続デプロイのリポジトリ。`## YYYY-MM-DD — 一行要約` を新しい順に積む

## 追加・完了・棚卸し

### 追加

既存項目へ統合できないことを確認し、該当セクションへ必須項目と起票日を添えて追加する（セクション新設は無いときだけ）。

### 完了して CHANGELOG へ移す

管理元（`todo.txt` / `TODO.md` / Issue / PR）を問わず、実装が landed したら 1 エントリ書く（着手中・検証待ちは残す）。

1. 元の置き場を閉じる（`TODO.md` は削除〔親へ寄せるなら検証観点を移してから削除〕、`todo.txt` は `done` → `archive`、Issue はクローズ、PR は merge で完了）
2. モードに従って 1 エントリ追加（Issue / PR 起点は `#12` 番号を添える）
3. 利用者に見えない内部変更だけは CHANGELOG に書かず閉じ、理由をコミットメッセージに残す

### 棚卸し

- 経過日数は review pressure であり自動降格しない。着手・分割・理由付き降格を選び、据え置くなら最終レビュー日と理由を追記する
- 肥大化時は降格前に恒久ルールか確認し、ルールなら `CLAUDE.md` / `.claude/rules/` へ移して TODO から消す
- 完了記録を根拠にする前に現物で成立しているか確認する（部分完了で閉じられていることがある）
- glob / grep が空を返したら不存在と断定せずパターン違いを疑い、`git ls-files` で実パスを確認する

## リポジトリ固有の拡張

パーサ・export スクリプト・優先度 taxonomy・shard 計画があるリポジトリではそちらが正本。作業前に `CLAUDE.md`・`.claude/rules/`・`TODO.md` 冒頭メモを確認し、食い違えばリポジトリ側に従う。
