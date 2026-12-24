# AGENTS Instructions

- Use `rg` for searching; avoid `grep -R`.
- Two-space indentation, never tabs.
- Static site: vanilla HTML, CSS and JS in `index.html` and `translations.js`, no build step. Do not add a bundler or framework unless asked.
- After any change run `npm test` (Playwright plus axe accessibility checks) and paste its output in the PR description.
- Work on `main` only. No branches, git worktrees or extra simulators for agents or tickets. Commit small and often to `main` in the one checkout, one build at a time. Build output goes in `build/` and is deleted when the run is done.
