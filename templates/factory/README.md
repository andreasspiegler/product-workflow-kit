# Factory mode

This product runs in factory mode: issues labelled `factory:ready` are specified, built, verified, reviewed, merged, and optionally deployed to staging without a human in the loop, up to the autonomy ceiling recorded under "Operating mode" in `PRODUCT.md`. Everything above the ceiling, and every gate listed in the `factory-run` skill, comes back labelled `factory:needs-human`.

Installed by `scripts/add-factory.sh` from the Product Workflow Kit. Everything in `.factory/` and `.github/` is a protected path: the factory's verify stage rejects any pull request that changes it. Change these files only by hand.

## How a run works

| Stage | Who | What | Protection |
| --- | --- | --- | --- |
| route | Workflow | Starts on `factory:ready`, on an answer to a factory question or decomposition, or on the next part of a decomposed issue. | Answers count only from people with write access; the factory starts only untouched open issues. |
| spec | Claude | Triage against the ceiling; write visible acceptance tests under `tests/acceptance/` and hidden tests under `tests/holdout/`; or stop with a question and options. | The workflow reads the ceiling before Claude runs; only new files under `tests/acceptance/` may be pushed; hidden tests leave the run only as an artifact. |
| build | Claude | Implement the smallest correct change; open or, in a rework round, update the pull request with a verification record, assumptions, and a confidence line. | Never sees the hidden tests; cannot edit `tests/acceptance/`, read issues or comments directly, merge, or force-push. |
| verify | Workflow | Acceptance tests unchanged since spec; no protected paths or dependency manifests changed; `.factory/setup.sh` and `.factory/check.sh` pass fresh, first without and then with the hidden tests. | Deterministic; read-only token; no secrets. |
| review | Claude, fresh context | Independent review on two axes, Spec (against the issue and both test sets) and Standards (against `CODING_STANDARDS.md` and the glossary); findings go to the pull request. | No shell, no edits, no GitHub access. |
| merge | Workflow | Waits until every check named in `FACTORY_REQUIRED_CHECKS` succeeded on the verified commit, squash-merges exactly that commit, and starts the staging deployment by policy. | Deterministic; `--match-head-commit`; a missing required check blocks the merge. |
| report | Workflow | Labels and comments the outcome. | Deterministic. |

Each agent step (spec, build, review) gets one automatic retry when it fails for a reason other than running out of turns, such as an API error or a missing structured result. Build, verify, and review run as a round in `factory-round.yml`. A failed verify or review starts the next round on the same pull request with the findings, up to `1 + FACTORY_MAX_REWORKS` rounds (default 2 reworks, at most 3 rounds), all in one workflow run. That keeps the person who started the run as its actor, so the Claude GitHub App pushes every commit and your CI runs on each of them.

Each Claude stage runs on its own model. Spec and review use `opus`: the spec stage triages against the ceiling and writes the tests every later stage is judged by, and the review stage is the last judgment before a merge. Build and retro use `sonnet`: the build implements a slice that the tests already pin down and uses most of the turns, and every retro proposal goes through human review. Haiku has no stage, since the cheap work (guards, checks, merge) is already deterministic, and Fable has none either: the factory escalates high-risk changes to a person instead of verifying them itself.

Every agent reads the issue through `.factory/context.sh`: the issue, comments from people with write access, and the factory's own comments. Other comments are left out.

## Start slow

Every automatic trigger is an accelerator; the brakes are the automated checks, the automated review, and human review. Start with `merge: pr-only`, so a person reviews every factory pull request. Turn each problem that review catches into a new automated check or a rule in `CODING_STANDARDS.md`. Switch to `merge: auto` after several consecutive factory pull requests (for example five) passed human review without material findings, and raise `autonomy_ceiling` the same way, one step at a time. When a merge reaches only a staging environment that is not public and production stays behind a separate manual release, `merge: auto` risks little and can come sooner. Keep `FACTORY_MAX_REWORKS` low so no loop runs long before a person sees it.

## One-time setup

Do these by hand; the kit never changes remote configuration.

1. **Claude GitHub App.** Install it on the repository (`claude` → `/install-github-app`, or https://github.com/apps/claude). Its token lets factory pull requests trigger your CI; pull requests opened with the default workflow token would not.
2. **Credentials.** Add the repository secret `ANTHROPIC_API_KEY`, or `CLAUDE_CODE_OAUTH_TOKEN` from `claude setup-token` for a subscription.
3. **Labels.**
   ```bash
   gh label create factory:ready --color 0E8A16 --description "Hand this issue to the factory"
   gh label create factory:running --color FBCA04 --description "The factory is working on it"
   gh label create factory:needs-human --color D93F0B --description "The factory stopped and needs a decision"
   gh label create factory:human-review --color 1D76DB --description "Verified and reviewed; waiting for a human merge"
   gh label create factory:merged --color 5319E7 --description "Merged by the factory"
   gh label create factory:retro --color C5DEF5 --description "Retro proposal from the factory"
   gh label create factory:decomposed --color BFD4F2 --description "Split into sub-issues the factory works through"
   ```
4. **Checks.** Make `.factory/setup.sh` install the toolchain, the dependencies, and anything else the tests need on a fresh runner, such as browsers for end-to-end tests (`add-factory.sh` adds the Playwright browser for Node products that use it), and `.factory/check.sh` run every test including `tests/acceptance/` and `tests/holdout/`, which the factory adds only during verification. Both must exit non-zero on failure.
5. **Required checks.** Set the repository variable `FACTORY_REQUIRED_CHECKS` to the names of your CI check runs, comma-separated (for example `test` or `lint,test`). The merge waits until each one succeeded on exactly the verified commit and refuses to merge if one fails or never appears. Without it, only the factory's own verify stage gates a merge, and the merge comment says so.
6. **Staging (optional).** For `deploy: staging-auto`, give your staging deployment workflow a `workflow_dispatch` trigger and set the repository variable `FACTORY_STAGING_WORKFLOW` to its file name, for example `deploy-staging.yml`. A merge made with the workflow token does not trigger `push` workflows, so the factory starts it explicitly.
7. **Production.** Keep production behind a GitHub Environment with required reviewers. The factory never deploys to production.
8. **Branch protection (recommended).** Require your CI checks on the default branch. Do not require a human approval if `merge: auto` should work; use `merge: pr-only` instead.

Optional repository variables: `FACTORY_RETRO_EVERY` (default 10; 0 turns the retro off), `FACTORY_MAX_REWORKS` (default 2), `FACTORY_RUNNER` (default `ubuntu-latest`; a self-hosted runner must be ephemeral, hold no personal data, and provide `sudo`, `bubblewrap`, and `socat`), `FACTORY_MODEL_SPEC` (default `opus`), `FACTORY_MODEL_BUILD` (`sonnet`), `FACTORY_MODEL_REVIEW` (`opus`), `FACTORY_MODEL_RETRO` (`sonnet`), `FACTORY_MODEL` (overrides every stage default when set, so leave it unset to keep the per-stage routing), `FACTORY_MAX_TURNS_SPEC` (default 40), `FACTORY_MAX_TURNS_BUILD` (80), `FACTORY_MAX_TURNS_REVIEW` (40), `FACTORY_MAX_TURNS_RETRO` (60), the job limits in minutes `FACTORY_TIMEOUT_SPEC` (60), `FACTORY_TIMEOUT_BUILD` (90), `FACTORY_TIMEOUT_VERIFY` (45), and `FACTORY_TIMEOUT_REVIEW` (45), `FACTORY_BASH_TIMEOUT_MS` (900000, how long one shell command such as `.factory/check.sh` may run before Claude Code moves it to the background), and `FACTORY_PROTECTED_REGEX` for additional protected paths as an extended regular expression.

## Using it

Write the issue with observable acceptance criteria (the `requirements-quality` skill helps), then add `factory:ready`. One run per issue at a time; label several issues only when they do not touch the same files, otherwise a later merge conflicts and comes back as `factory:needs-human`.

When the factory stops for decisions, it comments a round of numbered questions, each with options where there are real alternatives and a recommendation. Answer in a comment on the issue, for example `Q1: 2`, or `yes` to accept every recommendation; the factory closes any open factory pull request and starts again from the spec stage, with your answer as binding context. Comments from people without write access never start a run and never reach the agents. For other stops, such as a failed stage or a check that cannot run on the runner, fix the cause and reply `retry`: the factory deletes any leftover `factory/issue-<n>` branch and starts again from the spec stage.

The factory asks only for decisions a person owns. It decides how to build and test the work, looks up facts itself, and follows approved data and decisions over conflicting examples in the issue; it records these choices under **Assumptions** in the pull request. Record product-specific gates, such as legal texts or pricing data, under "Decision rights" in `PRODUCT.md`, so the factory stops for them and for nothing else.

Use the factory in private repositories, or where you trust the people who write issues: the issue body reaches the agents as input.

## Decomposition

When an issue is too big for one run but otherwise within the ceiling, the spec stage proposes two to eight vertical slices, each with its criteria and the earlier slices it depends on. Reply `yes` to accept: the factory creates them as native sub-issues with "blocked by" links, labels the original issue `factory:decomposed`, and starts the first unblocked part. Reply with changes instead, and the factory plans again.

The parts run one at a time, each through its own spec, rounds, and merge, and each reads the parent issue as context. After a part merges, whether the factory or a person merged it, `.factory/next.sh` starts the next part whose blockers are closed; when every part is closed, it closes the parent. A part that stops for a person pauses the chain until its pull request merges. To skip a part, close it; to resume a paused chain, merge the part's pull request or run the workflow by hand with the next part's number.

## Retro

After every `FACTORY_RETRO_EVERY`-th merged factory pull request, whether the factory or a person merged it, `factory-retro.yml` gathers the trusted evidence of those pull requests (descriptions, reviews and comments from people with write access, factory findings, question rounds, and open escalations) and runs the `retro` skill headless. It proposes at most three changes, each backed by evidence, as a pull request labelled `factory:retro` for you to review. It may change `CODING_STANDARDS.md`, `GLOSSARY.md`, `AGENTS.md` pointers, `docs/`, and automated checks; the workflow closes a retro pull request that touches workflows, `.factory/`, isolation settings, `PRODUCT.md`, or acceptance tests. Changes to gates, the ceiling, or kit skills appear only as proposals in its description. The factory never merges a retro pull request, and while one is open, the automatic retro waits so proposals do not pile up or repeat. Run it on demand from the Actions tab with `force`; it then sees the open retro pull requests and does not propose their changes again.

## Extending the factory

Before adding a task, such as a retro after merges or a decomposition of large issues, answer five questions: What triggers it? What does it do, and what does it read and write? What does it trigger next? Where does a person re-enter? What stops two runs from doing the same work? Add one trigger at a time, throttled at first.

## Known limits

- The hidden tests are written by the same spec stage as the visible ones and cover only what the acceptance criteria state. They make tailoring to the visible tests fail; they do not find requirements nobody wrote down.
- When the hidden tests fail, the rework comment includes the end of the test output, so a rework round learns what failed. Keep `FACTORY_MAX_REWORKS` low.
- Anyone with read access to the repository can download the hidden tests from the run's artifacts; they are hidden from the build agent, not from people.
- The Claude Code sandbox on the runner needs `bubblewrap` and `socat` and, on Ubuntu 24.04 and later, relaxed AppArmor user-namespace rules. The workflow installs and relaxes these on the disposable runner VM. If the sandbox still cannot start, Claude cannot run any command and stops; check that run's log.
- The factory decides only as well as the acceptance criteria and checks allow. Outcome learning after release stays with a person.
