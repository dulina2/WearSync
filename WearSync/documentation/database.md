# Phase 1: MySQL Database Design (19 Normalized Tables)

All timestamps use `DATETIME(3)` stored in **UTC**, paired with the user's IANA timezone (`user_profiles.timezone`, e.g., `America/Los_Angeles`) for accurate local daily summary bucketing. Soft deletion (`deleted_at`) is applied to user-owned entities (`users`, `devices`, `activity_records`, `activity_goals`) to preserve audit integrity during sync conflict resolution.

## Entity Groups & Table Definitions

### 1. Identity, Consent & Preferences
1. **`users`**
   - `id` (CHAR(36) UUID PK), `email` (VARCHAR(255) UNIQUE), `password_hash` (VARCHAR(255)), `is_email_verified` (BOOLEAN), `role` (ENUM `'USER' | 'ADMIN'`), `created_at`, `updated_at`, `deleted_at`.
2. **`user_profiles`**
   - `id` (PK), `user_id` (FK -> `users.id` UNIQUE, ON DELETE CASCADE), `full_name` (VARCHAR(120)), `avatar_url` (VARCHAR(512) NULL), `date_of_birth` (DATE NULL), `height_cm` (DECIMAL(5,2) NULL), `weight_kg` (DECIMAL(5,2) NULL), `timezone` (VARCHAR(64) DEFAULT `'UTC'`), `created_at`, `updated_at`.
3. **`refresh_tokens`**
   - `id` (PK), `user_id` (FK -> `users.id` INDEX), `token_hash` (VARCHAR(255) UNIQUE), `device_info` (VARCHAR(255) NULL), `expires_at` (DATETIME(3)), `revoked_at` (DATETIME(3) NULL), `created_at`.
4. **`privacy_consents`**
   - `id` (PK), `user_id` (FK -> `users.id` INDEX), `consent_type` (ENUM `'TERMS' | 'PRIVACY' | 'HEALTH_DATA' | 'AI_PROCESSING' | 'BLUETOOTH'`), `granted` (BOOLEAN), `policy_version` (VARCHAR(32)), `granted_at`, `revoked_at` (NULL).
5. **`user_settings`**
   - `id` (PK), `user_id` (FK -> `users.id` UNIQUE), `theme_mode` (ENUM `'SYSTEM' | 'LIGHT' | 'DARK'`), `locale` (VARCHAR(16) DEFAULT `'en'`), `distance_unit` (ENUM `'KM' | 'MI'`), `auto_sync_enabled` (BOOLEAN), `updated_at`.

### 2. Wearable Devices & Synchronization
6. **`devices`**
   - `id` (PK), `user_id` (FK -> `users.id` INDEX), `name` (VARCHAR(120)), `manufacturer` (VARCHAR(120)), `model` (VARCHAR(120)), `hardware_identifier` (VARCHAR(128)), `protocol` (ENUM `'BLE' | 'HEALTH_CONNECT' | 'HEALTHKIT' | 'SDK' | 'DEMO'`), `status` (ENUM `'CONNECTED' | 'CONNECTING' | 'DISCONNECTED' | 'PAIRING' | 'SYNCHRONIZING' | 'FAILED' | 'UNSUPPORTED'`), `battery_level` (TINYINT UNSIGNED NULL), `firmware_version` (VARCHAR(64) NULL), `last_synced_at` (DATETIME(3) NULL), `created_at`, `updated_at`, `deleted_at`.
   - Unique index: `(user_id, hardware_identifier, deleted_at)`.
7. **`device_connections`**
   - `id` (PK), `device_id` (FK -> `devices.id` INDEX), `user_id` (FK -> `users.id` INDEX), `event_type` (ENUM `'PAIRED' | 'CONNECTED' | 'DISCONNECTED' | 'RECONNECTED' | 'FAILED'`), `error_code` (VARCHAR(64) NULL), `error_message` (VARCHAR(255) NULL), `occurred_at` (DATETIME(3) INDEX).
8. **`device_sync_logs`**
   - `id` (PK), `device_id` (FK -> `devices.id` INDEX), `user_id` (FK -> `users.id` INDEX), `data_source` (ENUM `'BLE_GATT' | 'HEALTH_CONNECT' | 'HEALTHKIT' | 'MANUAL' | 'DEMO'`), `status` (ENUM `'STARTED' | 'SUCCESS' | 'PARTIAL' | 'FAILED'`), `records_synced` (INT UNSIGNED DEFAULT 0), `error_detail` (TEXT NULL), `started_at`, `completed_at` (NULL).

### 3. Activity, Goals & Health Telemetry
9. **`activity_records`**
   - `id` (PK), `user_id` (FK -> `users.id`), `device_id` (FK -> `devices.id` NULL), `external_record_id` (VARCHAR(191) NULL), `data_source` (ENUM `'BLE_GATT' | 'HEALTH_CONNECT' | 'HEALTHKIT' | 'MANUAL' | 'DEMO'`), `steps` (INT UNSIGNED DEFAULT 0), `distance_meters` (DECIMAL(10,2) DEFAULT 0), `active_minutes` (INT UNSIGNED DEFAULT 0), `calories_kcal` (DECIMAL(8,2) NULL), `recorded_start_at` (DATETIME(3)), `recorded_end_at` (DATETIME(3)), `is_demo` (BOOLEAN DEFAULT FALSE), `created_at`, `updated_at`, `deleted_at`.
   - Deduplication index: `UNIQUE(user_id, data_source, external_record_id)` + Query index `(user_id, recorded_start_at)`.
10. **`daily_activity_summaries`**
    - `id` (PK), `user_id` (FK -> `users.id`), `summary_date` (DATE), `total_steps` (INT UNSIGNED), `total_distance_meters` (DECIMAL(10,2)), `total_active_minutes` (INT UNSIGNED), `total_calories_kcal` (DECIMAL(8,2) NULL), `primary_source` (VARCHAR(32)), `last_aggregated_at` (DATETIME(3)).
    - Unique constraint: `UNIQUE(user_id, summary_date)`.
11. **`heart_rate_records`**
    - `id` (PK), `user_id` (FK -> `users.id`), `device_id` (FK -> `devices.id` NULL), `external_record_id` (VARCHAR(191) NULL), `bpm` (SMALLINT UNSIGNED), `measurement_context` (ENUM `'RESTING' | 'ACTIVE' | 'RECOVERY' | 'UNSPECIFIED'`), `data_source` (ENUM), `is_demo` (BOOLEAN DEFAULT FALSE), `measured_at` (DATETIME(3) INDEX), `created_at`.
    - Index: `(user_id, measured_at)`.
12. **`sleep_records`**
    - `id` (PK), `user_id` (FK -> `users.id`), `device_id` (FK -> `devices.id` NULL), `external_record_id` (VARCHAR(191) NULL), `sleep_start_at` (DATETIME(3)), `sleep_end_at` (DATETIME(3)), `duration_minutes` (INT UNSIGNED), `deep_minutes` (INT UNSIGNED NULL), `light_minutes` (INT UNSIGNED NULL), `rem_minutes` (INT UNSIGNED NULL), `awake_minutes` (INT UNSIGNED NULL), `data_source` (ENUM), `is_demo` (BOOLEAN DEFAULT FALSE), `created_at`.
    - Index: `(user_id, sleep_start_at)`.
13. **`workout_records`**
    - `id` (PK), `user_id` (FK -> `users.id`), `device_id` (FK -> `devices.id` NULL), `external_record_id` (VARCHAR(191) NULL), `workout_type` (VARCHAR(64)), `duration_minutes` (INT UNSIGNED), `distance_meters` (DECIMAL(10,2) NULL), `calories_kcal` (DECIMAL(8,2) NULL), `avg_heart_rate` (SMALLINT UNSIGNED NULL), `data_source` (ENUM), `is_demo` (BOOLEAN DEFAULT FALSE), `started_at`, `ended_at`, `created_at`.
14. **`activity_goals`**
    - `id` (PK), `user_id` (FK -> `users.id` INDEX), `goal_type` (ENUM `'STEPS' | 'ACTIVE_MINUTES' | 'DISTANCE_METERS' | 'SLEEP_MINUTES'`), `target_value` (INT UNSIGNED), `period` (ENUM `'DAILY' | 'WEEKLY'`), `is_active` (BOOLEAN DEFAULT TRUE), `starts_at` (DATE), `ends_at` (DATE NULL), `created_at`, `updated_at`, `deleted_at`.

### 4. Notifications
15. **`notifications`**
    - `id` (PK), `user_id` (FK -> `users.id` INDEX), `category` (ENUM `'GOAL_PROGRESS' | 'GOAL_COMPLETED' | 'DEVICE_SYNC' | 'DEVICE_CONNECTION' | 'WEEKLY_SUMMARY' | 'REMINDER'`), `title` (VARCHAR(160)), `body` (TEXT), `is_read` (BOOLEAN DEFAULT FALSE), `scheduled_for` (DATETIME(3) NULL), `sent_at` (DATETIME(3) NULL), `created_at`.
16. **`notification_settings`**
    - `id` (PK), `user_id` (FK -> `users.id` UNIQUE), `daily_reminders_enabled` (BOOLEAN), `daily_reminder_time` (CHAR(5) DEFAULT `'19:00'`), `goal_alerts_enabled` (BOOLEAN), `sync_alerts_enabled` (BOOLEAN), `weekly_summary_enabled` (BOOLEAN), `updated_at`.

### 5. AI Insights & Conversations
17. **`ai_insight_records`**
    - `id` (PK), `user_id` (FK -> `users.id` INDEX), `period_type` (ENUM `'DAILY' | 'WEEKLY' | 'TREND'`), `period_start` (DATE), `period_end` (DATE), `summary_text` (TEXT), `highlights_json` (JSON), `disclaimer_text` (VARCHAR(512)), `model_name` (VARCHAR(64)), `generated_at` (DATETIME(3)).
18. **`ai_conversations`**
    - `id` (PK), `user_id` (FK -> `users.id` INDEX), `title` (VARCHAR(160)), `created_at`, `updated_at`, `deleted_at`.
19. **`ai_messages`**
    - `id` (PK), `conversation_id` (FK -> `ai_conversations.id` INDEX, ON DELETE CASCADE), `user_id` (FK -> `users.id` INDEX), `role` (ENUM `'USER' | 'ASSISTANT'`), `content` (TEXT), `is_fallback` (BOOLEAN DEFAULT FALSE), `created_at`.
