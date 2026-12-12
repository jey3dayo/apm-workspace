---
name: state-machine-audit
description: >-
  User-invoked only (`/state-machine-audit`). Read-only, comprehensive audit of implicit app
  state machines（「状態遷移の棚卸し」「状態管理がぐちゃぐちゃ」「状態を総点検」）.
  Use before large refactors or as `project-inventory`'s state track. Routine cleanup belongs
  to `refactoring`. Pre-PR finishing belongs to `polish`.
context: fork
agent: researcher
background: false
argument-hint: "[repo-or-path] [report-destination]"
disable-model-invocation: true
---

# State Machine Audit

読み取り専用で対象アプリを全量スキャンし、暗黙のステートマシンを重複なく同定してフェーズ別改善計画を出す（実装・Issue 化・PR 作成は対象外。出典: Vox @Voxyz_ai "The State Machine Hunter"）。

## 手順

1. 範囲固定と読み取り専用宣言: 対象リポとコミット SHA（非コード系はバージョン／取得時刻、公開 API/アクション仕様を一次材料）を固定し、対象リポの `AGENTS.md` / `CLAUDE.md` を読む。ファイル作成・変更・checkout・commit は行わない（報告書のファイル化は親セッション担当）。
2. 四方面スキャン（可能なら並列）: ①UI 層 ②データ・非同期層 ③ドメイン・ワークフロー層 ④フロー横断（タイマー・リトライ・永続化・外部連携）。
   - 同定対象: 複数 boolean / nullable / 文字列リテラルでの状態表現、真実の多重コピー、到達不能/脱出不能状態、同一実体の二重キー（安定 ID とタイトル文字列等の分岐）、in-flight 標識・開始時刻・試行回数のない実行プロトコル、散文＋LLM 分類に依存する導出状態機械。
3. 各件の記録: 場所（ファイル・シンボル）/ 符号化 / 遷移トリガー / 型で防げない不正状態 / 真実の多重度 / stuck 条件 / UX・DX・AX 影響（AX 定点観点: dev scenario / story / fixture がエラー・中間状態を再現できるか）。
4. クラスタ化と判断原則: 重複除去しクラスタ地図を冒頭へ置く。原則は「何も壊さず UX・DX・AX の 3 つすべてを向上」。FSM ライブラリ全面導入はせず既存の判別共用体等を雛形にし、「導出層で明示化 → テストで不変条件固定 → 実状態統合（DB・同期・永続化は最終フェーズ）」の順で進める。
5. フェーズ計画と報告: Phase 0（①カタログ docs 化 ②死に状態整理 ③エラー・中間状態の再現手段追加）に続け、クラスタ単位のリスク昇順計画を出す。対象コミット、調査済み/除外/未調査範囲、総件数、クラスタ地図、各件記録、未判定項目（根拠付き）を報告する。
