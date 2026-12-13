---
name: cua-driver-desktop-ops
description: Cua Driver で承認カード以外の macOS GUI を操作するときに使う。
---

# Cua Driver デスクトップ操作

承認カードの検査・クリックは [承認専用セッション](../cua-driver-approval/SKILL.md#承認セッションの分離) に任せる。同じデスクトップで承認に移る前に、作業側は一般操作を終えて自分の MCP を停止する。
一般 GUI 用の manifest では、自分の承認カードを操作できるウィンドウを対象から外す。分離できなければ MCP を有効にしない。
Computer Use など manifest の制限が及ばないツールも、自己承認を防げなければ作業側に渡さない。

一般 GUI 操作には、`cua-driver skills install` で導入済みの公式パック `cua-driver` を使う。共通の操作手順は公式の `SKILL.md` と `MACOS.md` を参照する。
対象の制限と AX 観測の基本は承認スキルの [bounded manifest](../cua-driver-approval/SKILL.md#bounded-manifest) と [AX 観測](../cua-driver-approval/SKILL.md#ax-観測) を参照する。
Live2D Cubism Editor を操作するときは [ダイアログとメニューの実測メモ](references/cubism-editor.md) も読む。

## 入力先の確認と前面操作

- 入力直前に対象ウィンドウを照合する。`SecurityAgent` や `UserNotificationCenter` などのセキュリティ・同意プロンプトを検出したら、何も送らず人間に処理を任せる。誤検出の疑いがあってもキーを送らない。拒否されたらそこで終了する。
- まず背面で操作する。結果が不明なら止める。送信済みの操作は、不達でも前面化やツール変更で再試行しない。

前面操作に切り替える場合は、次の順に確認する。

1. 背面入力が届かないことを確認できた場合に限り、まだ送っていない操作を対象にする。
2. この作業で前面操作が未許可なら止めて人間に許可を求める。拒否されたら終了する。
3. 許可があれば `delivery_mode: "foreground"` で対象ウィンドウの前面化と入力を一度の呼び出しで行う。

Java 製アプリのモーダルでは背面クリックも背面キー入力も届かない例があった。Java ウィンドウには Computer Use のキー入力も届かなかった。メニュー操作には Computer Use の `menu` を併用できる場合がある。

## クリックは1回だけ

一般 GUI 操作用の `cua-driver mcp` はグローバルに登録せず、作業中だけ1プロセスを維持する。`get_window_state` と `click` は同一セッションで行い、作業終了時にプロセスを停止する。
撮影は既定で禁止し、`include_screenshot: false` で観測する。対象を AX で一意に指定できれば、公式手順の `element_token` で撮影せずにクリックする。

座標クリックにはスクリーンショットの文脈が必要。座標でしか指定できない場合は次の条件をすべて満たすときだけ押す。

1. 対象ウィンドウを限定し、撮影のたびに事前に人間の許可を得る。拒否されたら止める。
2. 同一セッションで対象を撮影する。`cua-driver call` を撮影とクリックで分けると文脈が失われ、`capture_not_found` で拒否される。
3. 対象要素の AX フレーム（論理座標）を撮影したウィンドウの原点と倍率に合わせて画像座標に換算する。クリック点が要素の枠内にあり、他のボタンから十分離れていることを確認する。
