# MVP 2 Design Document

## Overview

MVP 2 upgrades the application from a user-scoped expense tracker into a ledger-scoped system.

The core rule is:

- business data belongs to a `ledger`
- a `user` accesses data through `ledger_memberships`

This supports:

- one user owning multiple ledgers
- one ledger being shared with multiple users
- a per-user default ledger
- soft delete across application data

## Core Data Model

### Users

- `id`
- `login_type`
- `identifier`
- `email`
- `name`
- `avatar_url`
- `status`
- timestamps

`identifier` stores the Google identity subject used for login.

### Ledgers

- `id`
- `name`
- `owner_user_id`
- `status`
- timestamps

The owner is the canonical ledger owner. The owner must also have an active membership row with `role = owner`.

### LedgerMemberships

- `id`
- `ledger_id`
- `user_id`
- `role`
- `status`
- `is_default`
- timestamps

This table controls both access and per-user default ledger preference.

Rules:

- a user can only have one membership per ledger
- only active memberships grant access
- only one active membership per user may have `is_default = true`

### ExpenseCategories

- existing fields
- `ledger_id`
- `status`

Categories are ledger-scoped, not user-scoped.

### ExpenseCollections

- existing fields
- `ledger_id`
- `status`

Collections are ledger-scoped, not user-scoped.

### ExpenseItems

- existing fields
- `ledger_id`
- `status`

Items are ledger-scoped, not user-scoped.

## Soft Delete Rule

Application data is never hard-deleted.

Affected models:

- `User`
- `Ledger`
- `LedgerMembership`
- `ExpenseCategory`
- `ExpenseCollection`
- `ExpenseItem`

Implementation rule:

- add `status` with default `active`
- deletion means `status = deleted`
- normal scopes and API responses only return active rows

## Ledger Access Rules

- a user may only access a ledger if they have an active membership
- all reads and writes for categories, collections, items, summaries, and combined list are scoped to the current ledger
- all category and collection references must belong to the same ledger as the item being created or updated

## Default Ledger Rules

Default ledger is stored on `ledger_memberships.is_default`.

Rules:

- on first ledger creation for a user, its owner membership becomes default
- when a user sets another ledger as default, all of that user's other memberships are unset first
- if a default ledger becomes deleted or the membership is removed, the oldest active membership becomes the new default

## Share Model

MVP 2 does not use invitations.

Sharing flow:

- owner creates or selects a target user
- owner adds the user directly to `ledger_memberships`
- removing access means soft-deleting or deactivating that membership

MVP 2 permissions:

- `owner`: full read/write plus membership management
- `member`: full read/write within ledger data

## API Direction

All data APIs become ledger-scoped:

- `GET /ledgers`
- `POST /ledgers`
- `PATCH /ledgers/:id`
- `POST /ledgers/:id/set_default`
- `GET /ledgers/:ledger_id/members`
- `POST /ledgers/:ledger_id/members`
- `DELETE /ledgers/:ledger_id/members/:user_id`
- `GET /ledgers/:ledger_id/summary/monthly`
- `GET /ledgers/:ledger_id/expenses/combined_list`
- `GET /ledgers/:ledger_id/expense_categories`
- `POST /ledgers/:ledger_id/expense_categories`
- `GET /ledgers/:ledger_id/expense_collections`
- `POST /ledgers/:ledger_id/expense_collections`
- `GET /ledgers/:ledger_id/expense_items`
- `POST /ledgers/:ledger_id/expense_items`

`GET /auth/me` should return:

- current user
- active ledgers available to the user
- default ledger id

## Frontend Direction

Frontend state must explicitly track the active ledger.

Required changes:

- auth/bootstrap loads user plus ledgers
- a ledger selector becomes available in the authenticated app
- all catalog, records, and editor requests use the active ledger id
- cached data keys must include ledger id so ledgers do not leak into one another

## Migration Strategy

1. Add ledgers, memberships, and status columns.
2. Backfill one personal ledger per existing user.
3. Backfill categories, collections, and items with that ledger.
4. Switch APIs from user scope to ledger scope.
5. Add frontend active-ledger state and selector.
