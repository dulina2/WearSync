# Environment Setup & Verification Instructions

> **Environment Note:** Node.js and npm run directly inside cloud/container environments, while **Flutter SDK, Dart SDK, Android Studio, Xcode, and MySQL Server** are installed on your local workstation for mobile builds, `flutter test`, and local database runs.

## 1. Local Prerequisites Verification Commands

Run these commands on your development machine to verify toolchain readiness:

```bash
# 1. Verify Flutter & Dart SDKs
flutter --version
dart --version
flutter doctor -v

# 2. Verify Node.js & npm (Express TypeScript backend)
node -v
npm -v

# 3. Verify MySQL Server
mysql --version
```

## 2. Quick Start Commands

### Backend (`WearSync/backend`)
```bash
cd WearSync/backend
cp .env.example .env
npm install
npm run prisma:generate
npm run prisma:migrate
npm run prisma:seed
npm run dev
```

### Mobile (`WearSync/mobile`)
```bash
cd WearSync/mobile
cp .env.example .env
flutter pub get
flutter analyze
flutter test
flutter run
```

## 3. Documentation Index

- [architecture.md](./architecture.md) — System architecture, modular data layers, and security boundaries
- [api-reference.md](./api-reference.md) — Complete REST API specification, auth/ownership rules, and OpenAPI links
- [database.md](./database.md) — 19-table normalized MySQL schema & timezone/soft-delete conventions
- [database-setup.md](./database-setup.md) — MySQL database creation, Prisma migrations, and seeding
- [wearable-architecture.md](./wearable-architecture.md) — `WearableDataProvider` adapters (BLE GATT, Health Connect, HealthKit) & deduplication
- [ui-ux-plan.md](./ui-ux-plan.md) — Material 3 Light/Dark design tokens, accessibility contrast, and adaptive layouts
- [deployment-and-setup.md](./deployment-and-setup.md) — Testing suite guide, offline queue mechanics, and production deployment checklist
