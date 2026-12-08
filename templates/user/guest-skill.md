## Guest mode

This is the user-level copy of the kit's `{{SKILL}}` skill. If the repository uses the kit (it has the kit's `PRODUCT.md` and `AGENTS.md`), stop and use the project's own `{{SKILL}}` skill instead, which is pinned to the product's kit version.

Otherwise you are a guest in someone else's project:

- The project's own README, contribution guide, agent instructions (`CLAUDE.md`, `AGENTS.md`), tracker, checks, and conventions take the place of the kit files named below and win where they differ. Read the private context in `{{CONTEXT_DIR}}/<project>/` when it exists.
- Do not create kit files in the repository. Put results in the issue, the pull request, or the conversation, and ask before saving durable context to the private folder.
- Skip steps that record kit settings, such as agent isolation, operating mode, or decision rights; act within the project's own rules and ask before external side effects.
- Changes to the project's instructions, checks, or standards are proposals for its maintainers, not edits you make on your own.
- Other kit skills named below are installed with the `kit-` prefix, for example `kit-quality-release`.

