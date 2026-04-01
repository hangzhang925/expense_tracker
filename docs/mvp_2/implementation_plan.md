# MVP 2 Implementation Plan

## Milestones

### M1: Schema Foundation

- add `ledgers`
- add `ledger_memberships`
- add `status` columns for soft delete
- add `ledger_id` to categories, collections, and items
- backfill one ledger and one owner membership per existing user

### M2: Model and Service Refactor

- add active/default scopes
- add soft delete helpers
- enforce ledger consistency validations
- update collection recalculation to ignore deleted items
- add default-ledger reassignment behavior

### M3: Ledger-Scoped API

- return ledgers from auth payload
- add ledger CRUD and membership endpoints
- convert summary, combined list, category, collection, and item endpoints to ledger scope
- ensure deleted records are excluded from normal queries

### M4: Frontend State Refactor

- add active-ledger state to auth or a dedicated store
- include ledger id in API requests and cache keys
- add ledger selector in authenticated views
- refresh data automatically when ledger changes

### M5: Share and Default Ledger UX

- add member list and add/remove member actions
- allow setting a default ledger
- handle deleted/default ledger fallback cleanly

### M6: Verification

- update backend tests and fixtures
- run Rails tests
- run frontend build
- verify login, ledger switching, summary, combined list, editor, and member management in Chrome DevTools MCP
