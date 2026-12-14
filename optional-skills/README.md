# optional-skills

Author each optional skill under `optional-skills/<id>/`. Choose an ID from the [skill inventory](../docs/skill-inventory.md#レーン一覧) and install only that skill in the consuming repository:

```bash
apm install jey3dayo/apm-workspace/optional-skills/google-forms-survey-builder#main
```

Replace `google-forms-survey-builder` with the chosen ID. The repository’s `apm.yml` should reference `jey3dayo/apm-workspace/optional-skills/<id>#main`. The collection root is not a package; do not add it to the global manifest.

External bundles that contain optional sub-skills should remain external
dependencies. For example, install `banner-design` in a repository that needs
it with:

```bash
apm install nextlevelbuilder/ui-ux-pro-max-skill \
  --skill banner-design
```
