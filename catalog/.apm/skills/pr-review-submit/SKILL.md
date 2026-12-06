---
name: pr-review-submit
description: >-
  他人の PR に GitHub レビューを提出するか、その PR の pending review を作成・追記するときに使う。自分の PR に付いた指摘への対応は `pr-followup`。
---

# PR レビューの提出

他人の PR（draft・未 assign 含む。ready 化や assign はしない）について、指摘を取捨し GitHub review として積む規則。検出自体は repo 専用スキル・組み込み `/code-review` 等に任せ、投稿を本スキルが担う。

## 1. 対象固定と収集

1. `gh pr view <n> -R <owner>/<repo> --json baseRefOid,headRefOid` で base / head SHA を固定する。
2. 検出結果とユーザーと詰めた指摘を 1 つの候補列へまとめる。

## 2. 取捨（全件に「出す: 要対応 / 任意」または「外す: 理由」を付与）

外す対象: (1) PR 以前からあり今回悪化もしていない問題（今回変更が原因なら未変更行でも残し原因差分行へ付ける） (2) コードを開いて前提未確認のもの (3) 個人規約（global AGENTS.md）のみ根拠で repo 規約に無いもの (4) 関連 issue（`gh issue list --search`）の方針・対象外と矛盾するもの (5) 同一根本原因の別指摘に吸収できるもの。

## 3. 書き換え案（構造変更を求める要対応指摘のみ）

1. 案コードと趣旨・挙動差分・懸念メモを `tmp/<pr>-review/` へ書く（PR 実装ファイルは編集しない）。
2. `orchestrator-worker`「Reviewer の tier」に従い独立 read-only Reviewer へ base/head SHA・案パス・`shasum` を渡して検証させる（要対応が残れば修正・再レビュー最大 3 回。3 回で残れば案を投稿せず報告して停止）。

## 4. review 組立と投稿（API 詳細は [references/github-review-api.md](references/github-review-api.md)）

- **文面**: 先頭に **要対応** / **任意**。指摘は常体（対話目的の構造提案のみ敬体。指摘側に「です/ます」等が混ざっていないか末尾確認）。根拠は実コード・再現・repo 契約・issue/公式 docs に絞り評価語（「大変」「ベストプラクティス」等）不使用。書き換え案は `<details>` で折り畳み検証有無を明記。review 本文に要対応件数・所在・検証状況を書く。
- 投稿手順: (1) head SHA を再取得し変化があれば §1〜§3 をやり直す (2) 既存 pending review（PR ごと 1 件上限）があれば削除前に本文と残すコメントを `tmp/<pr>-review/` へ保全。`commit_id` が現 head と違えば削除し作り直し、同じなら追記 (3) 全コメントを取得し §2 採用リストと 1 対 1 照合（path / side / 行範囲 / 本文）して過不足を解消。

## 5. 提出

- 「pending review 作って」等: `PENDING` のまま止める（提出はユーザー）。
- 「レビュー出して / 投げて」等: head SHA を再確認（変化あれば §4 やり直し）のうえ `COMMENT` で提出（`APPROVE` は「approve / 承認」明示時のみ）。提出後の `state`・`submitted_at` を取得確認し、URL・各コメント位置と要否・除外候補と理由を報告する。
