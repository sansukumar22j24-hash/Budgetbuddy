# SpendWise Architecture & Stage Tracker

## Overview

**SpendWise** is a smart weekly spending limit and expense management platform built for tighter short-term financial control in **Indian Rupees (INR, ₹)** using timezone **`Asia/Kolkata` (IST)** and **`DD/MM/YYYY`** date formatting.

```text
Flutter App (Riverpod + fl_chart + Secure Storage + Local Notifications)
        │  HTTPS / REST JSON  (Bearer JWT)
        ▼
FastAPI Backend (Pydantic v2 + SQLAlchemy 2.0 + Alembic + bcrypt + JWT)
        │  SQLite WAL + Foreign Keys ON (integer paise / Decimal)
        ▼
Single Shared SQLite Database (backend/data/spendwise.db)
```

## Folder Structure (`Source-Code/`)

```text
Source-Code/
├── lib/
│   ├── main.dart                     # Entry point wrapped in ProviderScope
│   ├── app.dart                      # SpendWiseApp root widget & themes
│   ├── core/
│   │   ├── config/                   # API base URL, INR, IST, DD/MM/YYYY config
│   │   ├── constants/                # Endpoints, storage keys, budget thresholds
│   │   ├── errors/                   # Typed AppException hierarchy
│   │   ├── network/                  # HTTP REST ApiClient with timeout & error mapping
│   │   ├── storage/                  # FlutterSecureStorage wrapper
│   │   ├── theme/                    # Light & dark fintech design tokens
│   │   ├── utils/                    # Integer paise INR & DD/MM/YYYY formatters
│   │   └── widgets/                  # Shared UI primitives (created as stages progress)
│   ├── shared/
│   │   └── models/                   # Shared API response models
│   └── features/                     # Feature-first modules (Stages 2–23)
│       ├── onboarding/
│       ├── auth/
│       ├── shell/
│       ├── dashboard/
│       ├── budget/
│       ├── expenses/
│       ├── income/
│       ├── categories/
│       ├── recurring/
│       ├── payment_methods/
│       ├── analytics/
│       ├── notifications/
│       ├── savings_goals/
│       ├── gamification/
│       ├── reports/
│       └── profile/
├── test/                             # Flutter unit & widget tests
├── backend/
│   ├── alembic.ini                   # Alembic migration configuration
│   ├── requirements.txt              # Pinned Python dependencies
│   ├── .env.example                  # Backend environment template
│   ├── data/                         # Persistent SQLite database directory (gitignored)
│   ├── migrations/
│   │   ├── env.py                    # SQLAlchemy metadata + batch mode for SQLite
│   │   └── versions/
│   │       └── 0001_initial_schema.py
│   ├── app/
│   │   ├── main.py                   # FastAPI application factory & exception handlers
│   │   ├── core/                     # config, money (paise/Decimal), dates (IST), security
│   │   ├── db/                       # DeclarativeBase, session, SQLite PRAGMAs
│   │   ├── models/                   # 16 normalized SQLAlchemy 2.0 ORM models + enums
│   │   ├── schemas/                  # Pydantic v2 request/response schemas
│   │   ├── services/                 # Business logic (added per stage)
│   │   └── api/v1/endpoints/         # Versioned REST API routers
│   └── tests/                        # pytest integration & unit tests
└── docs/
    └── ARCHITECTURE.md
```

## Database Schema (ER Overview)

```mermaid
erDiagram
    users ||--|| user_preferences : has
    users ||--o{ categories : owns
    users ||--o{ payment_methods : owns
    users ||--o{ weekly_budgets : sets
    weekly_budgets ||--o{ budget_envelopes : divides
    categories ||--o{ budget_envelopes : scopes
    users ||--o{ expenses : logs
    weekly_budgets ||--o{ expenses : tracks
    categories ||--o{ expenses : classifies
    payment_methods ||--o{ expenses : pays
    recurring_expenses ||--o{ expenses : generates
    expenses ||--o| split_expenses : splits
    split_expenses ||--o{ split_participants : assigns
    users ||--o{ income : records
    users ||--o{ savings_goals : targets
    savings_goals ||--o{ goal_contributions : collects
    users ||--o{ notifications : receives
    users ||--o{ achievements : earns
    users ||--o{ challenges : joins
```

All 14 required tables are present plus 2 normalized supporting tables:
1. `users`
2. `user_preferences`
3. `categories`
4. `payment_methods`
5. `weekly_budgets`
6. `budget_envelopes` *(normalized envelope allocation per category/week)*
7. `recurring_expenses`
8. `expenses`
9. `income`
10. `split_expenses`
11. `split_participants` *(normalized per-person shares)*
12. `savings_goals`
13. `goal_contributions`
14. `notifications` *(with `UNIQUE(user_id, dedup_key)` to prevent duplicate alerts)*
15. `achievements`
16. `challenges`

## Monetary & Date Guarantees

- **Zero float arithmetic:** Every monetary column in SQLite is `INTEGER` paise (`1 INR = 100 paise`). Python helpers in `backend/app/core/money.py` reject `float` and `bool` inputs and perform rounding with `Decimal` (`ROUND_HALF_UP`).
- **Even splits without lost paise:** `split_paise_evenly` distributes remainder paise deterministically so shares always sum to `total_paise`.
- **IST & DD/MM/YYYY:** `backend/app/core/dates.py` computes week ranges using `Asia/Kolkata` calendar dates (`week_start_day` 0=Monday..6=Sunday), verified across month, year, and leap-year boundaries.
- **Data safety:** `PRAGMA foreign_keys = ON`, `journal_mode = WAL`, `busy_timeout = 5000`, `synchronous = NORMAL`. Payment methods never store UPI PINs, CVVs, full card numbers, or banking passwords.

## 25-Stage Roadmap

| Stage | Module | Status |
|---:|---|---|
| 1 | Project architecture and folder structure | Done |
| 2 | Onboarding and splash screen | Pending |
| 3 | Registration and login | Pending |
| 4 | Navigation and theme system | Pending |
| 5 | Dashboard | Pending |
| 6 | Weekly budget management | Pending |
| 7 | Automatic weekly reset | Pending |
| 8 | Add expense functionality | Pending |
| 9 | Edit and delete expenses | Pending |
| 10 | Income management | Pending |
| 11 | Custom categories | Pending |
| 12 | Recurring expenses | Pending |
| 13 | Split expenses | Pending |
| 14 | Payment methods | Pending |
| 15 | Transaction search and filters | Pending |
| 16 | Advanced analytics | Pending |
| 17 | Weekly spending comparison | Pending |
| 18 | Budget alerts and notifications | Pending |
| 19 | Smart spending insights | Pending |
| 20 | Savings goals | Pending |
| 21 | Spending challenges and achievements | Pending |
| 22 | Monthly and yearly reports | Pending |
| 23 | Profile and settings | Pending |
| 24 | Database optimization and automated testing | Pending |
| 25 | Final integration and production polishing | Pending |
