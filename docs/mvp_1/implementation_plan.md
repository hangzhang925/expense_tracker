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
- MVP focus: secure login, expense capture, combined list, monthly summary, receipt upload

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
| M2-02 | Implement `POST /auth/google` | todo | Verify token, whitelist, create/update user |
| M2-03 | Add whitelist configuration via credentials/env | todo | Server-side only |
| M2-04 | Create `User` model and persistence flow | todo | Email should be unique |
| M2-05 | Implement authenticated session issuance | todo | Prefer secure HttpOnly cookie |
| M2-06 | Add request tests for auth success and failure paths | todo | Invalid token, non-whitelisted email, repeat login |

### Milestone 3: Data Model and Persistence

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M3-01 | Switch database configuration to PostgreSQL | todo | Replace SQLite default |
| M3-02 | Create `users` table | todo | Basic identity fields |
| M3-03 | Create `expense_categories` table | todo | User-scoped categories |
| M3-04 | Create `expense_collections` table | todo | Aggregated collection record |
| M3-05 | Create `expense_items` table | todo | Standalone or collection-linked items |
| M3-06 | Create receipt storage model and attachments | todo | Active Storage integration |
| M3-07 | Add foreign keys and indexes | todo | Required for integrity and query performance |
| M3-08 | Add model validations and ownership constraints | todo | User/category/collection consistency |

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
| M7-01 | Initialize Vue 3 + Vite frontend | todo | Suggested path: `frontend/` |
| M7-02 | Add Vue Router and Pinia | todo | Core app structure |
| M7-03 | Add `vite-plugin-pwa` and manifest config | todo | Installable app setup |
| M7-04 | Build app shell and mobile-safe layout primitives | todo | Safe area, spacing, navigation |
| M7-05 | Define API client, auth handling, and error handling pattern | todo | Shared frontend infrastructure |

### Milestone 8: Frontend Authentication

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M8-01 | Add Google Sign-In on frontend | todo | Google Identity Services |
| M8-02 | Integrate with backend `POST /auth/google` | todo | Login flow |
| M8-03 | Persist and restore authenticated user state | todo | Cookie-aware or token-aware flow |
| M8-04 | Add route protection for authenticated pages | todo | Redirect unauthenticated users |
| M8-05 | Add logout behavior | todo | Clear session and reset store |

### Milestone 9: Editor Page

| ID | Task | Status | Notes |
| --- | --- | --- | --- |
| M9-01 | Design mobile-first editor layout | todo | Fast entry is the top priority |
| M9-02 | Implement create/edit item flow | todo | Core MVP path |
| M9-03 | Implement create/edit collection flow | todo | Name, category, dates through child items |
| M9-04 | Add collection selector for item form | todo | Optional association |
| M9-05 | Optimize amount input for mobile numeric entry | todo | Autofocus and keypad behavior |
| M9-06 | Add receipt upload UI | todo | Camera/file picker |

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
| M11-01 | Design summary page layout | todo | Month switcher, chart, category list |
| M11-02 | Implement monthly summary data fetch | todo | Tied to selected month |
| M11-03 | Implement donut chart | todo | Prefer ECharts for MVP |
| M11-04 | Implement category list and tap-through navigation | todo | Navigate to filtered list |
| M11-05 | Add loading, empty, and error states | todo | Keep transitions clear |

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
| Full offline expectations expand mid-MVP | Increases complexity significantly | Keep MVP offline mode read-only |
| Frontend and backend evolve without a shared contract | Slows review and implementation | Update this plan and the design doc together |

## Immediate Next Tasks

| Priority | Task | Status | Notes |
| --- | --- | --- | --- |
| P0 | Confirm cookie vs JWT authentication | todo | Needed before auth implementation |
| P0 | Confirm PostgreSQL adoption for MVP | todo | Needed before schema work |
| P0 | Confirm frontend folder location | todo | Needed before PWA scaffolding |
| P1 | Implement backend auth foundation | todo | First major coding milestone |
| P1 | Define combined list API contract in code-level detail | todo | Unblocks frontend list page |

## Update Rules

When this document is updated during implementation:

- Change task status instead of rewriting the whole section.
- Add short notes when a task becomes blocked.
- Add new tasks if scope changes, but keep MVP boundaries explicit.
- Update the design doc if a task changes the agreed product or architecture direction.
