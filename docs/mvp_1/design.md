# MVP 1 Design Document

## Overview

This document defines the MVP 1 design for the expense tracker. The product goal is a mobile-first Progressive Web App (PWA) backed by a Ruby on Rails API. The MVP focuses on fast expense capture, secure access control, scalable summary analytics, and a lightweight installable app experience on phone and desktop home screens.

MVP 1 is intentionally narrow. It should solve the core workflow of:

1. Sign in with Google.
2. Pass backend whitelist authorization.
3. Create and manage expenses and collections.
4. View a combined list of records.
5. View lightweight home summaries and a detailed summary tab.
6. Upload receipt images for expense items.

The MVP does not aim to be a traditional multi-page web application or a feature-heavy admin dashboard. It should feel closer to a small, focused app that can be installed and used primarily on mobile.

## Product Principles

- Mobile-first interaction and layout.
- Fast expense entry is more important than heavy reporting screens, but analytics APIs should still be designed to scale.
- Secure access is enforced by the backend, not only by the client.
- PWA behavior should support installation, offline viewing of recent data, and a minimal browser chrome experience.
- The design should remain simple enough to iterate on during repeated review cycles.

## Architecture

## Backend

- Framework: Ruby on Rails
- Responsibility: authentication, authorization, persistence, file uploads, aggregation, and API responses
- API style: JSON-only endpoints for the frontend
- Storage:
  - PostgreSQL for application data
  - Active Storage for receipt uploads

Rails should act as the system of record. Business rules, whitelist checks, data integrity, aggregate calculations, and analytics query logic must live on the backend.

## Frontend

- Framework: Vue 3 + Vite
- App type: Progressive Web App
- State management: Pinia
- Routing: Vue Router
- PWA support: `vite-plugin-pwa`
- Offline cache:
  - Static assets via service worker
  - Recent summaries and recent expense lists via IndexedDB

The frontend should be optimized for mobile screens, but still behave well on desktop.

## Authentication and Access Control

The application uses Google Sign-In plus a backend whitelist.

## Authentication Flow

1. The frontend uses Google Identity Services to obtain an `id_token`.
2. The frontend sends the token to `POST /auth/google`.
3. The backend verifies the token with Google.
4. The backend extracts the user email from the verified token payload.
5. The backend checks whether the email exists in the application whitelist.
6. If the email is allowed, the backend creates or updates the user record.
7. The backend returns an authenticated session to the frontend.

## Whitelist

The whitelist should be stored in secure server-side configuration, ideally Rails credentials with optional environment variable fallback.

Example approach:

```ruby
allowed_emails = Rails.application.credentials.whitelist[:emails] || []
render_forbidden unless allowed_emails.include?(email)
```

## Session Strategy

Preferred MVP approach:

- Use secure, HttpOnly cookies for session authentication.

Reasoning:

- Better default security than storing tokens in browser-managed JavaScript state.
- Simpler frontend token handling.
- Better fit for a single backend-owned application.

JWT remains an acceptable fallback if cross-domain constraints make cookie-based auth inconvenient.

## Data Model

## Users

- `id`
- `email`
- `name`
- `avatar_url`
- timestamps

## ExpenseCategories

- `id`
- `name`
- `icon`
- `ledger_id`
- timestamps

Each category belongs to one ledger. Categories should be ledger-scoped so shared ledgers and analytics can remain consistent.

## ExpenseCollections

- `id`
- `name`
- `expense_category_id`
- `start_date`
- `end_date`
- `total`
- `ledger_id`
- timestamps

A collection groups multiple expense items under a shared concept, such as a trip, event, or project.

## ExpenseItems

- `id`
- `name`
- `amount`
- `expense_date`
- `notes`
- `metadata`
- `expense_category_id`
- `expense_collection_id` nullable
- `ledger_id`
- timestamps

Standalone expense items have no collection. Collection-linked items contribute to collection totals and date range metadata.

## ExpenseReceipts

- `id`
- `expense_item_id`
- Active Storage attachment reference
- timestamps

Receipts are attached to expense items only in MVP 1.

## Database Notes

- PostgreSQL is recommended from the start because `metadata` is expected to use `jsonb`.
- All ledger-owned records should enforce foreign keys.
- Common query fields should be indexed:
  - `ledger_id`
  - `expense_date`
  - `expense_collection_id`
  - `expense_category_id`
- Analytics-heavy composite indexes should be added early:
  - `(ledger_id, expense_date)`
  - `(ledger_id, expense_category_id, expense_date)`
- Monetary fields should use a precise numeric type rather than float.

## Domain Rules

## Collection Aggregation

Whenever an `ExpenseItem` is created, updated, or deleted, the backend must recalculate the related collection fields:

- `total`
- `start_date`
- `end_date`

Rails callbacks may trigger the recalculation, but the calculation itself should live in a service object so it is easier to test and maintain.

Recommended pattern:

- `ExpenseItem` model callback triggers `Collections::RecalculateTotals`
- Service recalculates from persisted data instead of trying to infer deltas in many branches

## Ownership Rules

- A user can only access ledgers they own or that have been explicitly shared with them.
- Categories, collections, items, and receipts must belong to the active ledger.
- A collection and its child items must belong to the same ledger.
- A category and the records that reference it must belong to the same ledger.

## API Design

## Authentication

### `POST /auth/google`

Purpose:

- Verify Google token
- Enforce whitelist
- Create or update user
- Return authenticated session state

## Summary

### `GET /summary/monthly`

Purpose:

- Return category totals for a given month

Suggested inputs:

- `month` in `YYYY-MM` format

Suggested response shape:

```json
{
  "month": "2026-03",
  "currency": "USD",
  "total": "480.50",
  "categories": [
    {
      "category_id": 1,
      "name": "Food",
      "icon": "utensils",
      "total": "210.00",
      "percentage": 43.70
    }
  ]
}
```

## Analytics

Analytics should be implemented as a dedicated ledger-scoped API namespace rather than by reusing list endpoints and aggregating on the client.

Recommended namespace:

- `GET /ledgers/:ledger_id/analytics/summary_overview`
- `GET /ledgers/:ledger_id/analytics/spending_trend`
- `GET /ledgers/:ledger_id/analytics/category_breakdown`
- `GET /ledgers/:ledger_id/analytics/filters`

Recommended goals:

- Keep analytics aggregation on the backend.
- Support reusable period controls across screens.
- Support chart filters without changing the response contract later.
- Keep the query layer replaceable if rollup tables or materialized views are needed in the future.

### `GET /ledgers/:ledger_id/analytics/summary_overview`

Purpose:

- Return lightweight totals for the selected period for use on the home tab

Suggested inputs:

- `period_type=month|week|ytd|custom`
- `anchor_month=YYYY-MM`
- optional `start_date`, `end_date`, `category_id`

### `GET /ledgers/:ledger_id/analytics/spending_trend`

Purpose:

- Return chart-ready data for monthly line and bar charts

Suggested inputs:

- `granularity=month`
- `months=6|12`
- `anchor_month=YYYY-MM`
- optional `category_id`
- optional `compare=none|last_month|last_3_months`

Suggested response shape:

```json
{
  "granularity": "month",
  "range": {
    "start_month": "2025-11",
    "end_month": "2026-04"
  },
  "series": [
    {
      "key": "current",
      "label": "Current range",
      "points": [
        { "month": "2025-11", "total": "320.50" },
        { "month": "2025-12", "total": "410.00" }
      ]
    },
    {
      "key": "compare",
      "label": "Previous period",
      "points": [
        { "month": "2025-08", "total": "290.10" }
      ]
    }
  ]
}
```

### `GET /ledgers/:ledger_id/analytics/category_breakdown`

Purpose:

- Return category totals and percentages for a selected period, typically a month

Suggested inputs:

- `period_type=month`
- `anchor_month=YYYY-MM`
- optional `category_id`

Suggested response shape:

```json
{
  "period": {
    "type": "month",
    "label": "April 2026",
    "start_date": "2026-04-01",
    "end_date": "2026-04-30"
  },
  "total": "482.30",
  "categories": [
    {
      "category_id": 1,
      "name": "Food",
      "icon": "utensils",
      "total": "180.00",
      "percentage": 37.3
    }
  ]
}
```

### `GET /ledgers/:ledger_id/analytics/filters`

Purpose:

- Return reusable dropdown options for analytics screens

Suggested contents:

- available categories
- compare modes
- supported trend windows

## Combined List

### `GET /expenses/combined_list`

Purpose:

- Return a unified timeline that merges:
  - `ExpenseCollection`
  - standalone `ExpenseItem` records where `expense_collection_id` is null

Supported filters:

- `page`
- `per_page`
- `sort`
- `search`
- optional month or category filters in a later iteration

The response should normalize both record types into one structure so the frontend can render a mixed feed without branching on unrelated fields.

Suggested response shape:

```json
{
  "page": 1,
  "has_next_page": true,
  "items": [
    {
      "record_type": "collection",
      "id": 10,
      "title": "Tokyo Trip",
      "amount": "340.00",
      "date": "2026-03-18",
      "category": {
        "id": 3,
        "name": "Travel",
        "icon": "plane"
      }
    },
    {
      "record_type": "item",
      "id": 24,
      "title": "Lunch",
      "amount": "18.50",
      "date": "2026-03-17",
      "category": {
        "id": 1,
        "name": "Food",
        "icon": "utensils"
      }
    }
  ]
}
```

## CRUD Resources

Standard authenticated CRUD endpoints are needed for:

- `expense_items`
- `expense_collections`
- `expense_categories`

Receipt upload may be represented either as part of `expense_items` mutation flow or as a dedicated nested endpoint.

## File Uploads

Receipt images are uploaded through Rails Active Storage.

MVP requirements:

- Attach image to an `ExpenseItem`
- Validate file type and size
- Return a usable URL or blob reference for frontend preview

## Frontend Experience

## App Shell

The frontend should behave like a focused app rather than a generic website.

Requirements:

- Installable PWA
- `display: standalone`
- App icons and theme colors configured
- Safe-area support for mobile devices
- Good behavior in portrait mobile layouts

## Page Structure

## Expense Home Tab

Purpose:

- Default landing page after login
- Show a lightweight summary card plus the expense list for the selected period

UI elements:

- simplified summary total
- reusable period controls
- sort control for the expense list
- floating create action

The home tab should remain intentionally light. Detailed trend and category charts belong in a separate Summary tab.

## Summary Tab

Purpose:

- Show detailed analytics for the selected time period

UI elements:

- reusable month selector with previous, next, and return-to-current controls
- monthly spending trend chart
- compare dropdown with options such as last month and last 3 months
- category filter dropdown
- category pie chart with totals and percentages

The chart library should prioritize fast implementation and maintainability. ECharts is the safer MVP choice over D3 for this use case.

## Combined List Page

Purpose:

- Display a mixed feed of collections and standalone items

UI elements:

- Search field
- Sort/filter entry point
- Infinite scroll or paginated load on scroll end
- Two visual row types:
  - simple expense item row
  - richer collection card

## Editor Page

Purpose:

- Create or update records quickly

UI elements:

- Toggle between standalone item and collection
- Amount input should be the primary focus
- Numeric keypad on mobile
- Optional collection selector for item records
- Receipt upload entry

MVP editing flow should optimize for speed over form complexity.

## UI and UX Guidelines

- Minimal layout and reduced visual noise
- The amount field should be the main interaction target
- Important actions should be reachable with one hand on mobile
- Summary controls should reuse one period selector model across screens
- Collection total updates should provide lightweight visual feedback
- Loading and save states should be visible but subtle
- Empty states should guide the user toward creating the first expense quickly

## Offline Strategy

MVP 1 should support lightweight offline behavior, not full offline mutation sync.

Supported offline capabilities:

- Cache app shell and static assets
- Cache the most recent summary response
- Cache recent list results
- Allow read-only viewing of recent cached data when offline

Not included in MVP 1:

- Reliable offline creation and delayed sync
- Conflict resolution
- Full local-first data model

## Out of Scope for MVP 1

- Traditional desktop-first admin dashboard
- Advanced custom reporting beyond the dedicated summary tab
- Multi-user sharing inside the same account space
- Full offline write support
- OCR or automatic receipt extraction
- Complex budgeting features

## Open Decisions

- Confirm whether authentication will use secure cookies or JWT.
- Confirm whether the frontend will live in the same repository under a dedicated folder.
- Confirm whether Rails will serve the built frontend assets directly in production-like environments.
- Confirm file size and type limits for receipt uploads.
- Confirm whether the first analytics version will query raw expense tables directly or add rollup tables later if needed.

## Success Criteria

MVP 1 is successful if a whitelisted user can:

1. Install the app as a PWA.
2. Sign in with Google.
3. Add a normal expense item.
4. Create a collection and associate items with it.
5. Upload a receipt image to an item.
6. Browse a combined list of records.
7. View lightweight home summaries.
8. Open a detailed summary tab with trend and category analytics.
