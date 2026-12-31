# モデル ID 対応表と選定理由

`orchestrator-worker` の各役割に対応する版付きモデル ID、実行経路とコスト枠、役割・用途別の第一経路と代替、期限付きの経路オーバーライドの正本（役割・格の規則は `SKILL.md`）。他スキル・agent・`model-policy.md` はエイリアスのみ書き、版更新時は本ファイルだけ変える。経路に関する以下の 3 節には版付き ID を書かない。

## 役割ごとのモデル対応

| 役割 / 区分           | Claude                                                   | Codex                                                                                     | Nexus / opencode / cursor                                                                                                                                                                                                             |
| --------------------- | -------------------------------------------------------- | ----------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Steward               | `sonnet` medium（Opus advisor 併用既定）/ `opus`         | `gpt-6-luna`（handoff 専用）                                                              | —                                                                                                                                                                                                                                     |
| Architect             | `fable` / `opus`                                         | `gpt-6.2-sol` high（推奨）/ `gpt-6.3-astra` / `gpt-6.1-terra`                             | —                                                                                                                                                                                                                                     |
| Reviewer              | `fable`（既定、429 時は opus/Codex へ切り替え）/ `opus`  | `gpt-6.3-astra` low（既定）/ 難度高 `gpt-6.2-sol` high（旧 `gpt-6-sol` 不可）             | cursor 明示時のみ: `claude-fable-5-2-xhigh`（既定）/ `claude-opus-5-5-high` / `gpt-6.2-sol-xhigh`                                                                                                                                     |
| Worker（既定）        | `sonnet` high（機械的検証 `haiku`）                      | 定型実装: `gpt-6.3-astra` medium / `gpt-6.2-sol` medium、機械的な適用: `gpt-6-luna` xhigh | Claude (Nexus)（個人リポ本線、claudeNexus）: accounts/fireworks/models/deepseek-v4p1-flash-1214（pin 固定、Auto 不可） / opencode（単発用、DeepSeek 直 API）: deepseek/deepseek-flash --variant high / cursor: claude-sonnet-5-5-high |
| Worker 昇格（難度）   | `opus`（深刻なバグ・本当に難しい問題で詰まったときのみ） | 難問のみ `gpt-6.2-sol` high（不可時 `gpt-6.1-sol`）                                       | Nexus: 経路差し替え（Claude opus / Codex Sol） / opencode: 経路差し替え（Codex Luna） / cursor: claude-opus-5-5-high                                                                                                                  |
| Worker 昇格（長文脈） | —                                                        | Luna Worker のみ `gpt-6.1-terra` に昇格。Astra / Sol は同じモデルを継続                   | Nexus / opencode / cursor: 未計測のため対象外（Codex Terra 経路へ）                                                                                                                                                                   |

T3 Code 経由のレビューは `t3-stack` 指定（Claude Opus / Codex Sol）が優先され、Codex では通常の Astra low よりコストが上がる。
難度昇格で「max は使わない」という制限は、cursor の `gpt-6.2-sol-xhigh` と Luna の xhigh には適用しない。

## 実行経路とコスト枠

枠は金額で書かず、消費元への参照として記録する。未確認の枠は `unknown` とし、推測で埋めない。各行に確認日を持ち、model-version-ops の週次照合で見直す。

| 経路 ID         | 実体                                                                                                    | 消費元                                               | verdict 根拠 | 確認日     | 備考                                                                                 |
| --------------- | ------------------------------------------------------------------------------------------------------- | ---------------------------------------------------- | ------------ | ---------- | ------------------------------------------------------------------------------------ |
| `codex.spawn`   | 同一 runtime の Codex サブエージェント                                                                  | Codex 枠                                             | 不可         | 2026-12-16 |                                                                                      |
| `claude.agent`  | 同一 runtime の Claude サブエージェント                                                                 | Claude 枠（親と rate limit 共有）                    | 不可         | 2026-12-16 |                                                                                      |
| `t3.codex`      | T3 Code 経由の Codex スレッド                                                                           | Codex 枠（クレジット単価は API 定価に比例）          | 不可         | 2026-12-19 | レビューでは t3-stack 指定が優先され Sol になる                                      |
| `t3.claude`     | T3 Code 経由の Claude スレッド                                                                          | unknown                                              | 不可         | 2026-12-16 |                                                                                      |
| `t3.nexus`      | T3 Code 経由の Claude (Nexus) スレッド（provider instance: claudeNexus、設定は ~/.claude-nexus に分離） | Fireworks Nexus 枠（月額プラン、消費内訳は unknown） | 不可         | 2026-12-28 | 個人リポ専用（会社コード不可）。モデル pin 固定（Auto 不可）。個人リポの Worker 本線 |
| `codex.exec`    | 新規セッションの `codex exec -s read-only`                                                              | Codex 枠                                             | 可（唯一）   | 2026-12-16 | 受理条件は [verdict-review.md](verdict-review.md) に委ねる                           |
| `agy`           | Antigravity CLI                                                                                         | agy 枠（Gemini／Claude・GPT で別）                   | 不可         | 2026-12-16 | `/agy-docs-audit` の明示呼び出し時のみ。読み取り専用の資料監査                       |
| `neon`          | MCP 経由の Web 版 Gemini                                                                                | Neon 枠                                              | 不可         | 2026-12-28 | 仕分け・プランニングやレビューの叩き台作成                                           |
| `opus.advisor`  | Sonnet Steward への Opus advisor                                                                        | Claude 枠                                            | 不可         | 2026-12-16 |                                                                                      |
| `opencode`      | opencode 経由                                                                                           | 独自枠                                               | 不可         | 2026-12-26 | 単発 Worker 用（DeepSeek 直 API。本線から外す）                                      |
| `cursor`        | cursor 経由                                                                                             | 独自枠                                               | 不可         | 2026-12-16 | 明示時のみ                                                                           |
| `human.handoff` | 人間 pane への新規スレッド引き継ぎ                                                                      | —                                                    | 不可         | unknown    | Architect／Steward の引き継ぎ                                                        |
| `slack.dot`     | Slack DM の Dot の subagent（astra）                                                                    | ChatGPT 側のプラン枠（Claude／Codex の枠は使わない） | 不可         | 2026-12-16 | 暫定。実装と PR 作成のみ。下の注記を参照                                             |

agy と Neon の所見は、元資料や実際の差分で裏取りしてから使う。どちらの経路も verdict の根拠には使わない。

`slack.dot`（Slack の Dot の subagent（astra）でコーディング）は暫定経路：

- 入口（Muse 系統）：Muse が本人の Slack DM の Dot に頼み、返ってきた結果の回収とまとめを Muse がする
- 入口（Grok Bot 系統）：Grok Bot が Dot に頼み、T3 経由で Mac のレビューを回して、指摘を同じスレッドで Dot に返して直させる（運用例：Mac の Opus high、読み取り専用）
- 役割分担：実装と PR 作成は astra。Mac のレビューは advisory 扱いで、出荷判定（verdict）は `codex.exec` だけ。stg への migration 適用と stg テストは T3（Mac）の仕事で、Dot には振らない。マージ・DB 適用・デプロイは原則本人の OK（リポごとに任せるルールがあればそれに従う）
- 定型指示：毎回、対象リポ・許可する操作・誰がマージするか・返してほしい PR 番号と SHA を書く。既定は PR を作ったところで止める（禁止を受けていたのに Dot が自分でマージした事例あり）。直したら push させ、PR 番号と SHA を報告させる。並列で任せる数やモデルは保証されない
- マージ権限：原則は本人の OK。リポごとに任せるルールがあればそれに従う（条件付きで担当 bot がマージできるリポもある）
- DM の範囲：元の DM で扱う担当リポの PR／issue に限る。別の宛先に送るなら別途許可を取る。仕様判断が要るものは止めて本人に聞く
- 見張りルーティン：Dot の完了報告を見張るルーティンの終了条件は依頼ごとに決める（PR を返した、取り下げた、期限が来た など）
- Mac 側の作業：Dot は Mac の中を見られない。Mac での実測・実ファイル、会社データ、stg・DB・デプロイは、費用に関係なく承認済みの環境でやる。使えなければ止めて理由を返す
- 返事の確認：Dot の返事は DM 本体とスレッドの両方に出ることがあるので、届いたかは自分で確かめる
- リポ差：stg や DB 適用の代わりに本人確認待ちのリリース手順があるリポもある。画面に関わる PR はスクショ確認が要る。PR ごとに費用がかかるレビュー bot があるリポでは細かく分けすぎない
- 選ぶ理由：対象リポを絞った実装と PR 作成の選択肢の一つ（対象・条件・期限は EX-001）
- 但し書き：EX-001 の終了条件に当たったり使えなくなったりしたら、Mac の Claude Code／Codex に戻す
- 参考：カスタム指示で毎回 Astra の subagent に委譲させる使い方

## 役割・用途別の第一経路と代替

選択順は固定：①権限・データ境界・Mac 到達性・独立性で候補を絞る → ②有効な例外（次節）→ ③第一経路 → ④代替。会社コードを外部クラウド AI や担当 bot の環境へ持ち出す経路は、①の時点で候補から落ちる。

`slack.dot` は Dot（ChatGPT）・Grok Bot・依頼に使う Slack の 3 つとも会社契約で、経路は最初から最後まで会社契約の中にあるため、会社リポのコードを Dot や Grok Bot の環境で扱っても、上の「外部クラウド AI」にも「担当 bot の環境」への持ち出しにも当たらない（対象と期限は EX-001）。

`t3.nexus`（Fireworks 経由）は外部クラウド AI に当たるため、①の時点で会社コードには使わない（個人リポ専用）。個人リポでは「仕分け・プランニングは neon、作業は t3.nexus」で分担する。

Codex 起点：

| 用途                 | 第一経路                           | 代替                                               | 備考                                                                |
| -------------------- | ---------------------------------- | -------------------------------------------------- | ------------------------------------------------------------------- |
| 通常の分析・レビュー | `codex.spawn`（Astra low）         | 追加の脱相関が必要なときのみ別 runtime の Reviewer | 難度が高い場合のみ Sol（effort high）へ                             |
| 定型実装             | `codex.spawn`（Astra／Sol medium） | 個人リポ: t3.nexus（本線）／単発用: opencode       | 個人リポの当面の第一経路は EX-002 を参照                            |
| 機械的な適用         | `codex.spawn`（Luna xhigh）        | —                                                  |                                                                     |
| 難度昇格             | Sol high                           | —                                                  | 昇格条件は [SKILL.md](../SKILL.md) §4 の 3 点を参照。max は使わない |
| 長文脈昇格           | Terra（Luna Worker のみ）          | —                                                  |                                                                     |
| Architect・設計相談  | `codex.spawn`（Sol high／Astra）   | `human.handoff`                                    |                                                                     |
| 出荷判定（verdict）  | `codex.exec`                       | なし                                               | 条件未達は advisory、出荷 gate は不通過のまま                       |
| Mac 実測が要る作業   | 許可済み T3 経路のみ               | なし                                               | 到達不能なら BLOCKED と報告する                                     |
| 資料監査・叩き台     | `agy`／`neon`                      | —                                                  | 仕分け・プランニングは neon。裏取りしてから使う                     |

Claude 起点：

| 用途                 | 第一経路                                   | 代替                                                            | 備考                                                                                              |
| -------------------- | ------------------------------------------ | --------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| 通常の分析・レビュー | `claude.agent`（fable）                    | 429 時は `claude.agent`（opus）か Codex Reviewer（T3 MCP 経由） | Codex モデルの指定は T3 MCP 経由でのみ可能                                                        |
| 定型実装             | `claude.agent`（implementer、sonnet high） | 個人リポ: t3.nexus（本線）／その他: T3 MCP 経由の Codex         | spawn が使えない場合・別セッションへの引き継ぎ時のみ T3。個人リポの当面の第一経路は EX-002 を参照 |
| 難度昇格             | `claude.agent`（opus）                     | —                                                               | 昇格条件は [SKILL.md](../SKILL.md) §4 の 3 点を参照                                               |
| 出荷判定（verdict）  | `codex.exec`                               | なし                                                            | Claude 起点でも verdict はこの経路だけ                                                            |
| Mac 実測が要る作業   | そのまま Mac 上で実施                      | —                                                               | この行は Mac 外の起点（外部の担当 bot 等）には適用しない                                          |
| 資料監査・叩き台     | `agy`／`neon`                              | —                                                               | 仕分け・プランニングは neon。裏取りしてから使う                                                   |

## 期限付きの経路オーバーライド

恒常表は上書きしない。例外はこの節にだけ書く。

| ID     | 対象                                                                                                       | 発動条件と根拠（確認日）                                                                                                                                         | 優先経路    | 開始       | 終了条件・最終期限                                                          |
| ------ | ---------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------- | ---------- | --------------------------------------------------------------------------- |
| EX-001 | 担当 Warden がいる会社リポのうち本人が許可したもの（一覧は各 Warden の担当メモ）と本人所有の個人リポ       | 費用面で特に有利な条件が続いている。根拠：本人指示（#363）（確認日 2026-12-16）                                                                                  | `slack.dot` | 2026-12-16 | 期限到来・費用面の条件の変化・本人の停止のいずれか。最終期限 2027-01-13     |
| EX-002 | 本人所有の個人リポの定型実装（EX-001 の slack.dot 運用対象を除く。レビュー・ゲート確認・出荷判定は対象外） | Claude／Codex のクレジット枠が乏しく、ゲート確認・レビューなど少量で済む用途に温存する。根拠：本人指示（2026-12-31、Chief Personal デスク）（確認日 2026-12-31） | `t3.nexus`  | 2026-12-31 | 期限到来・Claude／Codex 枠の回復・本人の停止のいずれか。最終期限 2027-01-31 |

ルール：

- 追加・延長は本人の明示指示だけ。エージェントが自分で追加しない。根拠には本人の指示の記録先を書く
- 最終期限は絶対日付を必須とし、期限が過ぎた例外は自動で失効する。失効した行は棚卸し（週次照合）で削除する
- 発動条件か終了条件のどちらかが欠けた例外は無効
- 対象は機械的に判定できる条件で書く（例：repo owner が `<owner>` のもの）
- 例外同士が競合したら自動適用せず、本人へ上げる
- 例外で変えられるのは経路の順位だけ。①の境界（データ境界、verdict 経路、approval の identity と session の分離）は例外でも越えられない。「代替なし」の用途（出荷判定）には例外を適用しない
- 例外の優先経路が使えないときは、恒常表の第一経路へ戻る
- 例外を適用したら、起動前と最終報告に EX-ID を明記する

## モデル更改と代替手順

- 照合先（provider 固有の一次情報のみ使用）: [Claude Models](https://platform.claude.com/docs/en/models/overview) / [OpenAI API Models](https://developers.openai.com/api/docs/models)（Codex client より先行するため正本）/ [Codex Models](https://developers.openai.com/codex/models) / [Codex rate card](https://help.openai.com/en/articles/20001106-codex-rate-card) / [Cursor Models](https://cursor.com/docs/models-and-pricing)（Cursor 独自名で照合）/ [OpenCode Models](https://opencode.ai/docs/models/) / [DeepSeek API Docs](https://api-docs.deepseek.com/)（opencode の DeepSeek 直 API 経路の ID で照合）/ [Fireworks Nexus Open Models](https://docs.fireworks.ai/nexus/open-models)（Nexus 経由の ID で照合）。更新と照合日は [model-version-ops](../../model-version-ops/SKILL.md) に従う。
- 最終照合: 2026-12-31（EX-002 の追加）。2026-12-28（t3.nexus / claudeNexus の Mac T3 実測と Fireworks deepseek-v4p1-flash-1214 の pin 確認、Neon／Nexus 分担）。2026-12-26（opencode の単発用化）。2026-12-16（役割別の effort と実行経路。経路ごとの確認日は「実行経路とコスト枠」を参照）。2026-12-12（OpenAI GPT-6.3 Astra のみ）。2026-12-11（Claude Fable 5.2 / Opus 5.5 / Sonnet 5.5、OpenAI GPT-6.2 Sol / GPT-6.1 Terra・Sol（代替）/ GPT-6 Luna、Cursor GPT-6.2 Sol、DeepSeek `deepseek-flash`）。
- Codex Sol 代替: `gpt-6.2-sol` 非対応または `server_overloaded` 時は skill 起因とせず `gpt-6.1-sol` を明示選択（自動 fallback なし。旧 `gpt-6-sol` は cached input 単価が 2 倍のため不可）。この代替は `gpt-6.2-sol` を使う全役割（Architect / Reviewer 難度高 / 定型実装 Worker / Worker 昇格）に適用する。

## 選定理由（要約）

- 通常の分析・レビューでは推論コストを抑えるため、Codex Reviewer は `astra` low を既定とし、難度が高い場合は `sol` high を使う。Fable Reviewer は親と rate limit 共有のため 429 時は同経路で再試行せず `opus` か Codex Reviewer へ切り替える。
- 難度昇格では再検証コストが価格差を上回るため、Terra を挟まず Sol に直行する。`astra` は定型実装の Worker として許可し、難度昇格の対象からは外す。価格は変動するため本文へ固定しない。
- 長文脈昇格 `terra`（Luna Worker のみ）: `luna` は長文脈リコールに崖があるため（5.6 世代 MRCR: 41.3% vs Sol 91.5% / Terra 89.6%）、Sol 同等のリコールを安価に買う目的で選ぶ。
- 個人リポの Worker 本線に t3.nexus（claudeNexus、Fireworks の DeepSeek V4.1 Flash 1214 を pin 固定）を採用する。自動ルーティング（Auto）は挙動が不定になるため使わない。個人リポでは「仕分け・プランニングは neon、作業は t3.nexus」で分担する。
- opencode（DeepSeek 直 API）はゴールコマンド（/goal）が無い点と、Claude 側の設定・権限メンテの体感から Worker 本線を外し、単発用に留める。

## agent / skill 定義側のモデル割り当て

- agent モデルは `.agent.md` frontmatter `model:` に記載（Orchestrator 役は agent 化しない）
- 本番反映・承認・却下に直結する判断の agent（read-only triage 含む）は `model` 省略で親継承
- skill の `model:` は fork・末端完結・手順固定・判断なしの 3 本（`atomic-commit` / `apm-deploy-verify` / `polish`）限定。親の残りターン降格防止に `context: fork` + `agent:` + `background: false` を併記し、対象は引数と git 状態から決め判断は親へ返す

## Advisory 専用経路

| 経路                             | 用途                                                                             |
| -------------------------------- | -------------------------------------------------------------------------------- |
| agy（Antigravity CLI）           | 読み取り専用の資料監査（`agy-docs-audit`）                                       |
| Neon（MCP 経由の Web 版 Gemini） | 仕分け・プランニングやレビューの叩き台作成（個人リポでは作業を t3.nexus に渡す） |

両経路はそれぞれ独自の利用枠で動く。所見は元資料や実際の差分で裏取りしてから使う。出荷判定（verdict）の根拠には使わない。
