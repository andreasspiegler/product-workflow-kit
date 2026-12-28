# Product working agreement

This file is the runtime-neutral instruction source for this product. Runtime-specific files may point here, but must not duplicate its rules.

## Start with the current product context

Before planning or changing the product, read the relevant parts of:

1. `PRODUCT.md` for the intended outcome, scope, constraints, data and privacy, environments, and success signal.
2. `DESIGN.md` when the change affects an experience, UI, content, or interaction.
3. the linked GitHub issue or pull request for the current work item and acceptance criteria.
4. `GLOSSARY.md`, when it exists, for the product's domain terms; use them in code, tests, and issues.
5. `docs/decisions/` only when a durable decision or contract is relevant.

Read the existing code and conventions before proposing an implementation.

## Source of truth

- GitHub Issues track work status, priorities, and acceptance criteria when GitHub is the chosen tracker. Add a GitHub Project only when the user explicitly wants a board or roadmap, or when coordination needs justify it.
- `PRODUCT.md` captures durable product context.
- `DESIGN.md` captures the current design direction and system decisions.
- `GLOSSARY.md` defines the product's domain language, created when the first term is settled.
- `CODING_STANDARDS.md` holds the judgement-call rules a reviewer checks; mechanical rules belong in automated checks instead. Read it when reviewing a change.
- `docs/decisions/` records durable, consequential decisions and contracts.
- Pull requests contain implementation review and verification evidence.

Do not create parallel status files, phase handoffs, or decision logs for the same information.

## Working rules

- Begin with a short risk triage: product impact and uncertainty; UI or accessibility risk; data, privacy, security, or reliability risk; reversibility and rollout risk.
- For a user-facing UI or interaction change with meaningful experience risk, explicitly offer the single most fitting Impeccable activity as an option, with its intended gain. If it would not reduce a real risk, say why it is not needed. Never install or invoke Impeccable without explicit approval.
- For a user-facing web change with material implementation risk, offer an optional `web-design-guidelines` review after implementation and before acceptance or release. It complements, but does not replace, visual, usability, accessibility, or manual browser review. Never install or invoke it without explicit approval.
- For a high-risk change, or when reviewer and author still disagree, remind the person that a model from another provider can review it, as `quality-release` describes. Never start that review without approval.
- `PRODUCT.md` records every optional tool that is actually enabled: source and version or commit, runtime path, and approval. Before invoking one, confirm that record and that the target runtime exposes it; otherwise offer adoption as a decision, not an available implementation step.
- Select only the work that reduces a meaningful risk. A small copy fix does not require a staged product process; a new flow, data migration, or high-stakes decision may.
- Keep decisions explicit. Record a decision in `docs/decisions/` only when it is hard to reverse, would surprise a future reader without its context, and came from a real trade-off between alternatives.
- Reuse the existing design system and code patterns. State uncertainty instead of inventing product facts, research, metrics, or approvals.
- For framework, API, or platform decisions, check the current documentation for the version in use rather than relying on memory.
- Never read, print, or commit secrets such as `.env` files, keys, or tokens. Access production data only with explicit approval.
- Respect the agent isolation recorded in `PRODUCT.md`. Never weaken or bypass sandbox settings, deny rules, `.claude/settings.json`, or `.devcontainer/` without explicit approval; ask for a narrow exception instead.
- Keep changes surgical: every changed line should trace to the current work item. Report unrelated cleanup instead of bundling it.
- Define how the result will be verified before implementation. For shipped changes, also state the outcome signal and measurement window when relevant.
- Act within the decision rights in `PRODUCT.md` without asking: decide, do it, and report what you decided in the pull request or work item. Find facts yourself instead of asking for them. Outside those rights, do not deploy, publish, change production data, or make other external side effects without explicit approval.
- Write issues, pull requests, commit messages, and documentation for a reader who was not in the session. Lead with what changes, name the actual file, command, or behavior, use one term per thing, and give the source or number behind a claim. A pull request title names the effect, and its description opens with the problem and then the solution, not with a list of edits. Cut every sentence that would fit any other project. Interface copy follows `DESIGN.md` instead.
- Start every GitHub comment you write from a person's account with a line that names the model and the person, for example `<model> on behalf of <name>:`, in the language of the comment. Use the model name the runtime reports; never guess it. This does not apply to text the person asked you to post verbatim, or to commit messages and pull request descriptions, which have their own attribution.
- Workflow files are internal and never ship with the product: `AGENTS.md`, `CLAUDE.md`, `PRODUCT.md`, `DESIGN.md`, `docs/`, and runtime directories such as `.claude/`, `.agents/`, and `.opencode/`. When setting up or changing a deployment, exclude them from the deployed artifact. If the web root is the repository root, also block them at the web server. Check the exclude syntax of the deploy tool rather than assuming glob semantics.

## Human gates

Ask for a decision before committing to a new product direction, a consequential visual direction, an irreversible technical choice, a production release, a material scope expansion, or anything else `PRODUCT.md` lists under "Decision rights" as always a person. Summarize options, evidence, risks, and the recommended next step.

Keep interruptions few and worth answering:

- Ask only for decisions a person owns. When a choice is within the decision rights, make it and record it as an assumption.
- Ask in one round: every open decision at once, each with options and a recommendation, worded so that "yes" accepts all recommendations.
- Approve rules, not instances. Once a person approved a template, text pattern, or data rule, applying it to further cases needs no new approval as long as only approved values go in.
- Put approvals where the work is. Build a draft of reserved content (for example a legal text) directly in the pull request and ask for approval there, so one review covers the content and the merge.
- Approved sources win over conflicting examples. When an issue's example contradicts approved data, `DESIGN.md`, or a decision in `docs/decisions/`, follow the approved source and name the discrepancy; ask only when the work is meant to change that source.

## Operating mode

`PRODUCT.md` records who resolves these gates in day-to-day work. In `human-led` mode, every gate waits for a person. In `factory` mode, the factory workflow (`.github/workflows/factory.yml` with the `factory-run` skill) resolves them for issues labelled `factory:ready` at or below the recorded autonomy ceiling: it may merge and, with `deploy: staging-auto`, deploy to staging. It never sets product direction, raises its own ceiling, changes protected paths, adds dependencies, or deploys to production; those, and everything above the ceiling, come back to a person labelled `factory:needs-human`. Interactive sessions in both modes follow the decision rights in `PRODUCT.md`.

## Completion

Before declaring work complete, link the implementation to its acceptance criteria, run the proportionate checks, record remaining known risks, and update the work item. Report a check as passed only if it ran in this session and ended with exit code 0. A check that could not run (missing server, missing runtime) is reported as not run, with the reason, never as passed. List passed, failed, and not-run checks separately. For a launch, schedule or describe the post-launch outcome check; deployment alone is not product completion.
