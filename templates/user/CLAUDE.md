@{{AGENTS_FILE}}

Claude Code specifics for the Product Workflow Kit guest mode above:

- The kit's skills are installed at user level with a `kit-` prefix ({{SKILLS}}). A personal skill would take precedence over a project skill of the same name, so the prefix keeps a kit product's pinned skills in charge. `kickoff` and the factory belong to kit products only.
- The role agents ({{AGENTS}}) answer bounded questions with their own default model; the main conversation keeps scope and decisions. A project agent with the same name takes precedence over these.
