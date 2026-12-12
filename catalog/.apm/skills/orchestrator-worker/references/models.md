# モデル ID 対応表と選定理由

`orchestrator-worker` の各役割に対応する具体的な版付きモデル ID の正本（役割・格の規則は `SKILL.md`）。他スキル・agent・`model-policy.md` はエイリアスのみ書き、版更新時は本ファイルだけ変える。

## 役割ごとのモデル対応

| 役割 / 区分           | Claude                                                   | Codex                                                                                                    | opencode / cursor                                                                                      |
| --------------------- | -------------------------------------------------------- | -------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| Steward               | `sonnet` medium（Opus advisor 併用既定）/ `opus`         | `gpt-6-luna`（handoff 専用）                                                                             | —                                                                                                      |
| Architect             | `fable` / `opus`                                         | `gpt-6.2-sol`（推奨）/ `gpt-6.3-astra` / `gpt-6.1-terra`                                                 | —                                                                                                      |
| Reviewer              | `fable`（既定、429 時は opus/Codex へ切替）/ `opus`      | `gpt-6.1-terra` medium（既定）/ 難度高 `gpt-6.2-sol` / 明示時のみ `gpt-6.3-astra`（旧 `gpt-6-sol` 不可） | cursor 明示時のみ: `claude-fable-5-2-xhigh`（既定）/ `claude-opus-5-5-high` / `gpt-6.2-sol-xhigh`      |
| Worker（既定）        | `sonnet` high（機械的検証 `haiku`）                      | `gpt-6-luna` xhigh                                                                                       | opencode（Worker 専用）: `deepseek/deepseek-flash` `--variant high` / cursor: `claude-sonnet-5-5-high` |
| Worker 昇格（難度）   | `opus`（深刻なバグ・本当に難しい問題で詰まったときのみ） | effort `max` → `gpt-6.2-sol`（不可時 `gpt-6.1-sol`）                                                     | opencode: 経路差し替え（Codex Luna）/ cursor: `claude-opus-5-5-high`                                   |
| Worker 昇格（長文脈） | —                                                        | `gpt-6.1-terra`                                                                                          | opencode / cursor: 未計測のため対象外（Codex Terra 経路へ）                                            |

T3 Code 経由レビューは `t3-stack` 指定（Claude Opus / Codex sol）優先。

## モデル更改と代替手順

- 照合先（provider 固有の一次情報のみ使用）: [Claude Models](https://platform.claude.com/docs/en/models/overview) / [OpenAI API Models](https://developers.openai.com/api/docs/models)（Codex client より先行するため正本）/ [Codex Models](https://developers.openai.com/codex/models) / [Codex rate card](https://help.openai.com/en/articles/20001106-codex-rate-card) / [Cursor Models](https://cursor.com/docs/models-and-pricing)（Cursor 独自名で照合）/ [OpenCode Models](https://opencode.ai/docs/models/) / [DeepSeek API Docs](https://api-docs.deepseek.com/)（opencode 内蔵 provider の ID で照合）。更新と照合日は [model-version-ops](../../model-version-ops/SKILL.md) に従う。
- 最終照合: 2026-12-12（OpenAI GPT-6.3 Astra のみ）。2026-12-11（Claude Fable 5.2 / Opus 5.5 / Sonnet 5.5、OpenAI GPT-6.2 Sol / GPT-6.1 Terra・Sol（代替）/ GPT-6 Luna、Cursor GPT-6.2 Sol、DeepSeek `deepseek-flash`）。
- Codex Sol 代替: `gpt-6.2-sol` 非対応または `server_overloaded` 時は skill 起因とせず `gpt-6.1-sol` を明示選択（自動 fallback なし。旧 `gpt-6-sol` は cached input 単価が 2 倍のため不可）。この代替は `gpt-6.2-sol` を使う全役割（Architect / Reviewer 難度高 / Worker 昇格）に適用する。

## 選定理由（要約）

- Reviewer 既定 `terra` medium: Sol より大幅安価で長文脈リコールが近い（high 以上は 6.2 Sol に負けるため medium 止め）。`astra` は最上位帯のため明示時のみ。Fable Reviewer は親と rate limit 共有のため 429 時は同経路で再試行せず `opus` か Codex Reviewer へ切り替える。
- 難度昇格で Terra を挟まない: 失敗した 1 周の再検証コストが価格差より大きいため直行する。`astra` は実装コスト隔離の目的に反するため昇格先にしない。価格は変動するため本文へ固定しない。
- 長文脈昇格 `terra`: `luna` は長文脈リコールに崖があるため（5.6 世代 MRCR: 41.3% vs Sol 91.5% / Terra 89.6%）、Sol 同等のリコールを安価に買う目的で選ぶ。

## agent / skill 定義側のモデル割り当て

- agent モデルは `.agent.md` frontmatter `model:` に記載（Orchestrator 役は agent 化しない）
- 本番反映・承認・却下に直結する判断の agent（read-only triage 含む）は `model` 省略で親継承
- skill の `model:` は fork・末端完結・手順固定・判断なしの 3 本（`atomic-commit` / `apm-deploy-verify` / `polish`）限定。親の残りターン降格防止に `context: fork` + `agent:` + `background: false` を併記し、対象は引数と git 状態から決め判断は親へ返す

## Advisory 専用経路

| 経路                             | 用途                                       |
| -------------------------------- | ------------------------------------------ |
| agy（Antigravity CLI）           | 読み取り専用の資料監査（`agy-docs-audit`） |
| Neon（MCP 経由の Web 版 Gemini） | プランニングやレビューの叩き台作成         |

両経路はそれぞれ独自の利用枠で動く。所見は元資料や実際の差分で裏取りしてから使う。出荷判定（verdict）の根拠には使わない。
