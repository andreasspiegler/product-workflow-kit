---
name: quality-release
description: >-
  Plan and perform proportionate verification for a product change or release.
  Use for acceptance criteria, test strategy, regression risk, accessibility,
  release readiness, rollout, and post-launch checks.
---

# Quality and release

Quality is selected by risk, not skipped because a change is small or an agent calls it a `nano` task. For a bounded release-readiness question, delegate to `qa-lead` — see [`agents/README.md`](../../agents/README.md).

## Start with a risk scan

Read the issue or pull request, relevant product context, and the changed code. State the risk level and why, considering:

- product impact and uncertainty;
- data integrity, privacy, security, and authorization;
- misuse: access to another user's data, bypassed limits, and cost abuse;
- reliability, performance, and integrations;
- user experience, accessibility, and supported devices;
- blast radius, reversibility, rollout, and observability.

Then choose the smallest verification set that gives credible evidence. A low-risk copy change may need only a visual check; an authentication, payment, migration, or data change requires much stronger evidence.

## Verification record

For each meaningful change, make the following visible in the issue or pull request:

1. Acceptance criteria and expected behavior, each mapped to the check that covers it and its result; name every criterion that remains unverified.
2. Checks performed, their result, and coverage limits.
3. Important edge, error, and regression scenarios.
4. Known risks, deferred work, and rollback or mitigation path. Say plainly whether reverting the merge undoes the change; if it does not, as with deleted data, a migration, or a sent message, name what stays.
5. For a release, the release gate and the post-launch signal.

When the change is observable, show it before and after: screenshots for a visual change, otherwise the check that failed before the change and passes now.

Use automated tests where they protect repeatable behavior. Add focused manual checks for visual, interaction, accessibility, and environment-specific behavior that tests do not cover.

For nontrivial deterministic logic, leave the smallest runnable proof that would fail if the behavior regressed. Keep that proof proportionate to the risk; it can be a focused test, a reproducible command, or another executable check with a clear expected result.

Proving that a change works and keeping a test are two decisions. Keep a test when it would catch a realistic regression that the existing checks miss. That always includes the regression test for a real bug and the acceptance tests in factory mode. Otherwise run the proof once, remove the temporary script or test, and show its result in the pull request with the line `Tests kept: none` and the reason.

## Optional browser verification

For a web interaction that needs browser evidence, consider [Playwright CLI](https://github.com/microsoft/playwright-cli) when available browser tools do not cover the check or a repeatable browser workflow would reduce meaningful risk. Keep the scope tied to an acceptance criterion; a minor copy change does not automatically need browser automation.

If selected, enable it deliberately for the product, review and pin the CLI and any external skill used, and record their source, version, runtime path, and approval in `PRODUCT.md`. Do not install them through the kit installer. Start with a local or test environment and suitable test data. Record the browser, environment, steps, expected and observed results, and coverage limits in the issue or pull request.

An interactive CLI run is evidence for that run, not a durable regression test. When ongoing regression protection is warranted, add a repeatable executable test with assertions, such as a Playwright Test, and run it independently. Browser checks complement rather than replace appropriate accessibility, device, and human review.

## Optional product verification skill

When sessions keep rediscovering how to start and drive the product, or checks are reported as passed although the server or runtime was missing, offer a small product-local verification skill and state its intended gain. Create it only with approval. Skip the offer when existing tests or a documented command already cover the main journeys.

The procedure comes from [`create-verification-skill`](https://github.com/cursor/plugins/blob/3f7f415a493a0d5d42c8a178469f0146e8e7f6a1/pstack/skills/create-verification-skill/SKILL.md) in pstack. Read that pinned version as a reference; the product keeps only the result, not pstack. The result should:

- start, drive, and clean up its own instance with one command, on free ports and with disposable data, without touching a running instance;
- exercise the main user journeys through the real interface, take expected values from the requirements, and save evidence;
- distinguish passed, failed, and not run by exit code;
- be shown to fail when the product is broken on purpose, once for each journey.

Place it in the product's skill directory. If agent isolation protects that directory, use an unprotected one such as `.agents/skills/` instead of weakening the protection. Name the command in the "Completion" section of `AGENTS.md`, so it is known without loading the skill, and record the source and approval in `PRODUCT.md`. A change to a covered journey updates the skill in the same pull request.

## AI output quality

For a change that generates, classifies, retrieves, or acts on AI output, verify both the integration and whether the output serves the user's task. A successful API call or well-formed response alone does not establish useful or correct behavior.

Before checking outputs, agree on task-specific criteria and a small set of representative inputs with a traceable source or expected behavior. Include consequential failure cases proportionate to the risk, such as missing or conflicting context, unsupported claims, or unusable output; test unsafe actions or prompt injection when the feature's access makes them relevant. Define the expected fallback, refusal, or human review for those cases.

Record the tested model and configuration when available, input or fixture versions, criteria, observed outputs, failures, and coverage limits. Preserve source material unchanged when the task requires archival fidelity, and check the archive separately from the summary. Repeat important cases when output variability could change the acceptance decision; report the run count and differing outcomes rather than generalizing from one successful answer.

Keep the evidence in the existing issue or pull request. Do not invent a universal quality threshold, require an evaluation platform, or treat a small sample as proof of overall reliability.

## Fresh evidence before completion

Before stating that work is complete, fixed, passing, or ready to release — and before committing or opening a pull request — identify the check that would support that specific claim and run it fresh. Read its complete result, including failures, warnings, exit status, and coverage limits. A previous run, a clean-looking diff, or an agent report is not evidence for the current state.

When automated verification is not credible for the risk, record the focused manual evidence instead: what was exercised, the environment or device, the observed result, and what remains unverified. State the actual status and limits when the evidence does not support a completion claim.

## Prove the fact the change depends on

Use this when a change can break something outside the diff: a shared function, a data shape, a library call, or an assumption about when things run. A small diff can carry this risk too. A convincing explanation is not evidence.

1. Name the one or two facts that make the change safe, for example "this call only removes entries that have already expired".
2. Look where a symbol search stops: stored data, API responses, feature flags, other readers of the same format, the source of the pinned library version, and the order in which things run.
3. Prove each fact by running the real code in a script, a test, or the product. When that is not feasible, give the strongest evidence reached, such as a cited source line or the failure traced step by step, and mark the fact as unproven.

Add the facts with their evidence to the verification record. List the risks you confirmed separately from those you checked and cleared.

## Separate verification for high risk

For a high-risk change — authentication, payments, personal data, a migration, or a first public launch — verify in a pass separate from the one that built it, for example by delegating to `qa-lead`. Give this pass the most capable model the runtime offers (in Claude Code, `fable`); it is the one case where the kit pays that premium, because a missed defect here is hard to reverse. That pass reports findings with evidence and does not fix them; after the fix, re-run the affected checks.

## Factory mode

In a product with `mode: factory`, the factory workflow applies this skill without a human: the spec stage writes visible acceptance tests and hidden tests the build stage never sees, the build stage writes the verification record with its assumptions and confidence into the pull request, a deterministic stage re-runs all checks including the hidden tests and guards protected paths, and a separate review stage with a fresh context judges the change. Failed verification or review goes back to the build stage for a limited number of rework rounds before a person decides. These high-risk categories are always escalated by the factory rather than verified by it. The release rules below still hold: the factory may deploy to staging only when `PRODUCT.md` allows it, never to production, and the outcome check after release stays with a person.

## Motion and 3D verification

When a change introduces or alters motion, verify proportionately that it serves a named user purpose and is appropriate for the action's frequency. Keyboard-initiated and high-frequency actions should stay instant or nearly imperceptible; decorative motion should not distract from functional or information-dense UI.

Check `prefers-reduced-motion`, gate hover-only effects to suitable pointer devices, and avoid layout-heavy animation where a less expensive alternative exists. For gestures, verify interruption and responsiveness on a real device when feasible; use slow-motion or frame-by-frame inspection when the quality of timing, origin, or coordination is uncertain.

For interactive 3D, check loading and failure states, the agreed mobile performance and asset budget, and a usable fallback when rendering is unavailable. Essential information and actions must remain accessible outside the canvas; verify keyboard and touch controls where interaction is required. Reduced-motion preferences must also affect camera movement and autoplay. Check that rendering and animation stop or release resources when the scene is hidden or removed. Record the devices and fallback paths actually exercised, and name any remaining limits.

## Targeted web-interface review

For a user-facing web change with material interaction or accessibility risk, offer the optional Vercel `web-design-guidelines` review after implementation and before acceptance or release. It is useful for concrete checks around keyboard and focus behavior, forms, loading and error states, responsive layout, semantics, motion, and browser performance.

Only run it when the skill is deliberately installed project-locally from a reviewed, pinned source and explicitly approved for the task. Review the changed UI files or a narrowly related pattern, not the whole repository by default. The upstream skill refreshes its rule source during a review, so record the reviewed files, source URL, and retrieval date with the findings.

Treat file-and-line findings as evidence to assess, not an automatic verdict. Existing product patterns, the product language and brand, and applicable accessibility requirements take precedence; Vercel-specific copy and brand preferences are not universal rules. Keep manual browser, assistive-technology, and acceptance checks where they are necessary.

## Review on two axes

Review a change on two separate axes and report them separately, so a pass on one cannot hide a failure on the other:

- **Spec:** does the change do what the issue and its acceptance criteria ask? Name requirements that are missing or partial, behavior nobody asked for, and behavior that looks implemented but wrong; quote the criterion for each.
- **Standards:** does the change follow `CODING_STANDARDS.md` and the existing conventions? Cite the rule for each violation. Common code smells (unclear names, duplicated logic, speculative generality, scattered edits for one change) are judgement calls, never hard violations, and a documented product rule overrides them. Skip what tooling already enforces.

When the same mechanical problem keeps coming back, propose an automated check (a lint rule, a test, a CI job) rather than another written rule; keep `CODING_STANDARDS.md` for judgement calls. The review stage, not the implementation, is where standards are enforced.

## Bring a review to an end

This applies to reviews outside the factory, which has its own limit on rework rounds. Run the checks and fix known issues first, so the review looks for what is still unknown.

1. **Check each finding against the code** before changing anything, including its severity. A finding from a reviewer, a bot, or another model is a claim, not a fact.
2. **Answer every finding.** Fix a real problem with the smallest change and prove the fix. Dispute a wrong one with evidence: a file and line, a test, or an output. Decline a minor or out-of-scope one in a sentence, and report it as a follow-up if it is worth keeping.
3. **Run another round only** when a material finding was open or behavior changed since the last review. Give the reviewer the original brief, what was fixed or disputed, and the diff since then; the round covers only the open findings and the changed code.
4. **Stop after three rounds.** If a material finding is still open, summarize both positions in a few lines and let the person decide. Reaching the limit is not an approval.
5. **Stop earlier when the review makes the pull request noticeably larger.** Ask before adding helpers, options, or tests that the original change did not need.

### Offer a second model

A model from another provider can notice what the model that wrote the change overlooks. Remind the person of this option, once per pull request, when the change is high-risk as defined above, when reviewer and author still disagree after a round, or when the same model wrote and reviewed a consequential change. Name an available model, what it should look at, and that the code goes to its provider.

Start it only when the person agrees or asks for it. One reviewer is enough; ask for findings, not for a score. It complements the separate verification for high risk and does not replace it.

## Use test-first selectively

Choose a test-first loop when the expected behavior is stable enough to describe before implementation and an executable test would reduce meaningful risk. It is especially useful for business rules, data transformations, authorization, API contracts, bug regressions, state transitions, and other deterministic behavior.

Do not require it for exploratory work, visual or copy changes, a still-unclear product decision, or behavior that can only be assessed credibly in the real interface or environment.

When test-first is appropriate:

1. Make the relevant acceptance criterion observable and agree on the intended behavior.
2. Let the developer, QA lead, or tech lead create a focused failing test that demonstrates the intended behavior and fails for the expected reason.
3. Implement the smallest change that makes the test pass, then refactor without changing the agreed behavior.
4. Run the proportionate regression and manual checks that the test cannot replace.

Expected values in a test come from an independent source: the issue's examples, a worked example, or a known-good literal. A test that recomputes the expected value the way the code does is tautological: it passes by construction and protects nothing.

The same holds for a mock of an outside system: take what it returns, raises, or stores from a recorded response, the dependency's documentation or types, or a contract test. A mock that behaves in a way the real dependency never would lets the test pass against behavior that does not exist.

Assert what users of the code can observe: return values, errors, stored state, and effects on outside systems. A test must fail when that behavior breaks and keep passing when only the internals change.

Treat a passing test as evidence, not as proof that the whole product change is ready. Keep the acceptance criteria, test evidence, and remaining limits visible in the issue or pull request.

## First public launch

Before a product first becomes publicly available, confirm proportionately — and record in the launch issue or pull request — that:

- errors are tracked and someone is notified;
- availability is monitored with a known alert path;
- the success signal from `PRODUCT.md` can actually be measured;
- authentication and costly endpoints are rate-limited;
- the privacy notices, data processing agreements, and deletion paths named in `PRODUCT.md` are in place;
- backups or data recovery and a rollback path exist;
- internal workflow files (`AGENTS.md`, `PRODUCT.md`, `DESIGN.md`, `docs/`, runtime skill directories) are not in the deployed artifact or not reachable, confirmed with a request against the public environment.

Mark an item not applicable only with a reason. This is a one-time readiness check, not a gate for every later release.

## Release and outcome

Do not treat a merge or deployment as completion. Before release, confirm the target environment, rollback path, monitoring or logs, and required approval. Do not deploy or change production systems without explicit authorization. After a deployment, run a short smoke check of the critical path against the production environment and record the result.

When the work was harder than it should have been, or review kept finding the same kind of problem, offer a retro with the `retro` skill: it improves the checks, standards, and context agents work with, not the product.

For changes with product impact, write the outcome check: signal, baseline if available, measurement window, owner, and the decision that the result will inform (iterate, scale, stop, or investigate).
