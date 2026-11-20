# Codex instructions

- Read this file first, then consult only the relevant page in `docs/` and source files needed for the task.
- **Token/time efficiency is mandatory:** avoid repeated full-project audits; inspect only relevant paths, symbols, and source excerpts; prefer existing docs over re-analysis; keep terminal output and explanations short; do not duplicate content across docs; use `NEEDS CONFIRMATION` for unknowns rather than guessing; avoid extra tools/processes without clear value.
- Make changes only within the user's requested scope. Do not refactor or change app code unless explicitly requested.
- Describe actual behavior from source. Classify work as functional, partial, placeholder, or not implemented; a screen file alone does not prove completion.
- After each implementation, update `docs/development/IMPLEMENTATION_STATUS.md` and `CHANGELOG.md` when relevant.
- Route doc updates to the relevant page: architecture/routing → `ARCHITECTURE.md`; design → `design/`; feature behavior → `features/`; product policy/flows → `product/`; issues/tests/progress → `development/`.
- Start with `docs/PROJECT_OVERVIEW.md`; it links to the detailed references. Unknown product/design decisions must remain `NEEDS CONFIRMATION`.
