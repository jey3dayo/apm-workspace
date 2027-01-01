---
name: pr-followup
description: >-
  自分の PR の指摘対応/返信、マージ前後の確認、「ready」で draft 解除・reviewer assign
  （`full-stop` / `full-send` 含む）。他人の PR review/pending review は `pr-review-submit`。
---

# PR フォローアップ

自分の PR の指摘対応・返信・推敲・resolve・引き渡しを扱う。取得と修正は `gh-address-comments`、PR 本文作成・更新は専用スキルがあればそちら。

指摘対応/返信依頼または `full-stop` / `full-send` 経由なら、見える actionable 指摘を全件修正・返信し bot 指摘を resolve する（確認は §1 の「確認待ち」のみ）。「指摘を見て」等の読取依頼は §1 で仕分け報告して終える。full-stop/send 経由は commit/push 後に CI を待たず §3〜§4 を終え、CI 確認へ戻る。

## 1. 指摘を仕分ける

`gh-address-comments` で未解決スレッド・会話コメント・レビュー本文を取り、各件を分類する。

- **指摘者**: ルートコメント・会話・レビュー本文の `author { __typename login }` が `Bot` なら **bot**（`fetch_comments.py` は `login` のみのため `__typename` は GraphQL で引く）、それ以外（null 含む）は**人間**。
- 対応 4 区分: `直す`（actionable な指摘・Suggestion・軽微な命名/テスト穴）/ `見送る`（別 PR 担当・ユーザー除外指定のみ）/ `確認待ち`（指摘衝突・退行・曖昧・仕様変更 → ユーザー確認まで返信案で停止）/ `対応不要`（称賛・FYI・重複・outdated・resolved・bot 要約 → 返信しない）。

## 2. 直す

新しい commit で積み force push しない（squash merge 前提）。変更範囲のテスト・lint・typecheck を通して push する。

## 3. 返す（推敲必須）

issue / PR は本文が正本。前提修正・範囲変更・追加事実はコメントへ積まず本文をリライトする（コメントは他者対話専用）。決定根拠は残し作業ログは残さない。

`直す`（対処内容・SHA・検証結果）と `見送る`（判断・理由）の両方に返信する（スレッドは GraphQL `addPullRequestReviewThreadReply`、会話/レビュー本文指摘は会話コメント）。内容更新時は新規投稿せず既存コメントを `updatePullRequestReviewComment` / `updateIssueComment` で編集する。

- 推敲: GitHub へ出す文面（スレッド返信 1 行含む、PR 本文・コメント、issue 本文）は投稿前に共通ガイド「コミュニケーション原則」の `explain-before-shorten` → `yomiyasu` を 1 回通す（SHA・コマンド・数値・ファイル名は改変禁止）。
- 投稿範囲: PR のスレッド返信・会話コメント・PR 本文は推敲して投稿。issue（PR 会話除く）本文/コメント・Slack 返信は推敲下書きをチャット提示して終える（投稿はユーザー）。

## 4. resolve

- bot（修正＋返信済み）: push・返信後に `resolveReviewThread` で resolve。
- bot（見送り） / 人間: 返信で止め open のまま残す（人間スレッドの resolve 指示時は理由を伝えて確認）。報告に「人間のスレッドは未解決のまま。対応漏れではない」を添える。

### Greptile の再採点

Greptile が入っているリポジトリだけで行う。サマリコメントに `greptile_confidence_score` マーカーがなければ何もしない。

1. §1〜§4 の対応後に、サマリコメントの Confidence Score を読む。5/5 なら何もしない。
2. 5/5 未満なら、まずそのレビューの指摘に対応する（修正、または理由を付けた返信）。
3. 修正を push した後（コード変更が要らない対応なら返信後）に、PR コメント `@greptileai review` を 1 回だけ投稿して再レビューを依頼する。
4. 再レビューでも 5/5 にならなければ繰り返さず、残りの指摘を判断材料として報告に残す。

## 5. マージ前後の確認

マージ依頼時は `gh pr merge` の直前に必ず実行する（後から付いた bot 指摘の取りこぼし防止）。

1. §1 と同じ方法で未解決スレッド・会話コメント・レビュー本文を取り直す。
2. 未返信（最終コメントが自分以外）の指摘を §1〜§4 で処理する。
3. 修正 push したら CI pass 後に 1 へ戻る（見送り＋返信のみなら CI 待ち不要）。確認待ちが残ればマージせず報告。

### マージ後のローカル同期

`gh pr merge` の後に実行する。マージ担当者は GitHub 上のマージ完了（auto-merge や merge queue の待ちは未完了。完了を確認できなければ見送って報告）を確認し、PR の base リポジトリを指す remote（通常 `origin`）を `git fetch <remote> <base>` してから、`git worktree list` でマージ先ブランチを checkout している worktree を確認する。その worktree の追跡ファイルに未コミット変更・ローカル独自コミットがなく、他の作業が使用中でなく、更新対象と衝突する未追跡ファイルがなく、`<remote>/<base>` に対して遅れのみなら `git -C <worktree> merge --ff-only <remote>/<base>` で追従する。該当 worktree がなければ見送る。ブランチ切り替え・変更の退避や破棄はしない。同期結果または見送り理由を報告する。main checkout の既定ブランチ同期は `git-worktree`「After the PR Merges」に従う。

## 6. ready

PR について「ready」と指示されたら（番号省略時は直前話題 → 現ブランチの `gh pr view`）、(1) レビュアー決定（指定 > CODEOWNERS / AGENTS.md / メモリ。規則なし・非該当・docs のみの変更は `gh pr ready` 前に確認）→ (2) `gh pr ready <n>` と `gh pr edit <n> --add-reviewer`（CI pending でも実行）→ (3) `gh pr view <n> --json isDraft,reviewRequests` で `isDraft: false` と assign・CI 状態を報告。
