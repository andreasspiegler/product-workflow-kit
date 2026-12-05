---
workflow_kit:
  source: andreasspiegler/product-workflow-kit
  version: "{{WORKFLOW_KIT_VERSION}}"
  installed_at: "{{DATE}}"
---

# Product

## Outcome

<!-- What change for whom should this product create? -->

## User and context

<!-- Primary user, situation, and job to be done. Link research rather than copying it. -->

## Current scope

<!-- The smallest meaningful current scope. -->

## Non-goals

<!-- Explicitly excluded work and assumptions that are still unproven. -->

## Constraints

<!-- Time, technical, legal, privacy, business, or team constraints. -->

## Data and privacy

<!-- Personal or sensitive data the product processes; which processors or AI providers receive which data; minimization before sharing; retention, deletion, and export; data processing agreements and privacy notices. Write `No personal data.` if none. -->

## Environments

<!-- Local, staging, and production setup; where secrets live and who can access them; who may deploy; how deployments exclude internal workflow files (see `AGENTS.md`). -->

## Agent isolation

<!-- How strongly coding agents are isolated while working on this product: `none`, `agent` (Claude Code sandbox and deny rules in `.claude/settings.json`), or `container` (Dev Container in `.devcontainer/` plus the agent sandbox). Record the level, the reason, the date, which runtimes it covers, and any private directories added to the deny lists. Weakening it needs explicit approval. -->

{{AGENT_ISOLATION}}

## Operating mode

<!-- Who resolves the human gates in day-to-day work. `human-led`: a person decides at every gate (default). `factory`: issues labelled `factory:ready` are specified, built, verified, reviewed, and merged by `.github/workflows/factory.yml` without a human, up to `autonomy_ceiling` (`nano`, `micro`, or `standard`); `merge` is `auto` or `pr-only`; `deploy` is `staging-auto` or `human`. Production deployment always stays human. Keep the four keys on their own lines; the factory workflow reads them. Record the reason and date. Changing the mode or raising the ceiling needs explicit approval. -->

{{OPERATING_MODE}}

## Decision rights

<!-- What agents decide on their own and what always waits for a person, in interactive sessions and in the factory alike. Agents act within the first list without asking and report what they decided; everything in the second list waits for a person. Keep the defaults, add product-specific items to the second list (for example legal texts or pricing data), and record who decided and when. Widening the first list needs explicit approval. -->

**Agents decide and report:**

- How to build and test an agreed work item: approach, structure, test technique, refactoring inside its scope, tools within existing dependencies.
- Facts they can find in the code, the documentation, the data, or the issue history.
- Routine work in this repository: branches, commits, pull requests, issue comments and labels, closing an issue that a merged pull request completed.
- Fixing their own failed checks, and broken automation outside protected paths.
- Merging a pull request whose required checks pass when "Operating mode" sets `merge: auto`, and deploying to staging when it sets `deploy: staging-auto`.
- Applying an approved template or rule to further instances, such as an approved page template to more pages.

**Always a person:**

- Product direction, material scope changes, a consequential visual direction, irreversible technical choices.
- Production releases and production data.
- Secrets, new dependencies, paid services, external accounts.
- Personal data, authentication, authorization, payments.
- Protected paths, agent isolation, the operating mode, and these decision rights.

## Optional tools

<!-- Record only deliberately enabled optional tools. For each: name, source and version or commit, runtime path (or service access point), and approval. For an unversioned service, record the documentation checked and date instead of inventing a version. Write `None enabled.` if there are none. -->

## Success signal

<!-- Observable behavior or metric, baseline if known, measurement window, and owner. -->

## Open questions

<!-- Questions that could change direction or scope. -->
