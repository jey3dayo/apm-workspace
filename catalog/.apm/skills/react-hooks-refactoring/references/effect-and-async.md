# Effect Checklist & React 19 Async Patterns

## Effect 置き換えチェックリスト（1 つでも該当すれば `useEffect` を消す）

判断軸: 「画面に表示されたこと」が原因なら Effect、「ユーザー操作」が原因ならイベントハンドラ。

1. props / state からの派生 state を `setState` → レンダー中に計算（`set-state-in-effect`）
2. prop 変化で state 全リセット / 一部調整 → 親から `key`、または ID のみ保持してレンダー中導出
3. ユーザー操作起因の通知・POST・遷移 / 親コールバック呼び出し → イベントハンドラへ移す（または state 持ち上げ）
4. 子の取得データを Effect で親へ渡す → 親で取得し props で渡す
5. Effect 連鎖（state 更新→別 Effect が更新） → 導出値はレンダー中、次状態はイベントハンドラで一括決定
6. アプリ起動 1 回限りの初期化を `[]` Effect で実行 → モジュールトップレベル / エントリポイント / 一度きりフラグ
7. 外部ストア・ブラウザ API 購読 → `useSyncExternalStore`
8. cleanup 無し `fetch` → `setState` → framework / キャッシュ済み Promise + `use`（残す場合: `AbortController` か無視フラグで競合対策、loading/成功/失敗を判別共用体 1 state にし「loading 中に取得」と捉え直す）
9. 依存配列を `[]` にするための ref / `useEffectEvent` 退避 → 依存が増える原因（毎レンダー生成オブジェクト等）を直す（`exhaustive-deps` / `refs`）

**残してよい Effect**（同期先の外部システムを 1 行コメントで明記）: WebSocket/SDK 接続・切断、`addEventListener`/`IntersectionObserver`、非 React ウィジェット同期、表示起因の計測、相互依存ネットワーク同期。

## React 19 Async Patterns

Action = `startTransition` または `action`/`formAction` に渡した関数。

- `useOptimistic`: hook はトップレベル、setter は Action 内でのみ呼ぶ（外では警告、レンダー中エラー）。失敗時自動復帰するため rollback state を持たない。実行中に元値が変わりうるなら `useOptimistic(value, reducer)`。支払い・不可逆削除には使わない。
- `useActionState`: `const [state, dispatchAction, isPending] = useActionState(reducerAction, initialState)`（引数は `(prevState, payload)`）。`<form action={...}>` 外で呼ぶなら `startTransition` で包む。想定内エラーは戻り state、想定外は throw で Error Boundary へ（後続キュー破棄）。順次処理のため並列は `useState` + `useTransition`。`await` 後の別 state 更新も `startTransition` で包む。送信ボタンのみの pending は子コンポーネントで `useFormStatus`。
- `use` + Suspense: SC / loader / キャッシュから受け取った Promise を読む（Client レンダー中の生成は毎度 fallback で不可）。`try-catch` 内不可（Error Boundary で受ける）。取得開始は上層、読み取りは使用箇所（waterfall 回避は `react-best-practices` `async-*`）。
- `useEffectEvent`（React 19.2+）: Effect 内のタイマー/リスナーから最新 props/state を読みたいが変化で再接続したくない場合のみ使用。Effect と他 Effect Event 内でのみ呼ぶ（レンダー中・子渡し不可）。依存配列に入れない（identity は毎回変わる）。依存警告隠しに使わない。
