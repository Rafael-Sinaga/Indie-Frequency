# Codex instructions

## Project identity and scope

Indie Frequency is a Flutter/Dart mobile app for Android and iOS focused on independent music discovery, community, concerts, and personal music journaling. The app uses GoRouter and is organized under `lib/app/`, `lib/features/`, and `lib/shared/`.

Current behavior is primarily a local prototype: catalog content is local; profile, journal, collections, and booking data use device-local storage; community interactions are partly in-memory. Booking is unverified and does not process payment or issue valid tickets. Supabase SDK/configuration support exists, but production-backed authentication, social, catalog, payment, and ticketing flows are not implemented.

Flutter state management is not finalized. Do not select or introduce Provider, Riverpod, Bloc, ChangeNotifier, or another framework without explicit approval.

## Design authority and Figma approval gate

The approved REDLINE ZINE Design System foundation is the current design authority. It establishes the REDLINE ZINE / Underground Zine direction, Light Warm Editorial and Dark Nocturnal Industrial Red modes, and Oswald and Space Grotesk typography. Preserve the approved foundation and original Figma references.

The five core application screens are a separate approval milestone. Each must be designed in Light and Dark modes, reviewed, and explicitly approved before new Flutter UI implementation follows those screen designs.

- Do not begin new Flutter UI implementation based on unapproved, missing, or unfinished screen designs.
- Do not invent missing layouts, interactions, states, copy, or responsive behavior.
- If a relevant Figma screen is missing, unfinished, or not explicitly approved, mark it `NEEDS CONFIRMATION` and ask the user before beginning dependent UI implementation.
- Existing Flutter screens do not prove that their corresponding Figma designs have been approved.
- Preserve original Figma references and approved design foundations. Do not rewrite or replace them to resolve inconsistencies.

This approval gate does not block unrelated non-UI work or work the user has already explicitly authorized. Continue previously authorized work only within its approved scope; do not infer approval for additional screen decisions.

## Working rules

- Read this file first, then `docs/PROJECT_OVERVIEW.md`; consult only the relevant documentation and source paths for the task.
- Keep work within the user's requested scope. Do not refactor or alter unrelated code, docs, assets, or configuration.
- Before editing, inspect Git status and relevant diffs. Preserve all existing tracked and untracked work; do not overwrite or revert it.
- Do not stage, commit, push, stash, reset, clean, or checkout unless explicitly authorized.
- Do not add dependencies, change dependency versions, or run source-modifying tools without explicit authorization.
- Do not invent product, visual, or architecture decisions. Use `NEEDS CONFIRMATION` for unknowns.
- Skill instructions are conditional workflow guidance. They do not override user instructions, project scope, or this file, and do not authorize file, dependency, database, or Git changes by themselves.
- Describe actual behavior from source. Classify features as functional, partial, placeholder, or not implemented; a screen file alone does not prove completion.
- Keep app features, local/demo behavior, and production-backed behavior clearly distinguished.

## Efficiency and Tool Usage

- Token and time efficiency are mandatory.
- Avoid repeating audits, inspections, or research that have already been completed and remain valid.
- Keep terminal output, tool responses, and explanations concise.
- Avoid unnecessary tool calls, subprocesses, background processes, and repeated operations unless they provide clear value.
- Prefer the shortest reliable workflow that satisfies the task.
- Do not sacrifice correctness, verification, or required safety checks for the sake of speed.

## Documentation

- Start from `docs/PROJECT_OVERVIEW.md` and follow its links to the relevant detailed page.
- Route updates by subject: architecture/routing → `docs/ARCHITECTURE.md`; design → `docs/design/`; feature behavior → `docs/features/`; product decisions → `docs/product/`; issues/tests/progress → `docs/development/`.
- After implementation, update `docs/development/IMPLEMENTATION_STATUS.md` and `docs/development/CHANGELOG.md` when relevant. Do not duplicate detailed content across documents.
- Do not rewrite historical or approved reference material to hide conflicts. Record unresolved contradictions and request confirmation.

## UI/UX and design

- Use `impeccable` for explicitly requested UI critique, polish, or redesign. Use `ui-ux-pro-max` for focused UX/accessibility research or a specific design question. Do not run both broadly by default.
- Use `design-system` for an explicitly requested token/component-system specification or change. Do not apply its CSS/Tailwind scripts to Flutter.
- `ui-styling` targets shadcn/ui, Radix, Tailwind, and canvas workflows; do not use it for Flutter app implementation.
- Follow the approved REDLINE ZINE foundation and the Figma screen approval gate above. Do not invent layouts, interactions, copy, or theme details for screens that are not approved.
- Reuse existing Flutter theme tokens and shared components where appropriate. Do not add hardcoded visual systems or alter approved tokens unless requested.
- Treat skill-generated recommendations as candidates to compare against approved project references, not as authority to redesign the app.

## Flutter and Dart

- Follow the existing `lib/app/`, `lib/features/`, `lib/shared/` organization and local conventions; reuse established components and routing patterns where practical.
- GoRouter is already in use. Do not replace or reconfigure routing outside the task scope.
- Do not introduce a state-management framework or architecture pattern until the user approves a separate architecture decision.
- Avoid new dependencies unless the user requests or approves them.
- Keep Supabase/demo boundaries explicit; do not turn local placeholder behavior into claims of live backend behavior.

## Testing and verification

- Run relevant non-mutating tests and static analysis when required by task acceptance criteria or when necessary to verify an implementation.
- Choose the appropriate level: unit tests for isolated logic, widget tests for Flutter rendering and interaction, and existing integration tests for end-to-end behavior. Do not run every suite for unrelated changes.
- Use `dart-add-unit-test` for isolated Dart logic and `flutter-add-widget-test` for Flutter widget rendering and interaction. Use `dart-run-static-analysis` for relevant analysis tasks.
- Never run `dart fix`, formatters, generated-code commands, or other source-modifying tools without explicit authorization.
- Do not modify dependencies or test infrastructure without approval.
- Report the commands actually executed, their results, and any checks skipped or blocked. Do not claim tests or analysis passed unless they were run.

## Supabase and PostgreSQL

- Use `supabase` for Supabase client, Auth, Storage, CLI/MCP, platform, or Supabase debugging work.
- Use `supabase-postgres-best-practices` before PostgreSQL schema, SQL, RLS, index, query-performance, or migration work. Use both skills when database work also involves Supabase services.
- Verify changing Supabase behavior against current official documentation as the skill directs.
- Never expose service-role keys, secret keys, access tokens, passwords, or private credentials in client code, output, logs, or reports.
- Enable and test RLS for exposed application tables. Policies must enforce the approved access model and ownership; client-side filters are not security controls.
- Treat schema and migration proposals as unapproved until reviewed. Do not execute remote database writes or migrations without explicit authorization. Never execute production database changes without explicit approval.
- Keep local demo data and behavior distinct from remote data and production transactions. Never represent a local booking as a paid order or valid ticket.

## Reporting

For implementation tasks, report:
- Files changed and what changed.
- Why the change was needed and its user-visible/functional effect.
- Tests and analysis actually performed and their results.
- Remaining issues or limitations.
- Decisions requiring user approval.
