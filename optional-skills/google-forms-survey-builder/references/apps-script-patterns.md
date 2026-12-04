# Apps Script Patterns

Rebuild a Google Form from `SURVEY_QUESTIONS.md` keeping item order and help text exact (remove unused helpers before running).

```js
function rebuildSurveyForm() {
  const f = FormApp.openById("<form id>");
  f.setTitle("<form title>");
  f.setDescription("<form description>");
  f.getItems()
    .reverse()
    .forEach((item) => f.deleteItem(item));

  const withHelp = (item, help) => (help ? item.setHelpText(help) : item);
  const S = (title, low, high, left, right, required = true, help = "") =>
    withHelp(
      f
        .addScaleItem()
        .setTitle(title)
        .setBounds(low, high)
        .setLabels(left, right)
        .setRequired(required),
      help,
    );
  const M = (title, choices, required = true, help = "") =>
    withHelp(
      f
        .addMultipleChoiceItem()
        .setTitle(title)
        .setChoiceValues(choices)
        .setRequired(required),
      help,
    );
  const C = (title, choices, required = false, help = "") =>
    withHelp(
      f
        .addCheckboxItem()
        .setTitle(title)
        .setChoiceValues(choices)
        .setRequired(required),
      help,
    );
  const P = (title, required = false, help = "") =>
    withHelp(
      f.addParagraphTextItem().setTitle(title).setRequired(required),
      help,
    );
  const T = (title, required = false, help = "") =>
    withHelp(f.addTextItem().setTitle(title).setRequired(required), help);

  S(
    "直近1ヶ月の作業で、既存ツールと新しいツールの利用割合はどれくらいですか",
    0,
    10,
    "既存ツール 10割",
    "新しいツール 10割",
    true,
    "0 は既存ツール寄り、10 は新しいツール寄りとして答えてください。",
  );
  S("今日のハンズオンの難易度はどうでしたか", 1, 5, "難しすぎた", "簡単すぎた");
  P("特によかったところがあれば教えてください");
}
```
