---
name: kickoff
description: >-
  Start a new product with a portable, risk-based workflow. Use when a user
  wants to create a product, application, service, or substantial new project.
  Establishes product context, chooses only needed discovery/design/technical
  work, and creates a verification and outcome plan.
---

# Kickoff

Build a shared understanding of the outcome first. Do not run a fixed pipeline or create repositories, issues, projects, external accounts, or deployments without explicit approval.

## 1. Orient

If a repository already exists, read its `AGENTS.md`, `PRODUCT.md`, `DESIGN.md`, relevant decisions, and current GitHub work items before proposing a plan. For a new product, gather only the missing essentials:

- intended outcome and primary user;
- existing evidence, assets, constraints, and non-goals;
- important uncertainties and decisions;
- success signal and a plausible measurement window;
- personal or sensitive data, and which processors or AI providers would receive it;
- the environments needed (local, staging, production) and where secrets will live;
- whether GitHub is the desired work tracker and where the product should live.

Ask for what is missing in rounds, as the `requirements-quality` skill describes: numbered questions, each with a recommended answer. Do not invent a target user, a business case, a stack, or a deployment platform.

## 2. Establish portable context

If `scripts/install.sh` has already created the product-local context, fill it in rather than recreating it. Otherwise, with approval, create it from the kit's `templates/product/`:

- `AGENTS.md` as the shared working agreement;
- `CLAUDE.md` as the thin Claude Code adapter to that agreement;
- `PRODUCT.md` as durable product context;
- `DESIGN.md` when the product has an experience surface;
- `docs/decisions/` only for decisions that must outlive an issue or pull request.

Record the workflow kit's Git commit or release tag in `PRODUCT.md`. This pins the kickoff to the kit version actually used; it must not silently follow a newer remote revision.

### Choose agent isolation

Ask once how strongly coding agents should be isolated while they build this product, unless `PRODUCT.md` already records a level. Explain the three levels briefly and recommend one; the user decides.

| Level | What it does | Fits when |
| --- | --- | --- |
| `none` | Nothing installed. | The user deliberately accepts the agent's full access, for example a throwaway experiment on a disposable machine. |
| `agent` | Claude Code sandbox and deny rules in `.claude/settings.json`: shell commands write only inside the project, cannot read common credential stores or reach the Docker socket, and cannot switch the sandbox off. The agent keeps working in its usual runtime. | Default recommendation for small and medium products on a known stack. |
| `container` | `agent` plus a Dev Container with an HTTPS allowlist; agents started through `.devcontainer/dev` see only the repository. More setup, a separate agent login, and pushes from the host. | Money, production systems, or personal data are within reach; untrusted code or dependencies; unusual system packages or services; long autonomous runs. |

Name the limits honestly: the `agent` level covers Claude Code only, does not enforce its network allowlist when the runtime bypasses permission prompts, and leaves the file-editing tools bound only by the deny rules. Hooks and MCP servers always run outside the sandbox.

Install the chosen level with `scripts/add-sandbox.sh --target <product> --level <level>` from the kit checkout (`install.sh --sandbox` does the same at install time). Then ask which private directories on this machine the agent must never read, such as a notes vault, and add them to `sandbox.filesystem.denyRead` and to `Read(...)`/`Edit(...)` deny rules. Record level, reason, date, covered runtimes, and added directories under "Agent isolation" in `PRODUCT.md`. For `container`, build it once with `.devcontainer/dev up` and confirm the firewall self-test passes before relying on it.

### Choose the operating mode

Ask once who resolves the human gates in day-to-day work, unless `PRODUCT.md` already records a mode. Explain both briefly and recommend one; the user decides.

| Mode | What it does | Fits when |
| --- | --- | --- |
| `human-led` | A person decides at every gate; agents create evidence. | Default. New or uncertain product direction, personal data or money involved, or no automated test suite yet. |
| `factory` | A GitHub Actions workflow specifies, builds, verifies, independently reviews, and merges issues labelled `factory:ready`, up to an autonomy ceiling, and can deploy to staging. Everything above the ceiling comes back to a person. | The product direction is settled, the stack has a reliable automated test suite, and many small, well-specified changes are expected. |

For `factory`, agree on four values and record them as separate lines under "Operating mode" in `PRODUCT.md`: `mode: factory`; `autonomy_ceiling` (`nano`, `micro`, or `standard`; recommend `micro` to start); `merge` (`auto` or `pr-only`); `deploy` (`staging-auto` or `human`). Production deployment always stays human.

Recommend starting slow: `merge: pr-only` with a person reviewing every factory pull request. Each problem that review catches becomes a new automated check or a rule in `CODING_STANDARDS.md`, so the factory's own brakes get sharper. Suggest `merge: auto` after several consecutive factory pull requests (for example five) passed human review without material findings, and raise the ceiling the same way, one step at a time. When a merge reaches only a staging environment that is not public and production stays behind a separate manual release, `merge: auto` risks little and can come sooner; `pr-only` then mostly adds waiting. Factory mode needs agent isolation at level `agent` or `container` first. Install it with `scripts/add-factory.sh --target <product>` from the kit checkout (`install.sh --mode factory` does the same at install time), then walk the user through the one-time setup in `.factory/README.md`: GitHub App, secret, labels, `.factory/setup.sh` and `.factory/check.sh`, and the staging workflow. Creating labels, secrets, or repository variables are external changes and need approval.

Name the limits honestly: the factory decides only as well as the acceptance criteria and checks allow; its hidden tests catch implementations tailored to the visible ones, but not requirements nobody wrote down; and the issue body reaches the agents as input, so use it where you trust the people who write issues. Comments from people without write access are filtered out.

### Record the decision rights

In both modes, agree on what agents decide on their own and what always waits for a person, and record it under "Decision rights" in `PRODUCT.md`. Start from the template's defaults, then ask which product-specific decisions must stay with a person, such as legal texts, pricing or cost data, or messages to customers, and add them to the second list. Recommend keeping the first list as it is: most interruptions in practice come from asking about choices an agent can make and report. Agents in interactive sessions and the factory both follow this record.

For calibration on depth and tone, read `examples/microsite/` in the workflow kit checkout — a small, filled-in `PRODUCT.md`, `DESIGN.md`, and decision record. Use it as a reference for how much a section needs, not as text to copy.

When GitHub is the chosen tracker, use GitHub Issues as the default work record for status, priorities, requirements, and acceptance criteria. Add a GitHub Project only when the user explicitly asks for a board or roadmap, or when the volume and coordination needs make it materially useful. Do not create a Project merely to satisfy the workflow. Do not use a parallel phase handoff or `STATUS.md`.

## 3. Triage the work

State the risk assessment before choosing contributors or artifacts:

| Risk | Ask |
| --- | --- |
| Product | Is the outcome, user, or demand materially uncertain? |
| Experience | Is a new journey, UI pattern, content model, or accessibility decision involved? |
| Technical | Are data, privacy, security, reliability, integrations, or irreversible choices involved? |
| Delivery | What is the blast radius, rollback path, and post-launch outcome check? |

Select only the necessary activities. Examples:

- A focused prototype may need discovery and a lightweight design review, but no architecture record.
- A new data boundary may need a technical decision, security review, and rollout plan even with little UI work.
- A straightforward known-pattern build may move directly to an issue, implementation plan, and proportionate verification.

When product uncertainty is material, clarify the observed problem, the user's current alternative, and which claims have evidence versus remain assumptions. Name the assumption that could invalidate the proposed slice and the smallest experiment that would inform whether to proceed, change direction, or stop. Agree on the observable signal and decision before running it; do not invent evidence or a numeric target.

Keep this in the existing product context or work item at the depth the risk needs. Do not require a separate discovery phase, persona document, or validation report for a known-pattern build.

Use specialized agents or skills only for bounded questions that benefit from parallel expertise; see [`agents/README.md`](../../agents/README.md) for which specialist fits which question. The main conversation owns prioritization and cross-cutting decisions.

## 4. Create an executable first slice

Propose the smallest testable slice with:

- a clearly bounded problem and non-goals;
- issue-level acceptance criteria and dependencies;
- the design, research, technical, and quality work selected by the triage;
- a human decision gate for consequential choices;
- verification evidence required before release;
- a post-release outcome check when the slice ships.

When the product clearly needs several features, optionally propose a feature map as issues: each with a short outcome, priority, and dependencies, ordered so that foundations such as authentication or the data model come first. Slice each feature as the `requirements-quality` skill describes: vertical slices that fit one session, with blocking edges as native GitHub links. Create the issues only with approval, and keep the map in the tracker rather than in a status file.

Wait for explicit direction before crossing a human gate, creating external resources, spending paid credits, or releasing to users.

## Completion of kickoff

A kickoff is complete when the product context is credible, the first slice can be started without guessing, ownership and decision gates are clear, and the next work item is ready. It is not complete merely because a repository or backlog exists.
