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
- まず背面で操作する。Java 製アプリのモーダルでは背面クリックも背面キー入力も届かない例があった。結果が不明なら止める。
- 背面入力が届かないと確認できたら、この作業で前面操作を許可されているか確認する。未許可なら操作を止めて人間に許可を求める。許可がある場合だけ対象ウィンドウを前面化し、フォーカスを確認してから `foreground` で操作する。
- Java ウィンドウには Computer Use のキー入力も届かなかった。メニュー操作には Computer Use の `menu` を併用できる場合がある。

## クリックは1回だけ

1. Cua Driver の `click` にはスクリーンショットの文脈が必要だが、撮影は既定で禁止する。対象ウィンドウを限定し、撮影のたびに事前に人間の許可を得る。許可がなければ撮影もクリックもしない。
2. 作業中は `cua-driver mcp` を1プロセスだけ維持し、同一セッションで `get_window_state` による撮影から `click` まで行う。`cua-driver call` を分けると文脈が失われ、`capture_not_found` で拒否される。
3. 対象要素の AX フレーム（論理座標）を撮影したウィンドウの原点と倍率に合わせて画像座標に換算する。クリック点が要素の枠内にあり、他のボタンから十分離れていると確認できた場合だけ1回押す。前面化やツールの切り替え後も同じクリックを再試行しない。
