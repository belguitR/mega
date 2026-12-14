# Project workflow
- For structural codebase exploration use the installed codebase-memory skill.
- Use voice-slice for dictated feature requests. Keep replies short and easy to hear.
- For every task delegate one bounded part to a sub-agent. Prefer fresh context, the cheapest suitable available model and low effort for simple checks. Increase effort for complex design or hard bugs. Ask for under 100 words plus evidence. Avoid repeating its work.
- Read only the current decision and relevant files. Keep the current decision in README.md up to date when scope changes. Load skills on demand. Use Playwright for browser behavior when applicable.
- Prefer small, testable web changes. Keep secrets out of Git.
