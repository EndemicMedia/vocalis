# AGENTS Instructions

- Use `rg` for searching; avoid `grep -R`.
- Two-space indentation, never tabs.
- Static site: vanilla HTML, CSS and JS in `index.html` and `translations.js`, no build step. Do not add a bundler or framework unless asked.
- After a web change run `npm test` (Playwright plus axe accessibility checks) and paste its output in the PR description.
- iPad app: `ios/` (XcodeGen `project.yml` plus the `VocalisKit` package). Plan of record: `docs/vocalis-ipad/16-production-plan.md`.
- The gate of record is `scripts/ci/verify.sh` on the Mac: package changes need L0 and L1; app, UI or project changes need L0, L1, L3, L4 and L5 on one commit.
- Never widen audit exclusions or weaken a test. Speak stays visible without scrolling in every Talk view.
- Work on `main` only. No branches, git worktrees or extra simulators for agents or tickets. Commit small and often to `main` in the one checkout, one build at a time. Build output goes in `build/` and is deleted when the run is done.
