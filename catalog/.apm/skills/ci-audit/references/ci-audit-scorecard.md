# CI Cross-Repo Audit Scorecard

Use when auditing or re-scoring CI across several repositories. The unit of measurement is one repository (an app repo and its infra repo are measured separately). Measure the default branch as it exists on `origin` and in GitHub run history, never the working tree. Section numbers refer to `SKILL.md` of `ci-stability-hooks`.

## Classifying a Fix

Ask: does this fix change the scope the gate is defined to stop?

| Class      | Examples                                                                                                                                                                                                   | Handling                                                                        |
| ---------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| Mechanical | Collapse double triggers, remove duplicated checks, make an empty-pass gate fail correctly, fix or delete a broken or unused cache, add `glob` to a job CI already runs on all files, share repeated steps | Normal gate: cross-review with 0 blocking findings and green CI, then full-send |
| Judgment   | Add or change required checks, delete a check, change a threshold, narrow scope (all modules to changed only), drop a pre-deploy retest, remove a whole job from pre-push                                  | Not full-send. Escalate to the decision owner                                   |

If fixing an empty-pass gate turns it red, the fix stays mechanical; resolving the red by changing a threshold or deleting a check is judgment.

## Scorecard

| #   | Item                       | How to measure                                                                                                                                                                                                                                                                                                  | Good state                                                                                                                              | Handling                                                              |
| --- | -------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| S1  | PR check duration          | `gh run list --event pull_request --status success --limit 30 --json createdAt,updatedAt,attempt,workflowName`; keep `attempt` 1 only, exclude runs broken for unrelated reasons, and take median start-to-finish split into cold vs warm runs by setup-step duration                                           | Median at or under 300 s                                                                                                                | Measure only; over 300 s triggers B7                                  |
| S2  | Duplicate runs per SHA     | Group the last 100 runs by `headSha` and `workflowName`; count SHAs with both `push` and `pull_request`. Also check workflow definitions for one check running in two jobs                                                                                                                                      | Both zero                                                                                                                               | Baseline (B1)                                                         |
| S3  | Always-pass false gates    | Read the last successful log of each CI job and hook job for the number of targets checked; read `continue-on-error`, `\|\| true`, and missing-tool/script branches                                                                                                                                             | Zero targets or missing tool/script fails or reports skip                                                                               | Baseline (B2)                                                         |
| S4  | Aggregate-gate blind spots | List stages of the aggregate task (`check`/`ci`/`verify`) and match each against CI and pre-push                                                                                                                                                                                                                | No stage runs in neither; deliberate omissions carry a reason                                                                           | Baseline (B3)                                                         |
| S5  | Required status checks     | `gh api repos/<owner>/<repo>/rules/branches/<default>` (`required_status_checks`) plus classic branch protection; compare required names with real job names                                                                                                                                                    | At least one required check on the default branch; every name matches an existing job                                                   | Baseline (B4)                                                         |
| S6  | Cache effectiveness        | In the last successful run logs, read restore hit/miss and save success per cache; confirm later steps use what was restored and cache-saving branches cover the base/default branches targeted by PRs; read total repo cache usage (`gh api repos/<owner>/<repo>/actions/cache/usage`) against the 10 GB limit | No cache fails to save; none is restored but unused; cache-saving branches cover PR targets; total usage below the 10 GB eviction limit | Broken or unused is baseline (B5); hit rate and capacity measure only |
| S7  | pre-push scoping and time  | Every pre-push job has `glob` or a justification comment; time a docs-only push and a code-changing push                                                                                                                                                                                                        | All jobs scoped or justified; docs-only push skips test and build                                                                       | `glob` is baseline (B6); time measure only                            |
| S8  | Deploy-time retest/rebuild | Compare deploy workflow steps with CI; count tests and builds repeated for the same SHA; record median full deploy time                                                                                                                                                                                         | No repeats, or each has a stated reason                                                                                                 | Measure only                                                          |
| S9  | Workflow duplication       | Count workflows, lines, and step sequences written in two or more places                                                                                                                                                                                                                                        | One shared place (composite action, reusable workflow, or shared task) per procedure                                                    | Measure only                                                          |
| S10 | Action/runtime freshness   | Read deprecation annotations on the latest default-branch run (`gh run view <id>`); check runtime versions are pinned                                                                                                                                                                                           | No deprecation warnings; versions pinned                                                                                                | Measure only                                                          |

Pre-push plus CI running the same check is not itself a deviation, because `ci-stability-hooks` defines pre-push as a CI-equivalent gate. The deviation is a push running checks it cannot break, measured by `glob` presence.

`rules/branches` in S5 is unconfirmed against a real repository; verify the response shape on the first repo.

## Baseline

Every repository with GitHub Actions meets all of these:

- B1: no check runs twice for the same SHA (S2)
- B2: no gate passes when it has zero targets or its tool/script is missing (S3)
- B3: every aggregate-gate stage runs in CI or pre-push (S4)
- B4: the default branch has required status checks whose names match real jobs (S5)
- B5: no cache that fails to save or is restored unused (S6)
- B6: every pre-push job has `glob` or a justification comment (S7)
- B7: a repository with S1 over 300 s submits a breakdown of where the time goes, separating fixed per-job overhead (runner start, checkout, setup/restore) from check execution time

Duration stays out of the baseline and is measured only: a time cap as a condition invites shortcuts such as deleting tests or shrinking scope, which changes what the gate means. B4 is baseline but fixing it is a judgment item, since changing a ruleset changes what blocks merge. S8 and S9 are measure-only: removing a pre-deploy retest changes when deploys stop, and no workflow line count is good across products.

## Writing Exceptions

Mark an item not applicable only when the mechanism it measures does not exist in the repository. Record it distinctly from a pass, with one line of reason.

- Manual-gate-only repository (no CI, hooks, or test runner): mark every item not applicable and record in one line where the manual procedure and its records live. Adding CI is out of scope for the audit.
- Repository with no production runtime: read S8 as the apply or deploy step; re-running plan or synth right before apply is not a duplicate.
- Repository without lefthook: S7 and B6 are not applicable.

## Re-review Procedure

Read-only: no repository changes, commits, pushes, or ruleset changes.

1. Run `ci-stability-hooks` section 1: list the files defining quality gates and the available commands.
2. Run its section 4: match pre-push against CI. This fills S4 and S10.
3. Fill S1-S10 using the measures above. Write "not measured" with a reason instead of leaving blanks. `lefthook run` can sync `.git/hooks`; prefer existing timings and report the side effect if you run it.
4. Before writing "0 findings", confirm the aggregation can surface one known positive (for S2, check that both push and pull_request appear in the results).
5. List deviations, one line each: item number, current state, evidence (run URL or file and line), proposed fix, class.
6. Classify each row with the question above, split mechanical from judgment, and return the scorecard, the deviation list, and unmeasured items to the desk. Fixes are requested separately.

## Re-scoring

Rebuild any conversion formula per repository from its initial detailed record and apply it to the current state. A rebuilt formula is not an authoritative scoring table; do not invent coefficients.

## Patterns That Worked

- Run CI locally with wrkflw from a pinned prebuilt release (version, URL, SHA256), not a source build.
- For mise setup time, read per-step durations in the run log and inspect tool specs for source-build backends (e.g., `cargo:`) or floating pins (`latest`); prefer pinned prebuilt backends (e.g., `github:`).
- Consolidate to a single aggregate gate job, and make that the required check.
- Use paths-filter so jobs run only when their inputs change.
- For Terraform modules without committed `.terraform.lock.hcl`, check whether providers re-download despite a restored plugin cache.
