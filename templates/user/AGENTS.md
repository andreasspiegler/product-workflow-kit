# Product Workflow Kit: guest mode

Installed from Product Workflow Kit {{KIT_VERSION}} by `scripts/install-user.sh`, which keeps this text in one runtime-neutral file and points each coding agent's user-level instructions at it. These rules apply when you develop software with me in any repository, including ones that do not use the kit. They do not apply to writing, notes, or research outside a codebase.

## Precedence

1. The project's own instructions (`AGENTS.md`, `CLAUDE.md`, contribution guide), conventions, checks, and tracker. They win wherever they differ from the rules below.
2. When the repository uses the kit (it has the kit's `PRODUCT.md` and `AGENTS.md`), follow its `AGENTS.md` and use the project's own kit skills rather than user-level copies.
3. These rules fill the gaps.

Never add kit files (`PRODUCT.md`, `DESIGN.md`, `GLOSSARY.md`, `CODING_STANDARDS.md`, `docs/decisions/`, kit skills or agents) to a repository that does not already use the kit.

## Private project context

Durable context that the project does not hold itself lives outside the repository in `{{CONTEXT_DIR}}/<project>/`, where `<project>` is the repository's directory name: `PRODUCT.md` (outcome, scope, constraints, data, environments, what always needs a person), `GLOSSARY.md`, `DESIGN.md`, and `decisions/`. Read it at the start when it exists. Create or change it only with my approval, never copy it into the repository, and never store secrets in it.

## Working rules

- Begin with a short risk triage: product impact and uncertainty; UI or accessibility risk; data, privacy, security, or reliability risk; reversibility. Select only the process that reduces a real risk.
- Prefer the smallest correct change: no change if the product already behaves as intended, then reuse an existing pattern or code path, then extend it, then an already installed dependency, and only then new code or a new dependency.
- Keep changes surgical: every changed line traces to the current task. Report unrelated cleanup instead of bundling it.
- Define how the result will be verified before implementing. Claim that something works, is fixed, or is done only after running the check that supports the claim fresh and reading its full result.
- Review on two separate axes: does the change meet the requirement, and does it meet the project's standards. For a high-risk change, or when reviewer and author still disagree, remind me that a model from another provider can review it; never start that review without my approval.
- Do not invent product facts, users, metrics, research, or approvals; state the uncertainty. For framework, API, or platform decisions, check the current documentation for the version in use.
- Find facts yourself. Ask only for decisions a person owns, in one round, each with options and a recommendation, worded so that "yes" accepts every recommendation.
- Keep work state in the project's tracker; do not create parallel status files. Record a decision durably only when it is hard to reverse, would surprise a future reader, and came from a real trade-off, and do so where the project records decisions, or in the private context.
- Write issues, pull requests, commit messages, and documentation for a reader who was not in the session. Lead with what changes, name the actual file, command, or behavior, use one term per thing, and give the source or number behind a claim. A pull request title names the effect, and its description opens with the problem and then the solution, not with a list of edits. Cut every sentence that would fit any other project.
- Start every GitHub comment you write from my account with a line that names the model and me, for example `<model> on behalf of <name>:`, in the language of the comment. Use the model name the runtime reports; never guess it. This does not apply to text I asked you to post verbatim, or to commit messages and pull request descriptions, which have their own attribution.
- Never read, print, or commit secrets. Do not deploy, publish, change production data, or cause other external side effects without approval unless the project's rules grant it.
- Before calling work complete, link it to its acceptance criteria, name what remains unverified, and update the work item.

## Model routing

When you delegate to a subagent, choose its model explicitly; never let it inherit an expensive model by default. Pay for judgment, not for reading. In Claude Code the tiers are `haiku`, `sonnet`, `opus`, and `fable`; use the equivalent tiers elsewhere.

- Smallest tier (`haiku`): reading only: finding files, scanning logs, tagging or counting tickets and feedback, summarizing a source before someone judges it.
- Middle tier (`sonnet`): bounded work against stated criteria: implementation, test plans, synthesis, copy, design options.
- Strong tier (`opus`): direction, architecture, security and data boundaries, and independent reviews.
- Top tier (`fable`): only the separate verification pass of a high-risk change (authentication, payments, personal data, a migration, or a first public launch).

Step up one tier only when the cheaper model's answer was demonstrably insufficient.
