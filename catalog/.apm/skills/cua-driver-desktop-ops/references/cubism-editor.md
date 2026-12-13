# Live2D Cubism Editor 5.3.05（Java）での実測

Bundle ID は `com.live2d.cubism.CECubismEditorApp`。ボタンの位置は照合の手掛かりに使う。

## メッシュの自動生成

このダイアログに OK ボタンがないのは仕様。[公式手順](https://docs.live2d.com/cubism-editor-manual/mesh-edit/) に従い、「設定」内のテキスト欄をクリックして Enter で適用する。
適用後もダイアログは開いたままなので、メインウィンドウのキャンバスでメッシュを確認する。閉じるときは右上の × を使う。

## 起動とウィンドウ操作

- スタート画面で「FREE版として起動」を選ぶと「確認」ダイアログが開く。OK は右側にある。
- 「モデル設定」は左が Cancel、右が OK。この OK は Computer Use の `click_element` でも押せた。
- 「ホーム」（WebView）がフォーカスを奪うことがある。実測環境では別ツールの `raise` 付き `activate` でメインウィンドウを前面化した。Cua Driver で操作する場合は、[入力先の確認と前面操作](../SKILL.md#入力先の確認と前面操作) に従う。
- 保存、すべて選択、ダイアログを開く操作には Computer Use の `menu` が使えた。
