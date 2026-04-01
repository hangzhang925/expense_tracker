# Project Instructions

## Default Skills

When working in this repository, automatically use the skill at `C:\Users\Hang\.codex\skills\ui-ux-pro-max\SKILL.md` for requests related to UI/UX, frontend design, layout, styling, landing pages, dashboards, and design reviews.

Use that skill before implementing or reviewing design-oriented changes. Do not apply it to unrelated backend, infrastructure, or data tasks unless the request also includes a meaningful UI/UX component.

## Development Rule

After any change that affects the UI, frontend behavior, layout, styling, or user-facing flows, verify the result with the Chrome DevTools MCP before finishing the task.

Use the verification pass to confirm:
- The feature works as expected in the browser.
- The UI looks correct and visually normal for the changed flow.
- There is no obvious regression in the touched area.
- Text, buttons, inputs, cards, and dialogs do not overlap or clip.
- There is no broken layout, unexpected overflow, or horizontal scrolling in the tested views.

At minimum, inspect the changed screen in a realistic browser session and check responsive behavior when the change could affect layout.

## Data Lifecycle Rule

Never do hard-delete for application data. Always use soft delete.

When a record needs to be deleted:
- Add or use a `status` column on the model.
- Mark the record as `status = deleted` instead of removing the row.
- Ensure normal API queries and application scopes do not return records with `status = deleted`.
- Prefer explicit active/default scopes so soft-deleted data is excluded consistently.
