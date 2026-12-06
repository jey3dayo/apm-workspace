---
name: react-hooks-refactoring
description: >-
  Design and refactor React hook and useEffect usage, including choosing a hook or deciding whether one is needed:
  values computed during render, key resets, URL state, useEffect anti-patterns (You Might Not Need an Effect),
  React 19 Actions with useOptimistic / useActionState / useFormStatus, use + Suspense data reads,
  useEffectEvent limits, state placement and Suspense boundaries, React Compiler memoization defaults,
  and the eslint-plugin-react-hooks recommended gate. Hook selection and
  useEffect patterns only; general refactoring orchestration is `refactoring`.
---

# React Hooks Refactoring

どの hook を使うか／そもそも hook が要るかを決める判断基準（API 正本は react.dev、性能規則は `react-best-practices`、変更後診断は `react-doctor`）。最初に `package.json` / lockfile で React と `eslint-plugin-react-hooks` の版を確認する（`useOptimistic`/`useActionState`/`useFormStatus`/`use` は React 19.0+、`useEffectEvent` は 19.2+）。

## 判断の順序（上から当てはめ、最小を選ぶ）

1. **state を作らない**: props/state から計算できる値 → **レンダー中に計算** / prop 変化で子の state 全リセット → **`key`** / 共有・リロード・戻るで復元したい UI 状態 → **URL（search params）**
2. UI state / 優先度: 独立した画面値 → `useState` / 複数値の一括純粋更新 → `useReducer` / 自分が起こす更新の低優先化・Action pending → `useTransition`（制御 input の値には使わない）/ 受け取った値による重い描画だけ遅らせる → `useDeferredValue`（要求回数削減はデバウンス、Compiler 無効時は重い子を `memo` で包む）
3. 非同期・フォーム・購読・参照: 楽観 UI → `useOptimistic` / フォーム結果・エラー・pending → `useActionState` / `<form>` 子の pending → `useFormStatus` / 外部ストア・ブラウザ API 購読 → `useSyncExternalStore`（`getSnapshot` は変化無しで同一参照を返す）/ 描画に使わない値・DOM → `useRef`（レンダー中の読み書き禁止）/ キャッシュ済み Promise・context → `use` / 外部システム同期のみ → `useEffect`（理由コメント付き。書く前に [references/effect-and-async.md](references/effect-and-async.md) のチェックリスト全件を通す）

## 設計とメモ化

- state は最も近い共通の親に置き、同期したい 2 state は 1 つにまとめる。選択状態はオブジェクトでなく ID を持ちレンダー中に引く。サーバー由来データは state へ複製せずキャッシュ層・SC・loader を正本にする。
- Suspense 境界は「同時に出てほしい単位」で分け Error Boundary と組で設計する。表示済み内容を fallback に戻したくない更新は Transition にし、重い描画は小さいコンポーネントに分ける。
- React Compiler（v1.0+）: 新規コードに `useMemo`/`useCallback`/`memo` を既定で書かない（Effect 依存の精密制御のみ例外）。既存の手書きメモ化はテスト確認なしに消さない。Compiler 無効時は `react-best-practices` の `rerender-*` に従う。

## 完了条件（lint ゲート）

- `eslint-plugin-react-hooks` 7.x の `recommended`（flat: `reactHooks.configs.flat.recommended`、Compiler 未導入でも `set-state-in-effect`/`refs`/`purity`/`immutability`/`static-components` が効く）で変更ファイル違反 0。
- 無効化コメント・依存配列削除・`exhaustive-deps` 回避目的の `useEffectEvent` / ref 退避で黙らせず、Effect/state の要否から見直す。plugin 未導入・6.x 以前なら勝手に導入せず提案する。
