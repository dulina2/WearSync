# WearSync – Smart Wearable Companion App

WearSync is a full-stack smart wearable companion platform combining a **Flutter (Material 3)** cross-platform mobile application with a **Node.js + Express + TypeScript + MySQL + Prisma ORM** backend, modular wearable integrations (**Bluetooth Low Energy GATT**, **Android Health Connect**, **Apple HealthKit**, and **Manual Logging**), offline sync queueing, and privacy-first informational AI insights.

## Repository Structure

```text
WearSync/
├── mobile/                  # Flutter Material 3 mobile application
│   ├── lib/
│   │   ├── core/            # Theme, spacing, responsive widgets, Dio client, offline cache/queue
│   │   ├── features/        # Auth, onboarding, dashboard, devices, wearables, activity, health, goals, notifications, insights, profile
│   │   ├── providers/       # ThemeMode & Connectivity/Sync coordinator providers
│   │   └── routes/          # GoRouter configuration & adaptive phone/tablet shell
│   ├── assets/
│   ├── test/                # Unit, provider, widget, accessibility & integration tests
│   └── pubspec.yaml
├── backend/                 # Node.js + Express + TypeScript + Prisma API
│   ├── src/
│   │   ├── config/          # Zod-validated env & Prisma client
│   │   ├── controllers/     # HTTP route controllers
│   │   ├── services/        # Business logic, rollups, sync deduplication, AI proxy
│   │   ├── routes/          # Express route modules (/api/*)
│   │   ├── middleware/      # JWT auth, rate limiters, validation, error envelope
│   │   ├── validators/      # Zod request schemas
│   │   ├── docs/            # OpenAPI 3.0.3 spec & Swagger UI
│   │   └── app.ts / server.ts
│   ├── prisma/              # 19-table MySQL schema, SQL migrations & seed script
│   ├── tests/               # Jest + Supertest API & security audit suites (11 suites, 60 tests)
│   ├── Dockerfile           # Multi-stage production Node 22 Alpine container
│   └── .env.example
├── docker-compose.yml       # MySQL 8.0 + production WearSync backend stack
└── documentation/           # Architecture, API, DB, Wearable, UI/UX & Deployment manuals
    ├── architecture.md
    ├── api-reference.md
    ├── database.md
    ├── database-setup.md
    ├── wearable-architecture.md
    ├── ui-ux-plan.md
    ├── installation.md
    └── deployment-and-setup.md
```

## Documentation Manuals

- **API Reference:** [`documentation/api-reference.md`](./documentation/api-reference.md)
- **Database Schema & Setup:** [`documentation/database.md`](./documentation/database.md) · [`documentation/database-setup.md`](./documentation/database-setup.md)
- **Wearable Integrations (BLE & Health Connect):** [`documentation/wearable-architecture.md`](./documentation/wearable-architecture.md)
- **Setup, Testing & Deployment:** [`documentation/deployment-and-setup.md`](./documentation/deployment-and-setup.md) · [`documentation/installation.md`](./documentation/installation.md)
- **Architecture & UI/UX Spec:** [`documentation/architecture.md`](./documentation/architecture.md) · [`documentation/ui-ux-plan.md`](./documentation/ui-ux-plan.md)

## Implementation Status

- **Phases 1–25 (Completed):** Architecture, Flutter project & Material 3 design system, onboarding, auth frontend & JWT backend, 19-table MySQL + Prisma ORM, GoRouter + Riverpod shell, Dashboard, Devices, BLE GATT & Health Connect adapters, Activity Tracking, Heart Rate & Sleep modules, Goals & Notifications, server-side Gemini AI Insights proxy, Profile & Settings, Offline Cache & Queueing, OWASP API Audit & OpenAPI, Testing & Bug Fixing, WCAG AA / Responsive UI/UX Polish, Complete Documentation, and Android Release Signing / R8 Hardening + Production Docker/Node Startup Artifacts.
