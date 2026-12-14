# Project workflow
- For structural codebase exploration use the installed codebase-memory skill.
- Use voice-slice for dictated feature requests. Keep replies short and easy to hear.
- For every task delegate one bounded part to a sub-agent. Prefer fresh context, the cheapest suitable available model and low effort for simple checks. Increase effort for complex design or hard bugs. Ask for under 100 words plus evidence. Avoid repeating its work.
- Read only the current decision and relevant files. Keep the current decision in README.md up to date when scope changes. Load skills on demand. Use Playwright for browser behavior when applicable.
- Prefer small, testable web changes. Keep secrets out of Git.

## Engineering agreement
- Start with a modular monolith. Keep game rules independent of UI, storage and networking. Pass time and randomness in explicitly. For multiplayer, let one host validate commands and own shared state. Expose only each player's permitted view.
- Organize by feature. Use descriptive names, small cohesive functions and explicit interfaces at external boundaries. Validate external input. Explain unusual decisions. Avoid speculative abstractions and unnecessary dependencies.
- Every behavior change needs automated tests for normal and edge cases. Reproduce bugs with a failing regression test before fixing them. Test integration boundaries and smoke-test changed user journeys. Cover disconnects, duplicate commands and hidden information when relevant.
- With the first executable code, provide a single documented check command and run it in CI on pushes and pull requests. Include formatting, lint, applicable type checks, tests and build.
- Run checks after changes. Report commands, outcomes and gaps. Never mark untested code complete. For documentation-only edits run git diff --check and verify changed references.

- After each completed change, verify it, commit the intended files and push to the tracked GitHub branch. Check the remote result. Keep unrelated work out of commits.
Use an explicit model and effort per delegated task where available. Default to low-cost agents for narrow checks. Give a soft token budget and short report limit. Preserve quality for visual work and cross-system decisions.
