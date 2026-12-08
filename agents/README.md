# Specialist agents

These are optional role briefs, not an obligatory relay race. The main conversation owns scope and cross-cutting decisions; delegate a specialist only when a bounded, independent question benefits from focused expertise, then bring the answer back into the main conversation for the decision.

Not installed by default. Add one with `scripts/install.sh --agent <name>` (Claude Code and OpenCode only — Codex has no native subagent directory, see [runtime adapters](../docs/runtime-adapters.md)), or copy the file manually per the [README](../README.md#manual-installation). For repositories that must not receive kit files, `scripts/install-user.sh` installs them at user level instead, see [guest mode](../README.md#work-in-repositories-that-do-not-use-the-kit).

| Bounded question | Agent |
| --- | --- |
| Is this outcome, market, or pricing bet viable? | `business-strategist` |
| What should we build next, and why? | `product-manager` |
| Does the data support this direction? | `product-analyst` |
| What do users actually need here? | `ux-researcher` |
| Will this flow, UI, or accessibility decision hold up? | `product-designer` |
| Is this architecture, security, or data choice sound? | `tech-lead` |
| Implement this scoped, already-understood change | `developer` |
| Is this ready to release? | `qa-lead` |
| How do we message or launch this? | `product-marketing` |
| Will this affect onboarding or retention? | `customer-success` |

## Model routing

Each brief sets a default model in its frontmatter so a delegation does not silently inherit the main conversation's model, which is often the most expensive one. The rule: pay for judgment, not for reading.

| Model | Default for | Why |
| --- | --- | --- |
| `opus` | `product-manager`, `business-strategist`, `tech-lead` | Their answers set direction or are hard to reverse: scope and priorities, commercial bets, architecture, security, and data boundaries. A wrong answer costs more than the tokens. |
| `sonnet` | `developer`, `qa-lead`, `product-designer`, `ux-researcher`, `product-analyst`, `product-marketing`, `customer-success` | Bounded work against stated criteria, or options a person decides on. Sonnet handles implementation, test plans, synthesis, and copy well at about half the cost of Opus. |
| `haiku` | No brief by default | Use it per delegation for pure reading work: finding files, scanning logs, tagging or counting support tickets and feedback, summarizing a long source before a specialist judges it. It is far cheaper, but it should not make the product decision. |
| `fable` | One case only | The separate verification pass for a high-risk change (authentication, payments, personal data, a migration, or a first public launch), delegated to `qa-lead` as `quality-release` describes. That pass is the last brake before something irreversible ships, and it is bounded, so the premium is paid once. |

Override the default per delegation, not by editing the brief: in Claude Code, pass the `model` parameter when delegating. Step down to `haiku` when the question turns out to be mechanical; step up one level only when the cheaper model's answer was demonstrably insufficient, not preemptively. Never use `fable` for routine implementation, review, or exploration.

The `model:` line is a Claude Code alias. The installer leaves it out of OpenCode agents, which inherit the model configured in OpenCode; set a per-agent model there in `provider/model` form if you want the same routing.
