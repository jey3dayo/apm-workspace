---
name: react-hooks-refactoring
description: >-
  Decide whether React hooks/`useEffect` are needed, choose or refactor them. Covers render values,
  key resets, URL state, Effect patterns, `useOptimistic`/`useActionState`/`useFormStatus`,
  `use`/Suspense, `useEffectEvent`, state placement, Compiler memoization, and
  `eslint-plugin-react-hooks`. General orchestration: `refactoring`.
---

# React Hooks Refactoring

API source is `react.dev`; use `react-best-practices` for performance rules and `react-doctor` after changes. Read `package.json` and lockfile first: React 19.0+ provides `useOptimistic`, `useActionState`, `useFormStatus`, `use`; `useEffectEvent` requires 19.2+.

## 判断の順序（上から当てはめ、最小を選ぶ）

1. Avoid extra state: derive props/state during render; reset child state on prop change with `key`; use URL search params for UI state shared across reload/back.
2. UI state and priority: `useState` for independent values, `useReducer` for grouped pure updates, `useTransition` to lower the priority of updates you initiate/track Action pending (not controlled input), `useDeferredValue` for expensive rendering (debounce to reduce requests; without Compiler, memoize the expensive child).
3. Async, forms, subscriptions, refs: `useOptimistic` for optimistic UI; `useActionState` for form result/error/pending; `useFormStatus` for nested form pending; `useSyncExternalStore` for external stores/browser APIs (unchanged `getSnapshot` must return the same reference); `useRef` for non-render values/DOM (never read/write during render); `use` for cached Promise/context.
4. Use `useEffect` only to sync external systems, with a reason comment; first pass every checklist item in [references/effect-and-async.md](references/effect-and-async.md).

## 設計とメモ化

- Put state in the nearest common parent; combine two states that must stay synchronized. Store selected IDs, derive objects during render. Keep server data in cache/SC/loader, not duplicated state.
- Place Suspense boundaries around content that should appear together and pair with Error Boundary. Use Transition to avoid reverting shown content to fallback; split expensive rendering into small components.
- React Compiler v1.0+: do not add `useMemo`/`useCallback`/`memo` by default (except precise Effect dependency control); do not remove existing manual memoization without testing. Without Compiler, follow `react-best-practices` `rerender-*`.

## 完了条件（lint ゲート）

- `eslint-plugin-react-hooks` 7.x `recommended` (`reactHooks.configs.flat.recommended`) reports 0 violations in changed files. Compiler is not required for `set-state-in-effect`, `refs`, `purity`, `immutability`, and `static-components` checks.
- Do not silence issues with disable comments, removed dependency entries, or `useEffectEvent`/ref escapes for `exhaustive-deps`; reconsider whether Effect/state is needed. If the plugin is absent or below 7.x, propose it; do not install it unasked.
