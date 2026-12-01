# WearSync Setup, Testing & Deployment Manual

This manual covers local development setup, database initialization, offline synchronization behavior, automated testing, and production build steps for both the **Node.js + Express + Prisma + MySQL** backend and the **Flutter (Material 3)** mobile app.

---

## 1. Prerequisites

Install these tools on your local workstation:
- **Node.js** `>= 20` (tested on `v22`) and **npm**
- **MySQL** `8.0+`
- **Flutter SDK** `>= 3.24` / **Dart SDK** `>= 3.5`
- **Android Studio / Android SDK** (`minSdk = 26`, `compileSdk = 35`) for Android Health Connect & BLE testing on physical hardware

---

## 2. Backend Setup (`WearSync/backend`)

### 2.1 Configure Environment Variables
Copy `.env.example` to `.env` inside `WearSync/backend/` and fill in your local values (never commit `.env`):

```env
PORT=4000
NODE_ENV=development
DATABASE_URL="mysql://wearsync_user:strong_password@localhost:3306/wearsync_db"
JWT_ACCESS_SECRET="replace-with-64-char-random-secret"
JWT_REFRESH_SECRET="replace-with-different-64-char-random-secret"
JWT_ACCESS_EXPIRES_IN="15m"
JWT_REFRESH_EXPIRES_IN="7d"
CORS_ORIGIN="http://localhost:3000"
GEMINI_API_KEY="your-server-side-gemini-api-key"
```

### 2.2 Install, Migrate & Seed MySQL
```bash
cd WearSync/backend
npm install
npm run prisma:validate
npm run prisma:generate
npm run prisma:migrate
npm run prisma:seed
```

For full MySQL user/database creation SQL and migration notes, see [database-setup.md](./database-setup.md) and [database.md](./database.md).

### 2.3 Run Backend Development Server
```bash
npm run dev
```
Verify API health and OpenAPI documentation:
- Health check: `http://localhost:4000/api/health`
- Swagger UI: `http://localhost:4000/api/docs`

### 2.4 Backend Verification & Tests
```bash
npm run lint    # TypeScript typecheck (tsc --noEmit)
npm run build   # Compiles dist/server.js
npm test        # Runs Jest + Supertest integration suite (11 suites, 60 tests)
```

---

## 3. Mobile Setup (`WearSync/mobile`)

### 3.1 Configure Mobile Environment
Copy `WearSync/mobile/.env.example` to `WearSync/mobile/.env`:

```env
APP_ENV=development
API_BASE_URL=http://10.0.2.2:4000/api
ENABLE_DEMO_PREVIEW=true
```

- Android Emulator uses `10.0.2.2` to reach host `localhost:4000`.
- iOS Simulator uses `http://127.0.0.1:4000/api`.
- Physical devices should point `API_BASE_URL` to your LAN IP or HTTPS backend domain.
- Never place `GEMINI_API_KEY` or private backend credentials in mobile `.env`; all AI requests route through `/api/insights/*`.

### 3.2 Install Dependencies & Run App
```bash
cd WearSync/mobile
flutter pub get
flutter run
```

### 3.3 Mobile Static Analysis & Tests
```bash
cd WearSync/mobile
flutter analyze
flutter test
```

The mobile test suite covers:
- Environment parsing, Dio error mapping, validators, theme persistence, and connectivity fallback
- Onboarding & GoRouter navigation (phone `NavigationBar` + tablet `NavigationRail`)
- Auth screens, token refresh/hydration, and password reset
- Dashboard summaries, offline fallback cache, and Demo Data preview isolation
- BLE GATT parsers, Health Connect adapter/permissions, and `WearableDeduplicator` + `OfflineSyncQueue`
- Activity tracking/detail, Heart-Rate & Sleep screens, Goals & Notifications, AI Insights & Chat, Profile/Settings, and WCAG AA contrast / reduced-motion checks

---

## 4. Offline Cache & Queued Sync Behavior

1. **Read Fallback**: Dashboard summaries, Heart-Rate/Sleep trends, Activity History (first unfiltered page), Devices, Goals, and AI Insights persist snapshots via `OfflineCacheStore` (`SharedPreferences`) and surface explicit `WearSyncOfflineBanner` indicators when offline.
2. **Write Queueing**: When transient network/5xx errors occur during wearable batch syncs or manual activity, workout, heart-rate, or sleep submissions, `OfflineSyncQueue` persists operations in FIFO order (`wearsync_offline_sync_queue_v1`).
3. **Auto-Flush on Reconnect**: `offlineSyncCoordinatorProvider` monitors `connectivityStreamProvider` and flushes pending items automatically when connectivity returns, marking `WearableDeduplicator` keys on success and dropping permanent `400`/`422` validation payloads to avoid retry loops.

---

## 5. Production Deployment Checklist

1. Set `NODE_ENV=production` and configure distinct, high-entropy `JWT_ACCESS_SECRET` and `JWT_REFRESH_SECRET` values.
2. Set `CORS_ORIGIN` to a comma-separated allowlist of exact client origins (never leave blank in production unless cross-origin browser requests are intentionally disabled).
3. Run database migrations cleanly on target MySQL:
   ```bash
   npx prisma migrate deploy
   ```
4. Build and start the backend:
   ```bash
   npm run build
   npm start
   ```
5. Build signed mobile binaries using `APP_ENV=production` and an HTTPS `API_BASE_URL` (see Section 6 and Section 7 below).

---

## 6. Android Release Build, Signing & Hardening

### 6.1 Generate Upload Keystore & Configure `key.properties`
Create an upload keystore outside git tracking (e.g. `WearSync/mobile/keystore/wearsync-release.jks`):

```bash
mkdir -p WearSync/mobile/keystore
keytool -genkey -v \
  -keystore WearSync/mobile/keystore/wearsync-release.jks \
  -alias wearsync-release \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

Copy `WearSync/mobile/android/key.properties.example` to `WearSync/mobile/android/key.properties` (both `*.jks` and `key.properties` are git-ignored) and fill in your passwords:

```properties
storePassword=your_keystore_password
keyPassword=your_key_password
keyAlias=wearsync-release
storeFile=../keystore/wearsync-release.jks
```

### 6.2 Security & ProGuard/R8 Hardening
`WearSync/mobile/android/` is configured with:
- `android:allowBackup="false"` in `AndroidManifest.xml` to prevent ADB/cloud backup extraction of local data.
- `android:networkSecurityConfig="@xml/network_security_config"` enforcing HTTPS in production while permitting cleartext HTTP only to `10.0.2.2`, `localhost`, and `127.0.0.1` for local emulator testing.
- `isMinifyEnabled = true` and `isShrinkResources = true` in `app/build.gradle.kts` with `app/proguard-rules.pro` keeping rules for Flutter embedding, `androidx.health.connect.client`, `flutter_secure_storage`/Tink, `flutter_local_notifications`/Gson, and `flutter_blue_plus`.

### 6.3 Build Signed Release AAB & Split APKs
Ensure `WearSync/mobile/.env` uses `APP_ENV=production`, `ENABLE_DEMO_PREVIEW=false`, and your HTTPS API URL, then run:

```bash
cd WearSync/mobile
flutter analyze
flutter test
flutter build appbundle --release
# Optional split APKs for direct sideload verification:
flutter build apk --release --split-per-abi
```

Output artifacts:
- Play Store bundle: `build/app/outputs/bundle/release/app-release.aab`
- Split APKs: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`

---

## 7. Docker Compose & Production Node.js Startup

### 7.1 Configure Environment Files
1. Copy `WearSync/.env.example` to `WearSync/.env` and set `MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`, and `MYSQL_ROOT_PASSWORD`.
2. Copy `WearSync/backend/.env.example` to `WearSync/backend/.env` and set production `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `CORS_ORIGIN`, and `GEMINI_API_KEY`.

### 7.2 Start MySQL + Backend Stack with Docker Compose
```bash
cd WearSync
docker compose up -d --build
```

The `wearsync-backend` container uses a multi-stage `node:22-alpine` image (`backend/Dockerfile`), runs as the non-root `node` user, applies `prisma migrate deploy` automatically once `mysql` passes its healthcheck, exposes port `4000`, and monitors `http://127.0.0.1:4000/api/health`.

Verify container status and API health:
```bash
docker compose ps
curl http://localhost:4000/api/health
```

To seed initial sample catalog/demo data inside the running container:
```bash
docker compose exec backend npx tsx prisma/seed.ts
```

