# MVP 1 Implementation Plan

## Purpose

This document tracks the implementation work for MVP 1. It is intended to be updated during review cycles so we can keep scope, task ownership, and status visible in one place.

## Status Legend

- `todo`: not started
- `in_progress`: actively being worked on
- `blocked`: waiting on a decision or dependency
- `review`: implemented and waiting for review
- `done`: accepted and complete

## Project Snapshot

- Current repository baseline: new Rails application with no MVP-specific API implementation yet
- Frontend direction: Vue 3 + Vite PWA
- Backend direction: Rails API + PostgreSQL + Active Storage
- MVP focus: secure login, expense capture, combined list, scalable summary analytics, receipt upload

## Milestones

### Milestone 0: Foundation Decisions

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M0-01 | Confirm frontend stack as Vue 3 + Vite PWA | done | Confirmed; no uni-app |
| M0-02 | Confirm MVP scope and major pages | done | Summary, Combined List, Editor |
| M0-03 | Confirm auth session strategy | todo | Prefer secure HttpOnly cookie unless frontend constraints force JWT |
| M0-04 | Confirm database move from SQLite to PostgreSQL | todo | Required for `jsonb` and better production fit |
| M0-05 | Confirm frontend location in repo | todo | Suggested path: `frontend/` |

### Milestone 1: Backend Platform

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M1-01 | Convert backend structure to API-first conventions | todo | Controllers, serializers/response shapes, shared error handling |
| M1-02 | Add CORS or same-origin static serving strategy | todo | Depends on frontend hosting approach |
| M1-03 | Add authentication base controller behavior | todo | Reject unauthenticated access consistently |
| M1-04 | Define JSON error response format | todo | Needed before frontend integration |
| M1-05 | Configure time zone and date handling conventions | todo | Keep month-based summary logic predictable |

### Milestone 2: Authentication and Authorization

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M2-01 | Add Google token verification dependency | todo | Gem selection and setup |
| M2-02 | Implement `POST /auth/google` | review | Working in development flow; should keep matching whitelist + session contract |
| M2-03 | Add whitelist configuration via credentials/env | review | Present in server-side auth flow |
| M2-04 | Create `User` model and persistence flow | done | User persistence and session payload are already in place |
| M2-05 | Implement authenticated session issuance | review | Session/cookie-based flow is already wired |
| M2-06 | Add request tests for auth success and failure paths | review | Integration coverage exists for whitelist success/failure and session payload |

### Milestone 3: Data Model and Persistence

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M3-01 | Switch database configuration to PostgreSQL | todo | Replace SQLite default |
| M3-02 | Create `users` table | todo | Basic identity fields |
| M3-03 | Create `expense_categories` table | todo | Ledger-scoped categories are preferred over user-only scoping |
| M3-04 | Create `expense_collections` table | todo | Aggregated collection record |
| M3-05 | Create `expense_items` table | todo | Standalone or collection-linked items |
| M3-06 | Create receipt storage model and attachments | todo | Active Storage integration |
| M3-07 | Add foreign keys and indexes | todo | Required for integrity and query performance |
| M3-08 | Add model validations and ownership constraints | todo | User/category/collection consistency |
| M3-09 | Add `ledger_id` to expense domain tables and enforce ledger ownership | todo | Required for scalable analytics and shared ledgers |
| M3-10 | Standardize money columns for analytics-safe aggregation | todo | Prefer precise numeric columns and leave room for future currency handling |
| M3-11 | Add analytics-oriented composite indexes | todo | At minimum `(ledger_id, expense_date)` and `(ledger_id, expense_category_id, expense_date)` |

### Milestone 4: Aggregation and Business Logic

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M4-01 | Implement collection recalculation service | todo | Recompute total, start_date, end_date |
| M4-02 | Trigger recalculation from item lifecycle callbacks | todo | After save and after destroy |
| M4-03 | Add tests for collection total/date updates | todo | Covers create, update, delete |
| M4-04 | Decide null/empty behavior for collection with zero items | todo | Important API behavior decision |

### Milestone 5: Core API Endpoints

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M5-01 | Implement category CRUD endpoints | todo | Authenticated and user-scoped |
| M5-02 | Implement collection CRUD endpoints | todo | Authenticated and user-scoped |
| M5-03 | Implement item CRUD endpoints | todo | Authenticated and user-scoped |
| M5-04 | Implement `GET /summary/monthly` | todo | Month-based category totals |
| M5-05 | Implement `GET /expenses/combined_list` | todo | Merge collections and standalone items |
| M5-06 | Add pagination contract for combined list | todo | Page, per_page, has_next_page |
| M5-07 | Add search and sorting for combined list | todo | Keep response shape stable |
| M5-08 | Add API request tests for summary and combined list | todo | Includes edge cases |

### Milestone 5A: Analytics API Foundation

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M5A-01 | Define a dedicated analytics namespace under ledgers | done | Implemented as `/ledgers/:ledger_id/analytics/*` |
| M5A-02 | Standardize analytics request parameters | review | `period_type`, `anchor_month`, `category_id`, `compare`, and `months` are supported now |
| M5A-03 | Implement `GET /ledgers/:ledger_id/analytics/summary_overview` | done | Home summary card uses this contract |
| M5A-04 | Implement `GET /ledgers/:ledger_id/analytics/spending_trend` | done | Supports 6/12 month windows, comparisons, and category filters |
| M5A-05 | Implement `GET /ledgers/:ledger_id/analytics/category_breakdown` | done | Returns period total plus category percentages |
| M5A-06 | Implement `GET /ledgers/:ledger_id/analytics/filters` | done | Returns categories, compare options, and trend window options |
| M5A-07 | Add query objects for analytics aggregation | done | Query layer lives under `app/queries/analytics` |
| M5A-08 | Keep analytics logic out of controllers and frontend | review | Summary charts now use dedicated APIs; home expense list still does lightweight client shaping |
| M5A-09 | Add request tests for analytics endpoints | review | Added integration coverage for summary overview, trend, and category breakdown |
| M5A-10 | Evaluate whether rollup tables are needed later | todo | Keep for future scale work if data volume grows |

### Milestone 6: Receipt Uploads

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M6-01 | Set up Active Storage | todo | Local first, extensible later |
| M6-02 | Add receipt attachment flow to expense items | todo | Upload and retrieval |
| M6-03 | Validate receipt file type and size | todo | Prevent misuse |
| M6-04 | Add API response fields for receipt preview/use | todo | URL or blob metadata |
| M6-05 | Add tests for upload success and failure | todo | Invalid file, missing item, unauthorized |

### Milestone 7: Frontend PWA Foundation

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M7-01 | Initialize Vue 3 + Vite frontend | done | Frontend lives in `frontend/` |
| M7-02 | Add Vue Router and Pinia | done | App routing and stores are already wired |
| M7-03 | Add `vite-plugin-pwa` and manifest config | review | Build generates manifest and service worker |
| M7-04 | Build app shell and mobile-safe layout primitives | review | Mobile shell, bottom nav, floating create button, and safe-area aware layout are in place |
| M7-05 | Define API client, auth handling, and error handling pattern | review | Shared client exists in `frontend/src/services/api.js` |

### Milestone 8: Frontend Authentication

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M8-01 | Add Google Sign-In on frontend | review | Login screen is implemented and styled for mobile |
| M8-02 | Integrate with backend `POST /auth/google` | review | Auth store uses the backend login contract |
| M8-03 | Persist and restore authenticated user state | review | Session bootstrap and active ledger restore are wired |
| M8-04 | Add route protection for authenticated pages | review | Auth-only routing is in place |
| M8-05 | Add logout behavior | done | Sign out lives in the bottom of Profile |

### Milestone 9: Editor Page

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M9-01 | Design mobile-first editor layout | review | Editor uses the new mobile app visual language |
| M9-02 | Implement create/edit item flow | review | Item create/edit path is wired |
| M9-03 | Implement create/edit collection flow | review | Collection create/edit path is wired |
| M9-04 | Add collection selector for item form | done | Available in the item editor form |
| M9-05 | Optimize amount input for mobile numeric entry | review | Numeric input mode is applied; more polish can follow |
| M9-06 | Add receipt upload UI | review | Receipt picker and preview exist in the editor |

### Milestone 10: Combined List Page

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M10-01 | Design mixed list interaction model | todo | Item row and collection card |
| M10-02 | Implement combined list rendering | todo | Based on normalized API response |
| M10-03 | Implement search UI | todo | Backend-driven search |
| M10-04 | Implement sort/filter controls | todo | Keep UI minimal |
| M10-05 | Implement infinite scroll or load-more behavior | todo | Trigger next page fetch |
| M10-06 | Preserve filter/search state across navigation | todo | Important for usability |

### Milestone 11: Summary Page

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M11-01 | Design dedicated summary tab layout | done | Summary is now a separate bottom-tab screen |
| M11-02 | Extract a reusable month selector component | done | Shared `MonthSelector` component is implemented |
| M11-03 | Consolidate month navigation rules across screens | review | Home and summary use the same month selector contract |
| M11-04 | Implement monthly spending trend chart | done | Trend screen supports line and bar visualization |
| M11-05 | Add comparison dropdown for trend chart | done | Last month and last 3 months are supported |
| M11-06 | Add category filter dropdown for trend chart | done | Analytics filters drive the category selector |
| M11-07 | Implement category pie chart breakdown | done | Pie chart plus totals list are implemented |
| M11-08 | Add month selector controls to category breakdown | done | Breakdown month uses the same reusable selector |
| M11-09 | Add loading, empty, and error states | review | Added to summary views; visual polish can continue |
| M11-10 | Keep home tab summary intentionally lightweight | done | Home now focuses on the simplified summary and expense list |

### Milestone 12: Offline and PWA Behavior

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M12-01 | Cache static assets via service worker | todo | App shell reliability |
| M12-02 | Cache latest summary response in IndexedDB | todo | Read-only offline access |
| M12-03 | Cache recent combined list pages in IndexedDB | todo | Read-only offline access |
| M12-04 | Define offline fallback UI states | todo | Inform the user clearly |
| M12-05 | Verify installability on mobile and desktop | todo | Manifest and service worker checks |

### Milestone 13: QA and Review Readiness

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M13-01 | Add backend request/model test coverage for MVP flows | todo | Focus on auth, summary, list, uploads |
| M13-02 | Add frontend smoke tests or manual QA checklist | todo | Keep scope practical |
| M13-03 | Validate mobile layout on common screen sizes | todo | Narrow phone widths first |
| M13-04 | Validate PWA install and standalone behavior | todo | Home screen launch experience |
| M13-05 | Prepare review checklist for MVP acceptance | todo | Shared review language |

## Cross-Cutting Risks

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Delay in choosing cookie vs JWT auth | Blocks frontend auth implementation | Decide before Milestone 8 |
| Staying on SQLite too long | Creates rework for `jsonb` and query behavior | Move to PostgreSQL early |
| Combined list response shape changes late | Causes repeated frontend refactors | Lock API contract early |
| Analytics built from list endpoints on the client | Causes performance issues and duplicated logic | Add dedicated analytics APIs and query objects |
| Missing `ledger_id` in analytics-critical tables | Makes shared-ledger reporting harder to scale | Normalize ledger ownership before analytics work grows |
| Full offline expectations expand mid-MVP | Increases complexity significantly | Keep MVP offline mode read-only |
| Frontend and backend evolve without a shared contract | Slows review and implementation | Update this plan and the design doc together |

## Immediate Next Tasks

| Priority | Task | Status | Notes |
| --- | --- | --- | --- |
| P0 | Confirm cookie vs JWT authentication | todo | Needed before auth implementation |
| P0 | Confirm PostgreSQL adoption for MVP | todo | Needed before schema work |
| P0 | Confirm frontend folder location | todo | Needed before PWA scaffolding |
| P0 | Normalize ledger ownership in the expense domain model | todo | Needed before scalable analytics API work |
| P1 | Define analytics API contracts before building summary charts | done | Summary charts now use dedicated analytics endpoints |
| P1 | Implement backend auth foundation | todo | First major coding milestone |
| P1 | Define combined list API contract in code-level detail | todo | Unblocks frontend list page |

## Update Rules

When this document is updated during implementation:

- Change task status instead of rewriting the whole section.
- Add short notes when a task becomes blocked.
- Add new tasks if scope changes, but keep MVP boundaries explicit.
- Update the design doc if a task changes the agreed product or architecture direction.
