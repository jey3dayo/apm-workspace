---
name: google-forms-survey-builder
description: Use when creating, rebuilding, or updating a Google Forms survey from a Markdown survey spec such as SURVEY_QUESTIONS.md, especially when the form should stay synchronized with question text, required flags, Google Forms item types, scale labels, and removed-question notes.
---

# Google Forms Survey Builder

Keep the local Markdown spec (`SURVEY_QUESTIONS.md`) as source of truth, rebuild Google Forms idempotently via Apps Script, and verify live form structure after every run.

## Readiness & Failure Boundaries

Required inputs: (1) local spec (`SURVEY_QUESTIONS.md`; normalize obvious typos like `SURVER_QUESTIONS.md`) (2) Google Forms edit URL or form ID (3) Apps Script authorization.

- Missing spec: never invent questions — offer to initialize from `references/SURVEY_QUESTIONS.md` after purpose confirmation, or ask for the file/content.
- Missing form URL/ID or uneditable form: do not claim live updates; stop at spec review / script draft and ask for the URL/ID.
- Pending Apps Script auth: stop after preparing the script and ask the user to authorize. Never mark the spec "reflected in Google Forms" until live verification passes.

## Workflow

1. **Update spec first** (`references/survey-questions-format.md` for schema/new types): keep target question count explicit, drop duplicate questions, prefer `よかったところ` / `分かりにくかったところ` free text over bloated multiple-choice impressions, preserve casual user phrasing, and keep deleted-question notes.
2. **Generate idempotent `rebuildSurveyForm()`** (`references/apps-script-patterns.md` for compact helpers): open by ID, set title/description, delete existing items in reverse order, then append items in exact Markdown order (remove unused helpers):
   - `均等目盛` → `addScaleItem().setBounds(low, high).setLabels(left, right)` (default `1..5`; `1..10` only for explicit high-resolution comparisons; `0..N` only when 0 means none/ratio — never for sentiment/satisfaction)
   - `ラジオボタン` → `addMultipleChoiceItem().setChoiceValues(...)`
   - `チェックボックス` → `addCheckboxItem().setChoiceValues(...)`
   - `段落` → `addParagraphTextItem()` (optional unless `必須: はい`)
   - `記述式` → `addTextItem()`
3. **Verify live form**: reload the edit page and inspect `FB_LOAD_DATA_` (`1`=paragraph, `2`=multiple choice, `4`=checkbox, `5`=scale) or live DOM for item count, item-type counts, order, scale bounds/labels, and required flags. Fix script/spec and re-run on any mismatch; report exact counts and any unverifiable settings.
