# Project Instructions

## Default Skills

When working in this repository, automatically use the skill at `C:\Users\Hang\.codex\skills\ui-ux-pro-max\SKILL.md` for requests related to UI/UX, frontend design, layout, styling, landing pages, dashboards, and design reviews.

Use that skill before implementing or reviewing design-oriented changes. Do not apply it to unrelated backend, infrastructure, or data tasks unless the request also includes a meaningful UI/UX component.

## Architecture Index

Before scanning large parts of the repository, read `docs/architecture_index.md` first.

Use it as the default high-level map for:
- backend/frontend entry points
- major modules
- routes, stores, services, and core models
- deciding which files need deeper inspection

If the task changes repository structure, module boundaries, routes, stores, services, models, or other architectural surfaces, regenerate the index with `bundle exec rake architecture:generate`.

## Development Rule

After any change that affects the UI, frontend behavior, layout, styling, or user-facing flows, verify the result with the Chrome DevTools MCP before finishing the task.

Use the verification pass to confirm:
- The feature works as expected in the browser.
- The UI looks correct and visually normal for the changed flow.
- There is no obvious regression in the touched area.
- Text, buttons, inputs, cards, and dialogs do not overlap or clip.
- There is no broken layout, unexpected overflow, or horizontal scrolling in the tested views.

At minimum, inspect the changed screen in a realistic browser session and check responsive behavior when the change could affect layout.

## Testing Rule

Treat automated tests as part of the definition of done.

When making a change:
- Run the relevant existing automated tests before finishing.
- Add or update automated tests for the changed behavior whenever the change is expected to persist.
- If fixing a regression, add a focused regression test that would fail without the fix.
- When local testing requires starting processes such as `vite`, `rails server`, watch tasks, or temporary scripts, stop the processes you started after testing is complete.
- In the final update, clearly state whether the processes you started were cleaned up or explain why any process was intentionally left running.

When working in `frontend/`, default to running:
- `npm run test:unit`

For frontend behavior changes:
- Prefer lightweight component or unit coverage first.
- Still use Chrome DevTools MCP as the final UI verification step for visible changes.

## Frontend Best Practice

- On the login page, only show the logo and the login button.
- Do not add supporting text, subtitles, descriptions, helper copy, or other extra content to the login page.

## Data Lifecycle Rule

Never do hard-delete for application data. Always use soft delete.

When a record needs to be deleted:
- Add or use a `status` column on the model.
- Mark the record as `status = deleted` instead of removing the row.
- Ensure normal API queries and application scopes do not return records with `status = deleted`.
- Prefer explicit active/default scopes so soft-deleted data is excluded consistently.
