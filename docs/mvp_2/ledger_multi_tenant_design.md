# MVP 2 Ledger and Sharing Design

## Goal

Upgrade the current single-user expense tracker into a ledger-based system where:

1. A user can access multiple ledgers.
2. Every ledger has isolated business data.
3. A ledger can be shared with multiple users through memberships.
4. All deletes are soft deletes via `status = deleted`.

The key ownership rule becomes:

- Business data belongs to a `ledger`.
- Access belongs to a `user` through `ledger_memberships`.

## Data Model

## Users

The existing `users` table should evolve into an authentication identity table.

- `id`
- `login_type` default `google`
- `identifier` unique within `login_type`
- `email`
- `name`
- `avatar_url`
- `status` default `active`
- timestamps

Notes:

- `google_sub` should be replaced by `identifier`.
- Existing demo and Google auth flows should map Google `sub` to `identifier`.
- The email whitelist can remain in place for now.

## Ledgers

- `id`
- `name`
- `owner_user_id`
- `status` default `active`
- timestamps

Notes:

- `owner_user_id` captures the canonical owner.
- Ledgers are never hard deleted. A deleted ledger becomes `status = deleted`.

## LedgerMemberships

- `id`
- `ledger_id`
- `user_id`
- `role` default `member`
- `status` default `active`
- `is_default` default `false`
- timestamps

Constraints:

- Unique index on `[:ledger_id, :user_id]`
- At most one active default ledger per user

Notes:

- `is_default` lives here because default ledger is a per-user preference, not a property of the ledger itself.
- The ledger owner should also have a membership row with `role = owner`.

## ExpenseCategories

Add:

- `ledger_id`
- `status` default `active`

Change ownership:

- Categories are ledger-scoped, not user-scoped.

Constraints:

- Unique index on `[:ledger_id, :name]` for active records

## ExpenseCollections

Add:

- `ledger_id`
- `status` default `active`

Change ownership:

- Collections are ledger-scoped.

## ExpenseItems

Add:

- `ledger_id`
- `status` default `active`

Change ownership:

- Items are ledger-scoped.

## Core Domain Rules

1. A user can access a ledger only through an active `ledger_membership`.
2. A ledger owner must always also have an active owner membership.
3. Soft-deleted records must not appear in normal API responses.
4. An item, its category, and its collection must all belong to the same active ledger.
5. When a ledger is soft deleted:
   - Its categories, collections, and items should no longer be returned by default queries.
   - Memberships should become inactive or deleted through a dedicated lifecycle operation.
6. If the default ledger membership is deleted or becomes inactive:
   - Pick the earliest-created remaining active membership for that user and mark it as default.

## Default Ledger Behavior

The default ledger should be modeled on `ledger_memberships.is_default`.

Rules:

1. Creating a user's first ledger automatically creates an owner membership with `is_default = true`.
2. Setting a default ledger should clear `is_default` on the user's other active memberships.
3. A user can only set a default on a ledger they actively belong to.
4. If the active default ledger becomes unavailable, the system should promote the earliest remaining active membership.

## Soft Delete Strategy

Soft delete applies to:

- `users`
- `ledgers`
- `ledger_memberships`
- `expense_categories`
- `expense_collections`
- `expense_items`

Implementation pattern:

- Add `status` column with enum-like string values.
- Default application scopes should use explicit `active` scopes rather than Rails `default_scope`.
- Destroy endpoints should mutate `status` instead of deleting rows.

Suggested statuses:

- `active`
- `deleted`

Membership and user models can later add statuses like `inactive`, but MVP 2 only needs `active` and `deleted`.

## API Design

## Authentication

Existing auth remains:

- `POST /auth/google`
- `GET /auth/me`
- `DELETE /auth/logout`

`GET /auth/me` should now return:

- current user
- accessible ledgers
- active default ledger id

## Ledger APIs

- `GET /ledgers`
- `POST /ledgers`
- `GET /ledgers/:id`
- `PATCH /ledgers/:id`
- `DELETE /ledgers/:id` soft delete
- `PATCH /ledgers/:id/set_default`

## Ledger Membership APIs

- `GET /ledgers/:ledger_id/members`
- `POST /ledgers/:ledger_id/members`
- `DELETE /ledgers/:ledger_id/members/:user_id` soft delete membership

`POST /ledgers/:ledger_id/members` should accept an existing user identifier, preferably email.

MVP 2 rule:

- Only existing users can be added.
- No invitation table or pending invite flow yet.

## Ledger-Scoped Business APIs

Replace the current user-scoped APIs with ledger-scoped routes:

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

## Backend Implementation Notes

## Current User and Ledger Resolution

`Api::BaseController` should expose:

- `current_user`
- `current_ledger`
- `current_membership`

`current_ledger` should:

1. Read `ledger_id` from the route.
2. Confirm the ledger is active.
3. Confirm the current user has an active membership in that ledger.

## Query Scoping

All controllers should scope through `current_ledger`, not `current_user`.

Examples:

- `current_ledger.expense_items.active`
- `current_ledger.expense_collections.active`
- `current_ledger.expense_categories.active`

## Aggregation

`Collections::RecalculateTotals` should:

- Ignore deleted items
- Refuse to aggregate deleted collections

## Frontend Design Impact

## Auth Store

The auth store should track:

- `user`
- `ledgers`
- `activeLedgerId`

## Navigation

After login:

1. Load the user and ledger list.
2. Route to the default ledger if one exists.
3. If only one ledger exists, select it automatically.
4. If multiple ledgers exist and none is marked default, choose the earliest active membership and persist it as default.

## UI Changes

1. Add a ledger switcher on the main authenticated screens.
2. Add ledger management surface:
   - create ledger
   - rename ledger
   - set default
   - list members
   - add member by existing user email
   - remove member
3. All summary, editor, category, collection, and combined list requests should use the selected ledger id.

## Migration Plan

1. Add new tables and status columns.
2. Backfill each existing user with a personal default ledger.
3. Backfill each existing category, collection, and item into that ledger.
4. Create owner memberships and mark them default where appropriate.
5. Switch application code from user-scoped to ledger-scoped queries.

## Key Risks

1. Missing soft-delete filters would leak deleted records into APIs.
2. Mixed user-scoped and ledger-scoped validations would create invalid cross-ledger associations.
3. Default ledger fallback must be deterministic when ledgers or memberships are deleted.
4. Frontend caches need ledger-aware keys or cached data will bleed across ledgers.
