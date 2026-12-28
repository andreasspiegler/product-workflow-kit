---
name: feature
description: >-
  Develop a change in an existing product using a portable, risk-based workflow.
  Use for features, improvements, fixes, and changes to an established codebase.
  It begins from existing product context and scales discovery, design,
  architecture, and verification to the actual risk.
---

# Feature

Start from the product and its current codebase, not a generic seven-phase workflow.

## 1. Reconstruct context

Start with targeted local search (for example `rg`) to identify the affected files, symbols, tests, and existing conventions. Open only the smallest relevant context before expanding the search. Then read, as relevant:

1. `AGENTS.md`, `PRODUCT.md`, `DESIGN.md`, and `GLOSSARY.md` when it exists.
2. The linked GitHub issue or pull request, including acceptance criteria and prior decisions.
3. Existing code, tests, component patterns, deployment configuration, and affected contracts.
4. `docs/decisions/` only when a durable decision or contract is involved.

State missing context and do not assume that existing behavior is accidental or wrong.

If `PRODUCT.md` has no "Agent isolation" record, ask once whether the product should get one before implementation starts, using the levels and installation steps in the `kickoff` skill's "Choose agent isolation". Record the answer, including a deliberate `none`, so the question is not repeated.

If `PRODUCT.md` has no "Operating mode" record, ask once in the same way, using the modes in the `kickoff` skill's "Choose the operating mode". If it has no "Decision rights" record, propose the defaults from the kit's `templates/product/PRODUCT.md` plus the product-specific items that must always wait for a person, and record the answer. An interactive session acts within these decision rights in both modes: it decides, acts, and reports, and asks only for what is reserved for a person, in one round with recommendations. To hand a well-specified issue to the factory instead, make its acceptance criteria verifiable by automated tests and, with approval, label it `factory:ready`; the headless run then uses the `factory-run` skill, not this one.

### Pick up older work

Before continuing a branch, pull request, or issue that has been waiting while the default branch moved on, check whether it is still needed. A clean rebase does not prove that the change still belongs. Fetch the default branch and look at what changed there since the work diverged: is the problem already solved, was the affected code removed or replaced, or would the change now create a second way to do the same thing? Then choose one:

- **Update:** the goal and the approach still fit. Bring the branch up to date, compare the result with the original intent, and run the checks again.
- **Rework:** the goal still holds, but the approach no longer fits. Describe the smallest rewrite before building it.
- **Close:** the work is obsolete. Name the evidence and propose closing it; closing is the person's decision unless the decision rights cover it.

Begin the report with the choice and its reason, then what is done, what is missing, and the next step.

## Prefer the smallest correct change

Once the affected flow is understood, choose the first option that fully resolves the need:

1. no change, if the product already behaves as intended;
2. reuse an existing product pattern or code path;
3. use the standard library or native platform capability;
4. use an already installed, suitable dependency;
5. only then add the minimum new code or dependency.

For a bug, trace callers and the shared flow before editing the visible symptom; fix the root cause when that is the safer, contained choice. Simplicity is not a line-count target: do not trade away accessibility, security, authorization, error handling, or an established product contract for a smaller diff.

Keep the diff scoped to the need. Match the surrounding style and do not reformat, rename, or refactor adjacent code that the change does not require. Remove only the imports, variables, or functions your own change made unused; report other dead code or improvement ideas instead of changing them. Before handing off, check that every changed line traces to the issue, acceptance criteria, or an explicit request.

## Debug unexpected behavior before fixing

When a test, build, integration, performance check, or product behavior fails unexpectedly, investigate before proposing a fix. Start with the exact failure, a reproducible path where feasible, relevant recent changes, and the data or state at the boundary where the behavior diverges. Compare it with a working product pattern when one exists.

Test one concrete root-cause hypothesis at a time with the smallest useful change or observation. Do not stack speculative fixes or bundle unrelated refactoring while the cause is unknown. If three evidence-backed attempts fail, stop and summarize what is known; discuss whether the architecture, contract, or initial assumption needs to change before attempting a fourth fix.

When the cause is not evident from the failure itself, or a first fix did not hold, work in this order:

1. **Get one command that fails on the reported symptom**, and run it before building a theory: a test, a request, a script, or a browser check that asserts what the person saw, not merely that nothing crashed. Make it fast and repeatable. For an intermittent failure, raise the reproduction rate with repetition, load, or narrower timing until a run tells you something.
2. **Shrink it** to the smallest scenario that still fails, removing one input, step, or setting at a time.
3. **Rank two or three hypotheses**, each with a prediction that could prove it wrong, then test them one at a time, changing one thing per test. A single idea anchors the search on the first plausible cause.
4. **Write the regression test where the bug really occurs**, at a level that reproduces the pattern that triggered it. If no such place exists, report that as a finding instead of adding a test that could not have caught the bug.
5. **Clean up**: tag temporary log lines with one unique prefix, search for it, and remove every hit. Rerun the original command, and name the confirmed cause in the commit or pull request.

If you cannot build such a command, say so, list what you tried, and ask for access to the failing environment or a captured log or recording. Redact secrets and personal data from every output you show.

## 2. Triage before planning

Assess product uncertainty, experience/accessibility risk, technical/data/security risk, and rollout/reversibility. Explain the smallest useful path:

| Change shape | Typical path |
| --- | --- |
| Isolated copy or visual correction | Confirm intent, implement within the existing pattern, and perform a focused check. |
| Known-pattern feature | Issue acceptance criteria, implementation plan, targeted tests, and relevant manual verification. |
| New user journey or design-system change | Use `product-design` before implementation and ask for a decision where direction matters. |
| Data, auth, payment, integration, or architecture change | Obtain technical review, record a durable decision only if needed, and plan rollback plus stronger verification. |
| High-impact release | Add staged rollout, observability, explicit release approval, and an outcome check. |
| Too big for one session, or several separable behaviors | Slice it first, as the `requirements-quality` skill describes, and work the slices in dependency order. |

`nano`, `micro`, `standard`, and `large` may be useful shorthand, but they never automatically remove verification or human approval required by risk.

## 3. Work the slice

Keep the issue and pull request as the work record. Make acceptance criteria, design evidence, implementation choices, checks, and remaining risks easy to find. For a nontrivial slice, map each planned task to the acceptance criterion it serves before implementation: a criterion without a task is a gap, and a task without a criterion is scope to question. Keep reusable product and design direction in `PRODUCT.md` or `DESIGN.md`; keep durable decisions in `docs/decisions/`.

Use the `product-design` and `quality-release` skills when they address identified uncertainty. Do not require a mockup, image generator, v0, new ADR, or a global status file merely because the workflow has them available.

When triage considers an optional quality aid, keep one concise line in the issue or pull request: `Quality aids considered: <aid> — used, declined, or not available; reason.` Record only aids that were genuinely relevant, not a checklist. Before invoking an external aid, confirm its source, version or commit, runtime path, and approval in `PRODUCT.md`; if it is absent, offer adoption as a decision instead.

For a complex interaction primitive — for example a dialog, popover, menu, select, toast, drag-and-drop interaction, or virtualized list — first inspect the product's existing library and patterns. Reuse them when suitable. If none is suitable, evaluate a maintained accessible primitive before hand-rolling interaction, focus, dismissal, or keyboard behavior; ask before adding a dependency. For a React web product without an established library, consider [Base UI](https://base-ui.com/) first, through [shadcn/ui](https://ui.shadcn.com/) when the product uses Tailwind. Do not migrate a working Radix product without a concrete reason.

Before proposing a new UI dependency, name the task rather than a library, then recommend one candidate with evidence: recent releases, maintenance notices, open accessibility issues, and license. Popularity or a curated list is not evidence of maintenance.

When an intentional simplification has a known ceiling, record that ceiling and a concrete upgrade trigger in the issue or durable decision record. Do not create a separate debt ledger or leave the essential rationale only in a code comment.

For an explicit complexity review, use `ponytail-review` on the current diff only when it has been deliberately installed project-locally from a reviewed, pinned source. For a one-off whole-repository simplification audit, use `ponytail-audit` on the same basis. They complement — never replace — correctness, accessibility, security, and product review.

When someone asks for an architecture check, use [`improve-codebase-architecture`](https://github.com/mattpocock/skills/blob/688f28b1fffc493a91d0d92f4a41ec1a8a853194/skills/engineering/improve-codebase-architecture/SKILL.md) with its vocabulary from [`codebase-design`](https://github.com/mattpocock/skills/blob/688f28b1fffc493a91d0d92f4a41ec1a8a853194/skills/engineering/codebase-design/SKILL.md) as a pinned reference; neither needs to be installed. Run it only on request, since a small codebase rarely repays it. Within the kit it ends with a report:

- Start where the commit history shows frequent change, and leave stable code alone. Do not reopen decisions in `docs/decisions/`.
- For each candidate, name the files, the problem, the change, and what becomes easier to test. Say what should stay as it is.
- Reproduce a suspected bug before reporting it, and list bugs separately from refactoring candidates.
- Keep the report out of the repository, load no remote scripts, and change no code. The person picks a candidate, which then becomes an issue.

## 4. Verify, release, learn

Before completion, verify the relevant acceptance criteria, regression risks, and accessibility or operational risks. Summarize what was checked and what remains uncertain in the pull request.

Ask for explicit approval before a production deployment or another external side effect that the decision rights in `PRODUCT.md` do not cover. For a released change with a material intended outcome, state the signal, measurement window, and decision that will follow from the result.
