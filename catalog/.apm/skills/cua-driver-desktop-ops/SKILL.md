---
name: cua-driver-desktop-ops
description: Cua Driver で macOS のデスクトップ GUI を操作するときに使う（承認カードを除く）。
---

# Cua Driver デスクトップ操作

承認カードの判定・背面クリックは [cua-driver-approval](../cua-driver-approval/SKILL.md) に任せる。
それ以外の GUI 操作には、`cua-driver skills install` で導入済みの公式パック `cua-driver` を使う。
共通の操作手順は公式の `SKILL.md` と `MACOS.md`、対象の制限と AX 観測の基本は `cua-driver-approval` を参照する。
Live2D Cubism Editor を操作するときは [ダイアログとメニューの実測メモ](references/cubism-editor.md) も読む。

## 入力先と停止条件

- 入力直前に対象ウィンドウを照合する。`SecurityAgent` や `UserNotificationCenter` などのセキュリティ・同意プロンプトを検出したら、何も送らず人間に処理を任せる。誤検出の疑いがあってもキーを送らない。拒否されたらそこで終了する。
- まず背面で操作する。Java 製アプリのモーダルでは背面クリックも背面キー入力も届かない例があった。結果が不明なら止める。送信済みのクリックは、不達でも前面化やツール変更で再試行しない。
- 背面入力が届かないと確認できたら、まだ送っていない操作に限り前面操作を検討する。この作業で前面操作が未許可なら止めて人間に許可を求める。許可があれば `delivery_mode: "foreground"` で対象ウィンドウの前面化と入力を一度の呼び出しで行う。
- Java ウィンドウには Computer Use のキー入力も届かなかった。メニュー操作には Computer Use の `menu` を併用できる場合がある。

## クリックは1回だけ

作業中は `cua-driver mcp` を1プロセスだけ維持し、`get_window_state` と `click` を同一セッションで行う。
撮影は既定で禁止し、`include_screenshot: false` と `tree_format: "elements"` を指定して AX 要素の `frame` を確認する。対象を一意に特定できなければ止める。
対象が `element_token` で操作できる場合は公式手順に従い、撮影せずにクリックする。

座標クリックは、送信前にトークンで操作できないと分かり、対象要素の AX フレームを取得できた場合に限る。
フレームがなければ撮影せずに止める。フレームがあってもスクリーンショットの文脈が必要なため、次の条件をすべて満たすときだけ押す。

1. 対象ウィンドウを限定し、撮影のたびに事前に人間の許可を得る。拒否されたら止める。
2. 同一セッションで対象を撮影する。`cua-driver call` を撮影とクリックで分けると文脈が失われ、`capture_not_found` で拒否される。
3. 対象要素の AX フレーム（論理座標）を撮影したウィンドウの原点と倍率に合わせて画像座標に換算する。クリック点が要素の枠内にあり、他のボタンから十分離れていることを確認する。
