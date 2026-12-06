---
name: pr-followup
description: >-
  自分の PR に付いたレビュー指摘（人間・bot）へ応える手順（`full-stop` / `full-send` 経由の出荷で `babysit-pr` から呼ばれる場合を含む）と、
  PR をマージする前の未対応指摘の確認、「ready」と言われたときの draft 解除・レビュアー assign。
  他人の PR へのレビュー提出や pending review の作成・追記は `pr-review-submit`。
---

# PR フォローアップ

自分の PR に付いた指摘対応・返信・推敲・resolve・引き渡しの規則（スレッド取得と修正自体は `gh-address-comments`、PR 本文用スキルがあれば本文作成・更新はそちら）。

指摘対応・返信の依頼、または `full-stop` / `full-send` 経由の起動は、見えている actionable な指摘の全修正・返信・bot resolve の依頼として扱う（確認が必要なのは §1 の「確認待ち」のみ。「指摘を見て」等の読み取り依頼は §1 の仕分け報告で終える）。`full-stop` / `full-send` 経由時は commit/push 後に CI を待たず §3〜§4 を終えて CI 確認へ戻る。

## 1. 指摘を仕分ける

`gh-address-comments` で未解決スレッド・会話コメント・レビュー本文を取り、各件を分類する。

- **指摘者**: ルートコメント・会話・レビュー本文の `author { __typename login }` が `Bot` なら **bot**（`fetch_comments.py` は `login` のみのため `__typename` は GraphQL で引く）、それ以外（null 含む）は**人間**。
- 対応 4 区分: `直す`（actionable な指摘・Suggestion・軽微な命名/テスト穴）/ `見送る`（別 PR 担当・ユーザー除外指定のみ）/ `確認待ち`（指摘衝突・退行・曖昧・仕様変更 → ユーザー確認まで返信案で停止）/ `対応不要`（称賛・FYI・重複・outdated・resolved・bot 要約 → 返信しない）。

## 2. 直す

新しい commit で積み force push しない（squash merge 前提）。変更範囲のテスト・lint・typecheck を通して push する。

## 3. 返す（推敲必須）

issue / PR は本文が正本。前提修正・範囲変更・追加事実はコメントへ積まず本文をリライトする（コメントは他者対話専用）。決定根拠は残し作業ログは残さない。

`直す`（対処内容・SHA・検証結果）と `見送る`（判断・理由）の両方に返信する（スレッドは GraphQL `addPullRequestReviewThreadReply`、会話/レビュー本文指摘は会話コメント）。内容更新時は新規投稿せず既存コメントを `updatePullRequestReviewComment` / `updateIssueComment` で編集する。

- 推敲: GitHub へ出す文面（スレッド返信 1 行含む、PR 本文・コメント、issue 本文）は投稿前に共通ガイド「コミュニケーション原則」の `explain-before-shorten` → `yomiyasu` を 1 回通す（`natural-japanese` は重ねない。SHA・コマンド・数値・ファイル名は改変禁止）。
- 投稿範囲: PR のスレッド返信・会話コメント・PR 本文は推敲して投稿。issue（PR 会話除く）本文/コメント・Slack 返信は推敲下書きをチャット提示して終える（投稿はユーザー）。

## 4. resolve

- bot（修正＋返信済み）: push・返信後に `resolveReviewThread` で resolve。
- bot（見送り） / 人間: 返信で止め open のまま残す（人間スレッドの resolve 指示時は理由を伝えて確認）。報告に「人間のスレッドは未解決のまま。対応漏れではない」を添える。

## 5. マージ前の確認

マージ依頼時は `gh pr merge` の直前に必ず実行する（後から付いた bot 指摘の取りこぼし防止）。

1. §1 と同じ方法で未解決スレッド・会話コメント・レビュー本文を取り直す。
2. 未返信（最終コメントが自分以外）の指摘を §1〜§4 で処理する。
3. 修正 push したら CI pass 後に 1 へ戻る（見送り＋返信のみなら CI 待ち不要）。確認待ちが残ればマージせず報告。

## 6. ready

PR について「ready」と指示されたら（番号省略時は直前話題 → 現ブランチの `gh pr view`）、(1) レビュアー決定（指定 > CODEOWNERS / AGENTS.md / メモリ。規則なし・非該当・docs のみの変更は `gh pr ready` 前に確認）→ (2) `gh pr ready <n>` と `gh pr edit <n> --add-reviewer`（CI pending でも実行）→ (3) `gh pr view <n> --json isDraft,reviewRequests` で `isDraft: false` と assign・CI 状態を報告。
