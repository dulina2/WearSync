# Phase 1: System Architecture & Technical Stack

## 1. Architectural Overview

WearSync uses a **decoupled client-server architecture** with a feature-first Flutter mobile client, an Express.js REST API server written in TypeScript, a normalized MySQL relational database managed via Prisma ORM, and pluggable integration adapters on both the client (hardware/OS health stores) and server (AI service).

```text
+-----------------------------------------------------------------------+
|                     FLUTTER MOBILE CLIENT (Dart)                      |
|  Material 3 UI  |  Riverpod State  |  GoRouter  |  Offline Sync Queue |
+--------+-----------------+------------------+-------------------------+
         |                 |                  |
         v                 v                  v
  [BLE Adapter]   [Health Connect /     [Dio HTTP Client]
  (GATT Services)  HealthKit Adapter]   (JWT + Refresh Interceptor)
         |                 |                  |
         +--------+--------+                  |
                  |                           | HTTPS / REST JSON
                  v                           v
        (Wearable Hardware /        +-----------------------------------+
         OS Health Store)           |   EXPRESS.JS + TYPESCRIPT API     |
                                    |  Helmet | CORS | Rate Limit | Zod |
                                    +--------+-----------------+--------+
                                             |                 |
                                             v                 v
                                     [Prisma ORM]       [AI Service Proxy]
                                             |          (Server-Side Key)
                                             v                 |
                                      [MySQL Database]         v
                                      (19 Tables)       (Gemini API)
```

## 2. Technical Stack Selection

### Mobile Application (Flutter & Dart)
| Layer | Technology | Rationale |
| :--- | :--- | :--- |
| Framework | Flutter + Dart (Material 3) | Single codebase for Android and iOS with native-compiled performance and full Material 3 theming. |
| State Management | `flutter_riverpod` | Compile-safe dependency injection, testable async providers, and clean separation from widgets. |
| Navigation | `go_router` | Declarative deep-linking, auth-guarded redirects, and stateful `StatefulShellRoute` bottom tabs. |
| Networking | `dio` | Interceptors for automatic Bearer JWT attachment, 401 refresh-token rotation, and structured error mapping. |
| Models & Serialization | `freezed` + `json_serializable` | Immutable data models, value equality, and type-safe JSON parsing. |
| Storage | `flutter_secure_storage` + `shared_preferences` | Hardware-backed Keystore/Keychain for JWT/refresh tokens; lightweight prefs for theme/locale/onboarding. |
| Health & BLE | `flutter_blue_plus`, `health` (Health Connect / HealthKit) | Standard cross-platform plugins for supported BLE GATT profiles and OS health stores. |
| Charts & Media | `fl_chart`, `cached_network_image` | Interactive line/bar activity charts and cached profile avatars. |
| System & Feedback | `flutter_local_notifications`, `permission_handler`, `connectivity_plus` | Goal/sync notifications, runtime permission checks with rationale dialogs, and offline detection. |

### Backend API (Node.js & TypeScript)
| Layer | Technology | Rationale |
| :--- | :--- | :--- |
| Runtime & Web | Node.js + Express.js + TypeScript | Strictly typed REST controllers, middleware pipeline, and modular integration services. |
| Database & ORM | MySQL + Prisma ORM | Relational integrity for time-series health/activity records, parameterized queries, and declarative migrations. |
| Auth & Security | `jsonwebtoken`, `bcrypt`, `helmet`, `cors`, `express-rate-limit` | Short-lived access JWTs, rotated refresh tokens stored hashed in DB, salted password hashing, and HTTP hardening. |
| Validation | `zod` | Schema validation for all request bodies, query params, and environment variables. |
| Real-time & Docs | `socket.io`, Swagger / OpenAPI | Optional live sync status events and self-documented REST endpoints. |
| AI Integration | `@google/genai` (server-side only) | Informational activity summaries and wellness chat; API keys remain strictly on the backend. |

## 3. Wearable Data Provenance & Honesty Rules

WearSync strictly separates and tags the origin (`data_source`) of every record so demonstration or manual entries are never mistaken for live sensor telemetry:

1. **Bluetooth Low Energy (`BLE_GATT`)**: Direct connection only to devices exposing standard or supported GATT characteristics (e.g., Heart Rate Service `0x180D`, Battery Service `0x180F`, Device Information `0x180A`). Unsupported devices are marked `UNSUPPORTED`.
2. **Android Health Connect (`HEALTH_CONNECT`)**: Reads/writes authorized records on Android 9+ devices with user-granted granular permissions.
3. **Apple HealthKit (`HEALTHKIT`)**: Reads authorized records on iOS devices where HealthKit entitlements are configured.
4. **Manufacturer SDK (`MANUFACTURER_SDK`)**: Reserved extension interface for future vendor SDKs (not active until explicitly integrated).
5. **Manual Entry (`MANUAL`)**: User-entered steps, workouts, or activity logs saved with explicit `MANUAL` provenance.
6. **Demonstration Data (`DEMO`)**: Clearly badged in the UI whenever previewing sample dashboards before pairing a physical wearable.

## 4. Module Boundaries & Security Rules

- **Server-Side Ownership Enforcement**: Every protected route derives `userId` exclusively from the verified JWT access token (`req.user.id`), never from request body or URL params.
- **No Medical Claims**: Heart-rate, sleep, and AI insights modules include informational disclaimers and never output medical diagnoses, prescriptions, or guaranteed health outcomes.
- **Offline Resilience**: Local mobile cache stores recent dashboard summaries and queues offline manual/wearable sync payloads until connectivity returns.
