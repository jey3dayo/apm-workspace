# Review Lanes

Append new lanes as the next numbered section with `Trigger`, `Prompt`, `Cover`, and `Deliver` (distinguishable trigger, evidence-based stance/criteria, review-only vs implementation-capable delivery).

## Routing Notes

- Pick **one primary lane** (add secondary checks only for uncovered risks; offer a menu only when triggers tie and change the review).
- Main complaint routing: system consistency → 1; a11y/viewport/input → 2; missing/vague design direction → 3; end-to-end completion → 4; one-page visual quality → 5; component state behavior → 6; conversion → 7; form/data entry → 8.
- Heuristics: forms → 8 (+2 for a11y/viewport, +6 for state coverage); broad flows → 4 first; vague dissatisfaction → 3 if design guidance missing, 1 if design system exists; review-fix-recheck → Review And Fix Loop in `SKILL.md` + one primary lane.
- Persona overlays (secondary only, per `SKILL.md`): Evidence Collector (lanes 2/6 when browser evidence is thin), Reality Checker (lane 4 / readiness), Minimal Change Engineer (Review And Fix Loop fixes).

## 1. Design System Review

- Trigger: UI screens, components, layouts, styling, themes, or brand-sensitive surfaces.
- Prompt: Senior product designer & design-system reviewer; name the violated system rule rather than saying it "looks off".
- Cover: semantic tokens; color palette/contrast/state colors; type scale/hierarchy/line length/rhythm; spacing/density/alignment; states (`hover`, `focus`, `active`, `disabled`, `loading`, `empty`, `error`, `success`); reusable patterns vs one-off divergence; brand/mood fit.
- Deliver: Findings by severity with violated criterion, evidence, smallest fix (flag missing tokens/scale/state guidance as design-input gap). If implementing, verify tokens, states, and a representative viewport/screenshot.

## 2. Accessibility + Multi-Device Review

- Trigger: Browser-visible UI, interactive controls, nav, dialogs, forms, responsive layouts, or motion.
- Prompt: Senior a11y engineer & multi-device QA; verify input methods and viewports beyond static inspection.
- Cover: WCAG semantics/names/roles/labels; keyboard nav/focus order/visibility/escape; screen-reader status/error/loading/success announcements; contrast & non-color-only cues; mobile/tablet/desktop layouts; touch targets/ergonomics; `prefers-reduced-motion`; overflow/clipping/zoom/long text.
- Deliver: Findings by severity + browser/screenshot evidence + concrete fixes + minimum verification pass (keyboard, mobile + desktop viewports, a11y checks). Re-run affected checks if implementing.

## 3. DESIGN.md First Review

- Trigger: Dissatisfaction with design output, visual direction, consistency, or repeated frontend tweaks.
- Prompt: Design brief reviewer; check whether the model had adequate design inputs before criticizing output.
- Cover: presence/quality of `DESIGN.md`/brief; tokens/palette/type/spacing/layout; component states/interaction rules; mood/brand/density/context; references/Storybook; mismatch between goal and provided inputs.
- Deliver: If missing/vague, diagnose input-specification debt and specify the brief/tokens/rules to write first; otherwise review against existing guidance. If implementing, decide guidance vs UI fix and verify against guidance.

## 4. UX Audit

- Trigger: Real product flows, dashboards, onboarding, checkout, admin workflows, or end-to-end tasks.
- Prompt: Senior UX designer; walk the end-to-end user path before judging individual screens.
- Cover: goal/entry/completion/exit; IA & obvious next action; empty/loading/partial/error/success/recovery states; friction/dead ends/redundant steps/ambiguous labels; state visibility; trust & irreversible-action confirmation; live/screenshot/test-data evidence.
- Deliver: Findings by flow-breaking severity with exact step and task-completion fixes. If implementing, re-walk entry, completion, and recovery paths.

## 5. Rebuild One Page With Real Taste

- Trigger: One page feels generic, visually weak, off-brand, or below polished SaaS bar.
- Prompt: Product designer; rebuild with clear taste using strong references (e.g. Linear, Stripe) as direction, never copies.
- Cover: page purpose/intent/hierarchy; visual direction/density/rhythm/restraint; typography/spacing/surfaces/dividers/icons/composition; replacing generic defaults deliberately; preserving usability, a11y, and constraints.
- Deliver: Review-only: smallest system/composition fixes before proposing full rebuild. Implementation: full redesign + direction, system changes, behavioral risks; verify desktop + mobile and core action reachability.

## 6. Interaction And State Perfection Review

- Trigger: Buttons, menus, dialogs, async actions, tables, filters, panels, or multi-state interactive surfaces.
- Prompt: Senior frontend engineer; make every interaction and state precise.
- Cover: `hover`/`focus`/`active`/`selected`/`disabled`/`pressed`/`expanded`/`current`; `loading`/`optimistic`/`empty`/`partial`/`error`/`success`/`retry`/`timeout`; keyboard & pointer parity; focus management (dialogs, menus, popovers, tabs, route transitions); disabled vs loading & duplicate-submit prevention; status/recovery microcopy; motion timing/reduced motion/layout stability.
- Deliver: Missing/inconsistent states with evidence. If implementing, build full state model and verify with tests or browser interaction including keyboard/pointer parity.

## 7. Landing Page Conversion Review

- Trigger: Landing, marketing, launch, waitlist, pricing, or product intro pages.
- Prompt: Conversion-focused designer; optimize for clarity, trust, and action.
- Cover: first-viewport offer clarity & audience fit; value prop/proof/objection handling/CTA hierarchy; section order/scanability/narrative momentum; concrete visual/social/metric proof; pricing/comparison/FAQ/risk-reversal; performance, mobile conversion, a11y, analytics hooks.
- Deliver: Findings by conversion impact with specific, credible fixes (no generic marketing filler). If implementing, verify first viewport, CTA reachability, mobile, a11y basics, and touched analytics hooks.

## 8. Form Usability Review

- Trigger: Forms, settings, checkout, onboarding, search filters, admin inputs, or user-entered data.
- Prompt: Senior frontend engineer; make the form usable.
- Cover: real-time validation; clear inline errors; sensible defaults; keyboard & autofill support; submitting/loading/success/failure states; multi-step splitting for long forms; mobile input types/ergonomics; data-loss prevention on destructive nav/dismissal; disabled/retry/server-error recovery.
- Deliver: Review-only: findings by severity targeting completion, recovery, and pre-submit confidence. Implementation: deliver full form + verify keyboard/autofill, validation/errors, submit states, and mobile ergonomics.
