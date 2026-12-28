# Product Workflow Kit

A portable, risk-based workflow kit for building digital products with Claude Code, Codex, or OpenCode.

V4 adds a second operating mode. Each product chooses at kickoff who resolves the human gates in day-to-day work: a person (`human-led`, the default) or a GitHub Actions software factory that specifies, builds, verifies, reviews, and merges well-specified issues up to a recorded autonomy ceiling (`factory`). Both modes share one product context, risk triage, selective specialist work, and outcome learning after launch. GitHub Issues remain the default work record when GitHub is chosen.

> V4 is the current state of `main`. It is a major release because the product templates changed structure: `PRODUCT.md` gains an "Operating mode" section, `CODING_STANDARDS.md` is installed, and `AGENTS.md` adds the glossary, coding standards, the three-part test for durable decisions, and the operating-mode rules. Existing products keep working on their pinned version; see [Upgrading to v4](#upgrading-to-v4). V3 removed the legacy V1 commands and hook. Run `git tag -l` for released versions.

**At a glance:** [how to choose between human-led and factory](https://andreasspiegler.github.io/product-workflow-kit/operating-modes.html), a visual guide in German ([HTML source](docs/operating-modes.html), [PNG overview](docs/operating-modes.png)).

## The model

```text
Workflow Kit (versioned Git repository)
        │ explicit local update
        ▼
Product-local context (pinned kit commit)
  ├── AGENTS.md            shared working agreement
  ├── PRODUCT.md           outcome, scope, constraints, data, environments, decision rights, success signal
  ├── DESIGN.md            reusable experience and design direction
  ├── CODING_STANDARDS.md  judgement-call rules a review checks
  ├── GLOSSARY.md          domain language, created with its first term
  └── docs/decisions/      durable decisions and contracts
        │
        ▼
Runtime adapters
  Claude Code · Codex · OpenCode
```

The Git repository is the source of the kit. Each product uses a reviewed local copy or symlink and records the exact kit Git commit or release tag in `PRODUCT.md`. A kickoff never silently downloads a newer remote revision.

## From idea to product

The kit is a loop, not a pipeline. Every change starts from product context, passes a risk triage, is built as a small slice, and is verified before release. Everything else — sharper requirements, decision records, design work — is added only when the triage finds a risk it would reduce.

```text
Idea
 │  kickoff ─────────────────► PRODUCT.md · DESIGN.md · risk triage
 ▼
Slice as issue ──────────────► scope, non-goals, acceptance criteria
 │  requirements-quality         only if the requirement is ambiguous or high-impact
 │  product-design               only with real experience or accessibility risk
 │  docs/decisions/              only for decisions that outlive the issue
 ▼
Build ── feature ────────────► smallest correct change, scoped diff
 ▼
Verify & release ── quality-release ► evidence, explicit release approval
 ▼
Learn ───────────────────────► outcome signal → iterate · scale · stop · investigate
 │
 └──► next slice via feature
```

| Step | Question it answers | Skill | Result | Skip when |
| --- | --- | --- | --- | --- |
| Frame the product | What outcome, for whom, within which constraints? | [`kickoff`](skills/kickoff/SKILL.md) | `PRODUCT.md` (including data, privacy, and environments), `DESIGN.md`, pinned kit version, risk triage, optional feature map as issues | The product already has current context — start with `feature`. |
| Cut a slice | What is the smallest testable step? | `kickoff` or `feature` | Issue with problem, non-goals, acceptance criteria, selected risk work, human gates | Never. |
| Sharpen the specification | What exactly must be true, including conditions and failure cases? | [`requirements-quality`](skills/requirements-quality/SKILL.md) | Clearer acceptance criteria in the same issue | The requirement is clear and low-risk. |
| Record durable decisions | Which decision or contract must outlive this issue? | Any step; optional [`sot-builder`](skills/sot-builder/SKILL.md) for a guided record | Record in `docs/decisions/` from its `TEMPLATE.md` | The decision only matters inside the issue or pull request. |
| Shape the experience | Does the journey, interface, or content work for real users? | [`product-design`](skills/product-design/SKILL.md) | Design read, flow or UI direction, updates to `DESIGN.md` | The change has no meaningful UI, interaction, content, or accessibility risk. |
| Build | What is the smallest correct change? | [`feature`](skills/feature/SKILL.md) | Pull request whose every line traces to the issue | Never. |
| Verify and release | Does it meet the criteria, and is it safe to ship? | [`quality-release`](skills/quality-release/SKILL.md) | Verification record mapping each criterion to evidence, rollback path, explicit release approval, first-launch readiness, production smoke check | Never skip verification; its depth scales with risk. |
| Learn | Did the change achieve the intended outcome? | `quality-release` | Outcome check: signal, window, owner, and the decision it informs | The change has no material intended outcome. |
| Improve the environment | What should agents do differently next time? | [`retro`](skills/retro/SKILL.md) | At most three evidence-backed changes to checks, coding standards, glossary, or context | The work went smoothly and review found nothing recurring. |

There is no separate specification document. The specification of a slice lives in its issue as acceptance criteria; only decisions and contracts that must outlive the issue move into `docs/decisions/`. The repository keeps durable context, the tracker keeps work state.

Human decision gates stay explicit at every step: consequential choices, external resources, paid tools, and releases wait for approval. `PRODUCT.md` records the product's decision rights: what agents decide on their own and report, and what always waits for a person. Agents ask only for the second, in one round with recommendations. [`examples/microsite`](examples/microsite/) shows a filled `PRODUCT.md`, `DESIGN.md`, and one decision record for calibrating depth.

## What V3 and V4 establish

| Earlier setup | Now |
| --- | --- |
| Fixed seven-phase pipeline | Risk triage selects only discovery, design, technical, quality, and release work that is useful. |
| Handoff documents and `STATUS.md` | GitHub Issues track work state; a Project is optional when a board or roadmap adds coordination value. The repository contains only durable product, design, and decision context. |
| Nano Banana → v0 as the design path | Reference discovery, Claude Design, Impeccable, image generation, and v0 are selected for a concrete purpose. |
| One Claude Code setup | Portable core plus thin, project-local adapters for Claude Code, Codex, and OpenCode. |
| Deployment as the finish line | Relevant releases include a post-launch signal and a decision to iterate, scale, stop, or investigate. |
| Every gate waits for a person | Each product chooses `human-led` or `factory` mode. The factory takes gates only up to its autonomy ceiling, escalates fixed gates with a round of questions, and never deploys to production. (V4) |
| Questions one at a time, terms used loosely | Questions in rounds with recommended answers; domain language in `GLOSSARY.md`. (V4) |
| Agents ask before every routine step | Recorded decision rights: agents decide and report how to build, test, and ship to staging; only reserved decisions wait for a person, in interactive sessions and the factory alike. (V4.1) |
| One review pass | Review on separate Spec and Standards axes, with `CODING_STANDARDS.md` read at review time and mechanical rules turned into automated checks. (V4) |

## Skills

| Skill | Installed by default | Use it for |
| --- | --- | --- |
| [`kickoff`](skills/kickoff/SKILL.md) | Yes | Starting a new product and creating credible, pinned product context. |
| [`feature`](skills/feature/SKILL.md) | Yes | Extending an existing product from its current context and risk profile. |
| [`requirements-quality`](skills/requirements-quality/SKILL.md) | Yes | Clarifying complex, high-impact, or uncertain requirements directly in their issue. |
| [`product-design`](skills/product-design/SKILL.md) | Yes | User journeys, reference discovery, design systems, motion/3D decisions, UX/a11y review, and optional design tools. |
| [`quality-release`](skills/quality-release/SKILL.md) | Yes | Proportionate tests, release readiness, rollout risk, and outcome checks. |
| [`retro`](skills/retro/SKILL.md) | Yes | Improving how agents work on the product after finished work: automated checks, coding standards, glossary, and context, backed by evidence. |
| [`sot-builder`](skills/sot-builder/SKILL.md) | No — select with `--skill` | Guided durable decision and contract records; the name is kept for compatibility. |
| [`nano-banana`](skills/nano-banana/SKILL.md) | No — select with `--skill` | Optional, authorized visual exploration only. |
| [`factory-run`](skills/factory-run/SKILL.md) | Only with `--mode factory` | Headless spec, build, and review stages of the factory workflow. |

The role briefs in [`agents/`](agents/) are specialist perspectives, not an obligatory relay race. The main conversation owns scope and cross-cutting decisions; delegate only bounded independent questions. See [`agents/README.md`](agents/README.md) for which specialist fits which question, and install one with `--agent <name>` below.

## Start a product with a pinned kit version

From the workflow kit checkout, install the shared context and selected skills into an existing product repository:

```bash
./scripts/install.sh --target ../my-product --runtime claude
```

The installer copies the product context (`CLAUDE.md` only when Claude Code is a selected runtime), records the current kit version (nearest Git tag, or commit if untagged) and date in `PRODUCT.md`, and installs the six core skills locally (`kickoff`, `feature`, `requirements-quality`, `product-design`, `quality-release`, `retro`). `--skill` replaces that default selection, so name every skill you want, including optional ones such as `sot-builder`. It refuses to overwrite existing context or skill files and never changes global configuration, hooks, plugins, permissions, or connectors.

Choose a different or additional runtime deliberately:

```bash
./scripts/install.sh --target ../my-product --runtime codex --runtime opencode
./scripts/install.sh --target ../my-product --runtime claude --skill kickoff --skill feature
```

Use `--kit-version <version>` only when installing from a non-Git kit archive or when pinning a specific release value. Then fill the outcome, user, scope, non-goals, constraints, data and privacy, environments, success signal, and optional-tool state in `PRODUCT.md`. Start the first issue only after its acceptance criteria and the selected risk-reduction work are clear.

### Agent isolation

Each product decides how strongly coding agents are isolated while they work on it. The `kickoff` skill asks; `feature` asks once for existing products without a record. `scripts/add-sandbox.sh` installs the chosen level, for new and existing products alike, and `install.sh --sandbox <level>` does the same at install time:

```bash
./scripts/install.sh --target ../my-product --runtime claude --sandbox agent
./scripts/add-sandbox.sh --target ../existing-product --level container --stack python --app-port 8000
```

| Level | Installs |
| --- | --- |
| `none` | Nothing; the decision is recorded in `PRODUCT.md`. |
| `agent` | `.claude/settings.json`: Claude Code sandbox (shell writes only inside the project, no credential stores, no Docker socket, no opt-out) and deny rules for the file tools. |
| `container` | `agent` plus `.devcontainer/` with a pinned image, an HTTPS allowlist, read-only host-executed files, and a `dev` launcher. Stacks: `python`, `node`, `generic`. |

Both levels cover Claude Code only. Private directories on the machine, such as a notes vault, are added per product during kickoff because they differ between people and devices.

### Operating mode

<a href="docs/operating-modes.png"><img src="docs/operating-modes.png" alt="German workflow diagram showing both operating modes, from a shared brief through human-led or factory work to production release and outcome review by a person" width="720"></a>

Each product also decides who resolves the human gates in day-to-day work. `kickoff` asks; `feature` asks once for existing products without a record.

| Mode | What happens |
| --- | --- |
| `human-led` | Default. A person decides at every gate; agents create evidence. |
| `factory` | Labelling an issue `factory:ready` starts a GitHub Actions workflow: Claude writes visible acceptance tests and hidden tests, implements and opens a pull request without seeing the hidden tests, a deterministic stage re-runs every check including the hidden tests and rejects changes to protected paths or dependencies, a second Claude pass reviews with a fresh context, and the workflow merges and optionally deploys to staging. Failed checks or reviews go back for up to two rework rounds. Issues that are too big are proposed as sub-issues with dependencies and, after approval, worked through one at a time; every tenth merge triggers a retro pull request. Work above the autonomy ceiling, and every gate the factory may not take, comes back labelled `factory:needs-human` with a question and options; answering in the issue restarts the factory. A stage that fails for another reason is retried once automatically; after that, replying `retry` restarts it. Agents only see comments from people with write access. |

```bash
./scripts/install.sh --target ../my-product --runtime claude --sandbox container --mode factory --stack node
./scripts/add-factory.sh --target ../existing-product --stack python
```

`PRODUCT.md` records `mode`, `autonomy_ceiling` (`nano`, `micro`, or `standard`), `merge` (`auto` or `pr-only`), and `deploy` (`staging-auto` or `human`); the workflow reads these values before any agent runs. Production deployment always stays human. Factory mode needs agent isolation at level `agent` or `container` and a one-time manual setup (Claude GitHub App, secret, labels, check scripts, staging workflow) described in [`templates/factory/README.md`](templates/factory/README.md), which is installed as `.factory/README.md`. Interactive sessions in both modes follow the decision rights recorded in `PRODUCT.md`.

The product can deliberately upgrade later: review the newer kit version, update the local skill copy or symlink, and record the new version in `PRODUCT.md`.

### Versioning

Releases are tagged `vMAJOR.MINOR.PATCH` on `main`. Bump MAJOR for a breaking change to a skill's contract or a template's structure, MINOR for a new skill or capability, PATCH for fixes and docs. `scripts/install.sh` pins to the nearest tag automatically; run `git tag -l` in the kit checkout to see available versions.

### Upgrading to v4.1

V4.1 replaces "ask before every external step" with recorded decision rights and makes the factory more robust. A product on v4.0 keeps working; to upgrade:

1. Add the "Decision rights" section from `templates/product/PRODUCT.md` to `PRODUCT.md`, keep or adjust its defaults, and move product-specific gates (for example legal texts or pricing data) into its second list.
2. Merge the changed lines of `templates/product/AGENTS.md` into the product's `AGENTS.md`: the working rule on decision rights, the "Human gates" section, and the last sentence of "Operating mode".
3. Update the local skill copies (`factory-run`, `feature`, `kickoff`).
4. In factory mode, replace the three workflows and `.factory/README.md` with the new templates, re-applying any local changes, and check that `.factory/setup.sh` installs everything the tests need on a fresh runner, such as browsers.
5. Record the new version and the date in `PRODUCT.md`.

### Upgrading to v4

A product on v3 keeps working until it deliberately upgrades. To upgrade:

1. Review the changes between the product's pinned version and `v4.0.0` in the kit checkout.
2. Update the product's local skill copies (or symlinks) for the runtimes it uses.
3. Add the "Operating mode" section from `templates/product/PRODUCT.md` to `PRODUCT.md` and record `mode: human-led`, or install factory mode with `scripts/add-factory.sh` and record its values.
4. Copy `templates/product/CODING_STANDARDS.md` into the product root, and merge the new `AGENTS.md` lines on the glossary, coding standards, durable decisions, and operating mode into the product's `AGENTS.md`.
5. Record `v4.0.0` and the date in `PRODUCT.md`.

## Work in repositories that do not use the kit

Some repositories must not receive kit files, for example a client's codebase. Guest mode brings the kit's working rules, skills, and role agents to them at user level, outside any repository:

```bash
./scripts/install-user.sh                                                  # Claude Code
./scripts/install-user.sh --runtime claude --runtime codex --runtime opencode
```

It follows the same pattern as a kit product: one runtime-neutral file holds the rules, and each runtime's own instructions only point at it.

| Installed | What it does |
| --- | --- |
| `~/.config/product-workflow-kit/AGENTS.md` | The working rules and model routing. The project's own instructions and conventions always win; the rules only fill gaps and forbid adding kit files to the repository. |
| Claude Code: a marked block in `~/.claude/CLAUDE.md` | Imports the rules file with `@`, plus a note on the skills and agents below. |
| Claude Code: `skills/kit-feature`, `kit-requirements-quality`, `kit-quality-release`, `kit-product-design`, `kit-retro` | Guest copies of the skills. They read the project's README, contribution guide, agent instructions, and tracker in place of the kit files and put their results into the issue, the pull request, or the conversation. The `kit-` prefix matters: in Claude Code a personal skill takes precedence over a project skill of the same name, so unprefixed copies would override a kit product's pinned skills. Each copy also hands over to the product's own skill when it finds the kit's `PRODUCT.md`. |
| Claude Code: `agents/` | The role briefs with their model routing. A project agent of the same name takes precedence, so kit products keep their pinned agents. |
| Codex: a marked block in `~/.codex/AGENTS.md` | The rules as text, because Codex has no import syntax. Codex ignores this file while a non-empty `AGENTS.override.md` sits next to it; the script warns about that. |
| OpenCode: a marked block in `~/.config/opencode/AGENTS.md` | The rules as text. Without this file, OpenCode reads `~/.claude/CLAUDE.md` instead, which it cannot follow to the imported rules. |

Text outside the marked blocks stays untouched. Context worth keeping that the project does not hold, such as its outcome, domain terms, or decisions, goes into a private folder outside the repository, `~/.product-context/<project>/`, and only with your approval. `kickoff` and factory mode stay with kit products.

Run the script again after updating the kit checkout, with the same runtimes, to update the installation; it replaces only what its manifest lists and refuses to overwrite skills or agents it did not install. Choose a subset with `--skill` and `--agent` or `--no-agents`, and remove everything with `--uninstall`.

## Maintainer checks

Run the installer smoke tests before tagging a release. `test-install.sh` creates a temporary product directory, installs the core skills for Claude Code, Codex, and OpenCode, checks the optional-agent path, confirms overwrite protection, checks that a Codex-only install gets no `CLAUDE.md`, renders both agent isolation levels, and installs factory mode. `test-install-user.sh` installs guest mode into a temporary user directory and checks updates, overwrite protection, and a clean uninstall:

```bash
./scripts/test-install.sh
./scripts/test-install-user.sh
```

## Manual installation

Use the installer above for normal setup. The following project-local copy examples remain available for teams that need a deliberately custom installation; symlinks are appropriate only when the project intentionally follows changes in a local kit checkout.

### Claude Code

```bash
mkdir -p .claude/skills
cp -R "$WORKFLOW_KIT/skills/kickoff" "$WORKFLOW_KIT/skills/feature" \
  "$WORKFLOW_KIT/skills/requirements-quality" "$WORKFLOW_KIT/skills/product-design" \
  "$WORKFLOW_KIT/skills/quality-release" "$WORKFLOW_KIT/skills/retro" \
  .claude/skills/
```

Use the role briefs only when the team wants Claude Code subagents, by adapting selected files from `agents/` into `.claude/agents/`. Project hooks and permissions remain explicit, project-local choices.

### Codex

```bash
mkdir -p .agents/skills
cp -R "$WORKFLOW_KIT/skills/kickoff" "$WORKFLOW_KIT/skills/feature" \
  "$WORKFLOW_KIT/skills/requirements-quality" "$WORKFLOW_KIT/skills/product-design" \
  "$WORKFLOW_KIT/skills/quality-release" "$WORKFLOW_KIT/skills/retro" \
  .agents/skills/
```

Keep `AGENTS.md` in the product root. Configure only the Codex-specific agent, permission, or connector capabilities actually needed by the product.

### OpenCode

```bash
mkdir -p .opencode/skills
cp -R "$WORKFLOW_KIT/skills/kickoff" "$WORKFLOW_KIT/skills/feature" \
  "$WORKFLOW_KIT/skills/requirements-quality" "$WORKFLOW_KIT/skills/product-design" \
  "$WORKFLOW_KIT/skills/quality-release" "$WORKFLOW_KIT/skills/retro" \
  .opencode/skills/
```

OpenCode can also discover project skills in `.agents/skills/`; use one local convention per product. Put OpenCode-specific agents, providers, and permissions in `.opencode/` only when required.

See [runtime adapters](docs/runtime-adapters.md) for the portability boundary and update policy.

## Design references and optional capabilities

For a new surface, redesign, or unresolved direction, `product-design` actively seeks a small set of relevant references, normally three to five. Each links a specific example and explains its relevance, the principle to adapt, and its limits. Revisit the search when the direction or user context changes; routine changes within an established system do not need another search.

| Resource | Use when |
| --- | --- |
| [Dribbble](https://dribbble.com/) | Exploring typography, composition, visual directions, and interface details. |
| [Awwwards](https://www.awwwards.com/) | Studying distinctive live websites, storytelling, and interaction. |
| [Mobbin](https://mobbin.com/) | Comparing real product screens, states, and connected flows. |
| [Lummi](https://www.lummi.ai/) | Exploring image direction, illustrations, or visual assets; check rights before use. |
| [Claude Design](https://support.claude.com/en/articles/14604397-set-up-your-design-system-in-claude-design) | A new design system, inconsistent styling, or meaningful prototype alternatives warrant an explicit offer. Use a compact product brief and review the output before adopting it. |
| [GSAP](https://gsap.com/docs/v3/) | Coordinated timelines, scroll-driven storytelling, or complex SVG animation justify more than native animation. |
| [Three.js](https://threejs.org/) | Interactive product views, spatial explanations, or a defining 3D scene justify live 3D. |

Reference access uses available, authorized tools; unavailable accounts or paid access are stated as limitations. Claude Design is optional and works through a manual brief and artifact handoff when a runtime integration is unavailable. Enabled authoring tools are recorded in `PRODUCT.md`; accepted design rules belong in `DESIGN.md` and the actual product components. Slice-specific explorations stay in the issue or pull request.

GSAP and Three.js are implementation options, not bundled dependencies. Choose the intended effect first, compare a simpler alternative, and assess mobile performance, accessibility, maintenance, and fallback behavior before adding a dependency. `quality-release` includes focused motion and 3D checks. None of these resources adds a mandatory phase or authorizes installation, paid access, or external publication.

## Curated external influences

These sources inform selected decision points in the kit. They are not bundled dependencies: external skills are considered only when they have been reviewed, deliberately installed project-locally from a pinned source, and explicitly approved for the task.

| Source | What the kit uses it for | How it is handled |
| --- | --- | --- |
| [Impeccable](https://impeccable.style/) | UI changes with meaningful experience risk. | `product-design` explicitly offers one fitting activity — such as `shape`, `critique`, `clarify`, `distill`, `polish`, or `audit` — at the relevant moment. An offer is not an installation or invocation. |
| [Taste Skill](https://www.tasteskill.dev/) | Establishing a UI direction before design or implementation. | The kit adopts its compact **design read**: surface or journey, user, intended interaction and visual language, and the existing system it should follow. It does not install the external skill. |
| [Emil Kowalski's skills](https://emilkowal.ski/skill) | Purposeful motion and complex interaction decisions. | The kit uses the underlying principles: motion must earn its place, established accessible primitives come before hand-rolled interactions, and motion needs targeted verification. `animate`, `review-animations`, `find-animation-opportunities`, and `prototype` remain optional local additions for dedicated work. From [`pick-ui-library`](https://github.com/emilkowalski/skills/blob/main/skills/pick-ui-library/SKILL.md), `feature` adopts naming the task first and recommending one candidate, and adds a maintenance check; the fixed library list is not adopted because it goes stale. |
| [Ponytail](https://github.com/dietrichgebert/ponytail) | Keeping implementation proportionate. | The kit adopts the implementation ladder, root-cause check, executable proof for nontrivial deterministic logic, and explicit upgrade triggers. `ponytail-review` and `ponytail-audit` are optional, project-local review aids — never an always-on plugin or a replacement for product, security, accessibility, or correctness review. |
| [Vercel Web Interface Guidelines](https://vercel.com/design/guidelines) | Checking implemented web interfaces for concrete interaction, accessibility, responsive, and browser-quality risks. | `web-design-guidelines` is an optional, project-local code audit after implementation and before acceptance or release. It reviews changed UI files, records source/date/scope, and complements rather than replaces manual browser, product, or accessibility review. Vercel-specific copy and brand preferences are not adopted as product rules. |
| [Playwright CLI](https://github.com/microsoft/playwright-cli) | Checking a focused web interaction in a browser when existing tools do not suffice or repeatable browser work would reduce risk. | `quality-release` treats it as an optional, product-local tool; record the enabled version and approval in `PRODUCT.md`. An interactive run records evidence for that run; durable regression protection requires a repeatable test with assertions. Neither CLI nor external skill is installed by the kit. |
| [Matt Pocock's skills](https://github.com/mattpocock/skills) | Requirements interviews, domain language, review, and running a factory safely. | The kit adopts questions in rounds with recommended answers, a lazily created `GLOSSARY.md`, the three-part test for durable decisions, review on separate Spec and Standards axes with `CODING_STANDARDS.md` read at review time, the tautological-test check, and "start slow" for factory mode. Vertical slices with blocking edges (`to-tickets`) and the finding categories in `retro` closely follow his skills too. As read at commit [`688f28b`](https://github.com/mattpocock/skills/tree/688f28b1fffc493a91d0d92f4a41ec1a8a853194), it also adopts a failing command before any theory about a hard bug (`diagnosing-bugs`), a clickable throwaway prototype for questions about rules and states (`prototype`, with `LOGIC.md` as a pinned reference), leaving vague work unsliced (`wayfinder`), qualifying ambiguous generic terms (`domain-modeling`), mocks that follow the real dependency (`tdd`), and before-and-after evidence with a plain statement on reversibility (`pr`). `improve-codebase-architecture` and `codebase-design` are pinned references for an architecture check that `feature` runs only on request and that ends with a report. The skills themselves are not installed. Not adopted: the exhaustive user-story list in `to-spec`, one background agent per ticket for maximum concurrency in `implement-spec`, and the `.out-of-scope/` files in `triage`, which would sit beside GitHub Issues as a second record. |
| [Software Factory by AlexPEClub](https://github.com/AlexPEClub/software-factory) | Factory mode. | The kit adopts hidden acceptance tests the build stage never sees, questions with options and a restart on the answer, bounded rework rounds, agents that only see trusted comments, and an explicit assumptions and confidence line in factory pull requests. It keeps GitHub-hosted runners instead of a self-hosted server. |
| [Karpathy guidelines](https://github.com/multica-ai/andrej-karpathy-skills) | Keeping diffs scoped to the request. | The kit adopts only the surgical-changes rule: no drive-by refactoring or reformatting, report unrelated dead code instead of deleting it, and trace every changed line to the work item. Its other rules are already covered by `requirements-quality` and the implementation ladder; its "fewer lines" heuristic is not adopted because simplicity is not a line-count target. It is not installed as a skill. |
| [shadcn/ui](https://ui.shadcn.com/) and [Base UI](https://base-ui.com/) | Choosing an accessible interaction primitive for a React web product that has no library yet. | `feature` names them as the first candidates to evaluate; neither is a default dependency, and existing Radix products stay on Radix. The shadcn skill is not adopted: it runs the unpinned `shadcn@latest` CLI when it loads, which conflicts with the kit's reviewed, pinned sources. |
| [pstack](https://github.com/cursor/plugins/tree/main/pstack) | Evidence for risky changes, tests, new checks, and written work. | As read at commit [`3f7f415`](https://github.com/cursor/plugins/tree/3f7f415a493a0d5d42c8a178469f0146e8e7f6a1/pstack), the kit adopts proving the fact a change depends on (`blast-radius`), tests that survive a change of internals (`principle-test-behavior-not-implementation`), showing that a new check fails on the real mistake (`correct`), and a short rule for issues, pull requests, and documentation (`unslop`, `technical-writing`). `create-verification-skill` is a pinned reference for an optional product verification skill that `quality-release` offers when its trigger applies. pstack is not installed: `poteto-mode` lets agents post to chat and update tickets without asking, `arena` and `swarm` conflict with the kit's model routing, and `show-me-your-work` keeps a parallel decision log. |
| [tstack](https://github.com/t3dotgg/tstack) | Ending reviews, choosing which tests to keep, picking up older work, and writing on GitHub. | As read at commit [`b4260d8`](https://github.com/t3dotgg/tstack/tree/b4260d887cf22bd26617cdf86847138577d46414), the kit adopts a review loop that checks each finding, ends after three rounds, and stops when the pull request grows (`sol-loop`), pull requests that open with the problem and a separate decision on which tests to keep (`file-pr`), the choice between updating, reworking, and closing older work (`modernize`, with the short status report from `catch-up`), and naming the model in comments written from a person's account (`leaving-pr-comments`). A review by another provider's model is a reminder and never starts by itself. tstack is not installed: `full-send` merges unattended without factory mode's autonomy ceiling and hidden tests, `council` repeats reviews by three models until each is satisfied or gives full marks, `catch-up` closes pull requests without asking, and `babysit-pr` watches CI and review bots, which is left to the runtime. `full-stop` and `takeover` are not adopted for now: decision rights cover most of the first, and the second matters only when work is taken over from other contributors. |

The links are sources and implementation references, not recommendations to install every skill. The product-local kit remains the source of truth for which workflows are available in a product.

## Repository layout

```text
agents/                 optional specialist role briefs
docs/                   adapter guide and the operating-modes overview
examples/               worked example for calibrating PRODUCT.md/DESIGN.md depth
scripts/                installers (product, guest mode, agent isolation, factory) and smoke tests
skills/                 canonical workflow skills
templates/product/      product-local shared context
templates/user/         guest-mode rules (AGENTS.md), Claude Code adapter, and skill section
templates/sandbox/      agent isolation templates (Claude Code settings, Dev Container)
templates/factory/      factory mode workflow and setup checklist
```

## Principles

- Product outcome before process compliance.
- One portable core; runtime-specific behavior stays in thin adapters.
- GitHub Issues track work state when selected; add a Project only for a requested board or a real coordination need. Product files capture only durable context.
- Tools create evidence, never replace user decisions — unless a product deliberately chooses factory mode, and then only up to its recorded ceiling.
- Risk determines depth of work and verification.
- Deployment needs explicit authorization; a product learns after it ships.
