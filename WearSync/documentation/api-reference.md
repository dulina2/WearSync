# WearSync Companion REST API Reference

Base URL (local development): `http://localhost:4000/api`  
Interactive Swagger UI: `GET /api/docs`  
OpenAPI 3.0.3 JSON Specification: `GET /api/docs.json`

## 1. Conventions, Authentication & Security

- **Authentication**: Protected endpoints require `Authorization: Bearer <accessToken>`.
- **Token Rotation**: Access tokens expire quickly (`JWT_ACCESS_EXPIRES_IN`, default `15m`). Refresh tokens (`7d`) are stored hashed (SHA-256) in `refresh_tokens` and rotated single-use via `POST /api/auth/refresh`.
- **Ownership Enforcement**: Every single-resource query and mutation scopes lookups to `req.user.id` and active non-deleted records (`deletedAt: null`), returning `404` when an owned record does not exist.
- **Provenance & Demo Guardrails**:
  - Manual write endpoints (`POST /api/activity/manual`, `POST /api/activity/workouts`, `POST /api/metrics/heart-rate/manual`, `POST /api/metrics/sleep/manual`) force `dataSource = MANUAL` and `isDemo = false` server-side.
  - Wearable batch ingestion (`POST /api/sync/batch`) rejects `DEMO` provenance payloads and `UNSUPPORTED` devices.
- **Standard Error Envelope**:
  ```json
  {
    "success": false,
    "error": {
      "code": "VALIDATION_ERROR",
      "message": "Human-readable explanation"
    }
  }
  ```
- **Rate Limiting**: Global API limiter plus stricter auth rate limiting on `/api/auth/login`, `/api/auth/register`, and `/api/auth/forgot-password`.

---

## 2. System & Health

| Method | Path | Auth | Description |
|---|---|---|---|
| `GET` | `/api/health` | Public | Returns service readiness status, uptime, and timestamp. |
| `GET` | `/api/docs` | Public | Serves Swagger UI documentation. |
| `GET` | `/api/docs.json` | Public | Serves the OpenAPI `3.0.3` JSON specification. |

---

## 3. Authentication (`/api/auth`)

| Method | Path | Auth | Request / Behavior |
|---|---|---|---|
| `POST` | `/api/auth/register` | Public | Requires `fullName`, `email`, `password` (strong policy), and `privacyConsentAccepted: true`. Optional `dateOfBirth`, `timezone`. Creates user, default profile/settings, `TERMS` + `PRIVACY` consents, and returns `{ user, tokens }`. |
| `POST` | `/api/auth/login` | Public | Verifies bcrypt hash for active (`deletedAt: null`) user and returns `{ user, tokens }`. |
| `POST` | `/api/auth/refresh` | Public | Validates `{ refreshToken }`, revokes prior token, and issues a fresh `{ accessToken, refreshToken }` pair. |
| `POST` | `/api/auth/logout` | Public | Revokes the provided `{ refreshToken }` session. |
| `POST` | `/api/auth/forgot-password` | Public | Issues a short-lived password reset token without revealing account existence. |
| `POST` | `/api/auth/reset-password` | Public | Verifies `{ token, newPassword }` against active users, updates password hash, and revokes all active refresh tokens. |

---

## 4. User Profile, Preferences & Consents (`/api/users`)

All endpoints under `/api/users` require a Bearer token.

| Method | Path | Description |
|---|---|---|
| `GET` | `/api/users/me` | Returns authenticated user profile (`fullName`, `avatarUrl`, `dateOfBirth`, `heightCm`, `weightKg`, `timezone`). |
| `PUT` | `/api/users/me` | Updates profile fields; `avatarUrl` only permits `http:` / `https:` URLs (or `null`). |
| `DELETE` | `/api/users/me` | Soft-deletes the user account (`deletedAt`) and revokes all active refresh tokens. |
| `GET` | `/api/users/settings` | Returns `themeMode` (`SYSTEM` \| `LIGHT` \| `DARK`), `locale`, `distanceUnit` (`KM` \| `MI`), `autoSyncEnabled`. |
| `PUT` | `/api/users/settings` | Upserts user theme, locale, distance unit, or auto-sync preferences. |
| `GET` | `/api/users/consents` | Lists current status for `TERMS`, `PRIVACY`, `HEALTH_DATA`, `AI_PROCESSING`, `BLUETOOTH`. |
| `PUT` | `/api/users/consents` | Appends an audit row granting or revoking a consent type (`{ consentType, granted, policyVersion }`). |

---

## 5. Activity Summaries & Tracking (`/api/activity`)

| Method | Path | Description |
|---|---|---|
| `GET` | `/api/activity/daily` | Query `?date=YYYY-MM-DD`. Returns daily totals (`totalSteps`, `totalDistanceMeters`, `totalActiveMinutes`, `dailyStepGoal`, `primarySource`) and chart series. |
| `GET` | `/api/activity/weekly` | Query `?date=YYYY-MM-DD`. Returns 7-day rolling totals and daily chart points in the user's timezone. |
| `GET` | `/api/activity/monthly` | Query `?date=YYYY-MM-DD`. Returns 30-day rolling activity rollup. |
| `GET` | `/api/activity/history` | Paginated (`page`, `limit`, optional `range`, `dataSource`) activity and workout records. |
| `POST` | `/api/activity/manual` | Logs manual activity (`steps`, `distanceMeters`, `activeMinutes`, optional `caloriesKcal`, `recordedStartAt`, `recordedEndAt`) and recomputes `daily_activity_summaries`. |
| `GET` | `/api/activity/workouts` | Lists paginated user workout logs. |
| `POST` | `/api/activity/workouts` | Logs a manual workout (`workoutType`, `durationMinutes`, `startedAt`, `endedAt`, optional `distanceMeters`, `caloriesKcal`, `avgHeartRate`). |
| `GET` | `/api/activity/:id` | Fetches a single owned activity record (`404` if missing or unowned). |
| `DELETE` | `/api/activity/:id` | Soft-deletes an owned activity record and recomputes affected daily rollups. |

---

## 6. Device Management & Wearable Sync (`/api/devices`, `/api/sync`)

| Method | Path | Description |
|---|---|---|
| `GET` | `/api/devices` | Lists active wearables registered to `req.user.id`. |
| `POST` | `/api/devices` | Registers a wearable (`name`, `manufacturer`, `model`, `hardwareIdentifier`, `protocol`) and records a `PAIRED` connection event. |
| `GET` | `/api/devices/:id` | Returns wearable metadata alongside recent `connections` and `syncLogs`. |
| `PUT` | `/api/devices/:id` | Updates wearable name, status, battery level, or firmware version. |
| `DELETE` | `/api/devices/:id` | Soft-deletes an owned wearable. |
| `POST` | `/api/devices/:id/disconnect` | Marks wearable `DISCONNECTED` and appends a connection event. |
| `POST` | `/api/devices/:id/sync` | Records a device sync run (`UNSUPPORTED` devices return `400`). |
| `POST` | `/api/sync/batch` | Ingests normalized `activityRecords`, `heartRateRecords`, `sleepRecords`, and `workoutRecords` with composite `(userId, dataSource, externalRecordId)` deduplication and atomic daily rollup updates. |
| `GET` | `/api/sync/logs` | Query `?limit=20`. Lists recent `device_sync_logs` scoped to `req.user.id`. |

---

## 7. Heart-Rate & Sleep Metrics (`/api/metrics`)

Every response under `/api/metrics` includes a `disclaimer` emphasizing non-medical, informational tracking only.

| Method | Path | Description |
|---|---|---|
| `GET` | `/api/metrics/heart-rate` | Query `?days=7\|14\|30`. Returns BPM stats (`latestBpm`, `restingAvgBpm`, `avgBpm`, `minBpm`, `maxBpm`), samples, and provenance. |
| `POST` | `/api/metrics/heart-rate/manual` | Logs manual BPM (`25–250`), `measurementContext` (`RESTING` \| `ACTIVE` \| `RECOVERY` \| `UNSPECIFIED`), `measuredAt`. |
| `GET` | `/api/metrics/sleep` | Query `?days=7\|14\|30`. Returns sleep averages, stage durations, and nightly history. |
| `POST` | `/api/metrics/sleep/manual` | Logs manual sleep (`sleepEndAt > sleepStartAt`, optional `deepMinutes`, `lightMinutes`, `remMinutes`, `awakeMinutes`). |

---

## 8. Goals & Notifications (`/api/goals`, `/api/notifications`)

| Method | Path | Description |
|---|---|---|
| `GET` | `/api/goals` | Lists user goals (`STEPS`, `ACTIVE_MINUTES`, `DISTANCE_METERS`, `SLEEP_MINUTES`) with live `currentValue` and `progressRatio` computed from real rollups/sleep logs. |
| `POST` | `/api/goals` | Creates a `DAILY` or `WEEKLY` goal and optionally records a `GOAL_PROGRESS` notification. |
| `PUT` | `/api/goals/:id` | Updates `targetValue`, `period`, or `isActive` on an owned goal. |
| `DELETE` | `/api/goals/:id` | Soft-deletes an owned goal. |
| `GET` | `/api/notifications` | Lists notifications, unread count, and reminder settings. |
| `POST` | `/api/notifications/read-all` | Marks all user notifications as read. |
| `POST` | `/api/notifications/:id/read` | Marks a single owned notification as read. |
| `GET` | `/api/notifications/settings` | Gets reminder toggles and `dailyReminderTime` (`HH:MM`). |
| `PUT` | `/api/notifications/settings` | Updates reminder schedule (`HH:MM`) and alert toggles. |

---

## 9. AI Insights Proxy (`/api/insights`)

All AI calls execute server-side using `@google/genai` (`gemini-4-hydrogen`), require active `AI_PROCESSING` privacy consent (`403` when revoked), and return `503` cleanly when `GEMINI_API_KEY` is unconfigured or upstream is unreachable.

| Method | Path | Description |
|---|---|---|
| `GET` | `/api/insights` | Returns saved `AiInsightRecord` summaries, recent real-metric snapshot, and conversation list. |
| `POST` | `/api/insights/summary` | Generates and persists a `DAILY`, `WEEKLY`, or `TREND` informational summary grounded in user-scoped database records. |
| `POST` | `/api/insights/chat` | Sends a user prompt grounded in recent real activity/sleep metrics and persists `USER` + `ASSISTANT` messages. |
| `GET` | `/api/insights/conversations/:id` | Returns message history for an owned `AiConversation`. |
| `DELETE` | `/api/insights/conversations/:id` | Soft-deletes an owned `AiConversation`. |
