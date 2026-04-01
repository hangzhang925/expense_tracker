# MVP 2 Ledger and Sharing Design

## Goal

Upgrade the application from a single-user data model to a ledger-based multi-user model.

The new system must support:

- One user owning multiple ledgers
- Each ledger having fully isolated expense data
- Sharing a ledger with other existing users
- A per-user default ledger preference
- Soft delete across application data

## Core Rule

All business data belongs to a ledger.

Users access ledgers through memberships. Authorization is no longer based on direct record ownership through `user_id`.

## Data Model

## Users

Fields:

- `id`
- `login_type`
- `identifier`
- `email`
- `name`
- `avatar_url`
- `status`
- timestamps

Notes:

- `login_type` is `google` for now
- `identifier` stores the stable Google subject
- `status` defaults to `active`

## Ledgers

Fields:

- `id`
- `name`
- `owner_user_id`
- `status`
- timestamps

Notes:

- `owner_user_id` marks the primary owner
- `status` supports soft delete

## LedgerMemberships

Fields:

- `id`
- `ledger_id`
- `user_id`
- `role`
- `status`
- `is_default`
- timestamps

Notes:

- `role` is `owner` or `member`
- `status` defaults to `active`
- `is_default` is per-user, so the default ledger lives on the membership rather than on the ledger
- Unique index on `ledger_id + user_id`

## ExpenseCategories

Changes:

- add `ledger_id`
- add `status`

Notes:

- Categories are ledger-scoped
- Category name uniqueness is enforced per ledger for active rows

## ExpenseCollections

Changes:

- add `ledger_id`
- add `status`

Notes:

- Collections are ledger-scoped
- Existing `user_id` is retained for now as creator provenance during the transition

## ExpenseItems

Changes:

- add `ledger_id`
- add `status`

Notes:

- Items are ledger-scoped
- Existing `user_id` is retained for now as creator provenance during the transition

## Soft Delete Rule

The app never hard-deletes application data.

Soft-delete behavior:

- `status = active` means visible and queryable
- `status = deleted` means hidden from normal API results

Applies to:

- users where appropriate
- ledgers
- ledger memberships
- expense categories
- expense collections
- expense items

Default model scopes should expose active data through explicit scopes such as `active`.

## Default Ledger Behavior

The default ledger is stored on `ledger_memberships.is_default`.

Rules:

1. When a user creates their first ledger, the owner membership becomes default automatically.
2. When a user explicitly sets a default ledger, all of their other active memberships are set to `is_default = false`.
3. If a default ledger becomes deleted or the membership becomes deleted, the app picks the earliest remaining active membership for that user and marks it as default.
4. A user can only set a ledger as default if they have an active membership in that ledger.

## Sharing Behavior

MVP 2 sharing does not use invitations.

Instead:

- The owner adds an existing user directly to `ledger_memberships`
- Removing access soft-deletes the membership

Constraints:

- The owner must always remain a member
- The owner membership cannot be removed unless ownership is transferred first

## Authorization Rules

Access is granted if:

- the user is authenticated
- the selected ledger exists
- the selected ledger is active
- the user has an active membership in the ledger

Business integrity rules:

- category, collection, and item must all belong to the same ledger
- item collection and item category must belong to the same ledger as the item
- collection category must belong to the same ledger as the collection

## API Design

## Auth

### `POST /auth/google`

Returns:

- user profile
- accessible ledgers
- default ledger id if present

### `GET /auth/me`

Returns the same session bootstrap payload.

## Ledgers

### `GET /ledgers`

List the current user's active ledgers.

### `POST /ledgers`

Create a ledger and owner membership.

### `PATCH /ledgers/:id`

Rename ledger or update supported ledger settings.

### `DELETE /ledgers/:id`

Soft-delete the ledger.

### `GET /ledgers/:id/members`

List active members for a ledger.

### `POST /ledgers/:id/members`

Add an existing user by email or user id.

### `DELETE /ledgers/:id/members/:user_id`

Soft-delete the membership.

### `POST /ledgers/:id/default`

Set the current user's membership in that ledger as default.

## Ledger-Scoped Resources

All existing resource APIs move under ledgers:

- `GET /ledgers/:ledger_id/expense_categories`
- `POST /ledgers/:ledger_id/expense_categories`
- `PATCH /ledgers/:ledger_id/expense_categories/:id`
- `DELETE /ledgers/:ledger_id/expense_categories/:id`

- `GET /ledgers/:ledger_id/expense_collections`
- `POST /ledgers/:ledger_id/expense_collections`
- `PATCH /ledgers/:ledger_id/expense_collections/:id`
- `DELETE /ledgers/:ledger_id/expense_collections/:id`

- `GET /ledgers/:ledger_id/expense_items`
- `POST /ledgers/:ledger_id/expense_items`
- `PATCH /ledgers/:ledger_id/expense_items/:id`
- `DELETE /ledgers/:ledger_id/expense_items/:id`

- `GET /ledgers/:ledger_id/summary/monthly`
- `GET /ledgers/:ledger_id/expenses/combined_list`

## Migration Strategy

1. Add status and ledger tables
2. Backfill user auth fields to `login_type` and `identifier`
3. Create one default ledger per existing user
4. Create owner membership for each existing user-ledger pair
5. Mark that membership as default
6. Backfill all existing categories, collections, and items to that ledger
7. Switch controllers and services to ledger scoping

## Frontend Changes

1. Auth bootstrap must load ledgers and default ledger
2. Add an active ledger store
3. All expense/category/collection/summary requests must include the selected ledger in the path
4. Add a ledger picker on the authenticated dashboard flow
5. Add a basic ledger management view for rename, member add, member remove, and set default

## Non-Goals for This Pass

- Invitation acceptance flow
- Partial read/write roles
- Ownership transfer UI
- Recover deleted records UI
