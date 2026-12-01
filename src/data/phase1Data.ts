export interface StackItem {
  layer: string;
  technology: string;
  purpose: string;
  target: 'Flutter Mobile' | 'Express Backend' | 'Database & AI';
}

export interface TableColumn {
  name: string;
  type: string;
  constraint: string;
}

export interface SchemaTable {
  name: string;
  domain: 'Identity' | 'Devices' | 'Activity & Health' | 'Notifications' | 'AI Insights';
  purpose: string;
  indexes: string[];
  columns: TableColumn[];
}

export interface ColorToken {
  name: string;
  light: string;
  dark: string;
  usage: string;
}

export interface PhaseItem {
  phase: number;
  title: string;
  scope: string;
  status: 'completed' | 'queued';
}

export const TECH_STACK: StackItem[] = [
  {
    layer: 'UI Framework',
    technology: 'Flutter + Dart (Material 3)',
    purpose: 'Cross-platform Android/iOS mobile app with custom theme tokens and responsive layouts',
    target: 'Flutter Mobile',
  },
  {
    layer: 'State Management',
    technology: 'flutter_riverpod',
    purpose: 'Compile-safe reactive providers separating presentation from repositories',
    target: 'Flutter Mobile',
  },
  {
    layer: 'Navigation',
    technology: 'go_router',
    purpose: 'Auth-guarded routes, deep linking, and 5-tab StatefulShellRoute navigation',
    target: 'Flutter Mobile',
  },
  {
    layer: 'HTTP & Auth Refresh',
    technology: 'dio + flutter_secure_storage',
    purpose: 'Bearer JWT injection, 401 refresh-token rotation, and Keystore/Keychain storage',
    target: 'Flutter Mobile',
  },
  {
    layer: 'Wearable & Health Stores',
    technology: 'flutter_blue_plus + health',
    purpose: 'Supported BLE GATT profiles, Android Health Connect, and Apple HealthKit adapters',
    target: 'Flutter Mobile',
  },
  {
    layer: 'Charts & Offline',
    technology: 'fl_chart + shared_preferences + connectivity_plus',
    purpose: 'Interactive daily/weekly charts, cached dashboard state, and sync queue awareness',
    target: 'Flutter Mobile',
  },
  {
    layer: 'REST API Server',
    technology: 'Node.js + Express.js + TypeScript',
    purpose: 'Layered routes, controllers, services, middleware, and OpenAPI docs',
    target: 'Express Backend',
  },
  {
    layer: 'Security & Validation',
    technology: 'jsonwebtoken + bcrypt + zod + helmet + rate-limit',
    purpose: 'Salted password hashing, schema validation, CORS, and abuse protection',
    target: 'Express Backend',
  },
  {
    layer: 'Relational Storage',
    technology: 'MySQL + Prisma ORM',
    purpose: '19 normalized tables with UTC timestamps, deduplication keys, and soft deletion',
    target: 'Database & AI',
  },
  {
    layer: 'Informational AI',
    technology: '@google/genai (Server-Side Proxy)',
    purpose: 'Authorized weekly summaries and Q&A chat without exposing API keys to mobile',
    target: 'Database & AI',
  },
];

export const DATA_PROVENANCE_TYPES = [
  {
    code: 'BLE_GATT',
    label: 'Bluetooth Low Energy',
    detail: 'Direct GATT characteristics (Heart Rate 0x180D, Battery 0x180F, Device Info 0x180A) on compatible hardware only.',
  },
  {
    code: 'HEALTH_CONNECT',
    label: 'Android Health Connect',
    detail: 'Authorized steps, sleep, heart rate, and workout records synced with user-revokable Android permissions.',
  },
  {
    code: 'HEALTHKIT',
    label: 'Apple HealthKit',
    detail: 'Authorized iOS health records read only after explicit HealthKit entitlement and user consent.',
  },
  {
    code: 'MANUAL',
    label: 'Manual Entry',
    detail: 'User-submitted activities and workouts logged offline or online and tagged as manual provenance.',
  },
  {
    code: 'DEMO',
    label: 'Demonstration Data',
    detail: 'Sample preview figures clearly labeled in the UI; never stored or presented as real sensor measurements.',
  },
];

export const SCHEMA_TABLES: SchemaTable[] = [
  {
    name: 'users',
    domain: 'Identity',
    purpose: 'Core account credentials, verification state, and soft deletion timestamp.',
    indexes: ['UNIQUE(email)', 'INDEX(deleted_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'email', type: 'VARCHAR(255)', constraint: 'UNIQUE NOT NULL' },
      { name: 'password_hash', type: 'VARCHAR(255)', constraint: 'NOT NULL' },
      { name: 'is_email_verified', type: 'BOOLEAN', constraint: 'DEFAULT FALSE' },
      { name: 'role', type: "ENUM('USER','ADMIN')", constraint: "DEFAULT 'USER'" },
      { name: 'deleted_at', type: 'DATETIME(3)', constraint: 'NULL' },
    ],
  },
  {
    name: 'user_profiles',
    domain: 'Identity',
    purpose: 'Display name, avatar URL, optional date of birth, and IANA timezone for local day rollups.',
    indexes: ['UNIQUE(user_id)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id UNIQUE' },
      { name: 'full_name', type: 'VARCHAR(120)', constraint: 'NOT NULL' },
      { name: 'avatar_url', type: 'VARCHAR(512)', constraint: 'NULL' },
      { name: 'date_of_birth', type: 'DATE', constraint: 'NULL' },
      { name: 'timezone', type: 'VARCHAR(64)', constraint: "DEFAULT 'UTC'" },
    ],
  },
  {
    name: 'refresh_tokens',
    domain: 'Identity',
    purpose: 'Hashed refresh tokens enabling secure session rotation and revocation.',
    indexes: ['UNIQUE(token_hash)', 'INDEX(user_id)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'token_hash', type: 'VARCHAR(255)', constraint: 'UNIQUE NOT NULL' },
      { name: 'expires_at', type: 'DATETIME(3)', constraint: 'NOT NULL' },
      { name: 'revoked_at', type: 'DATETIME(3)', constraint: 'NULL' },
    ],
  },
  {
    name: 'privacy_consents',
    domain: 'Identity',
    purpose: 'Auditable record of user grants and revocations for health data, BLE, and AI summaries.',
    indexes: ['INDEX(user_id, consent_type)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'consent_type', type: 'ENUM', constraint: 'TERMS | PRIVACY | HEALTH_DATA | AI | BLE' },
      { name: 'granted', type: 'BOOLEAN', constraint: 'NOT NULL' },
      { name: 'policy_version', type: 'VARCHAR(32)', constraint: 'NOT NULL' },
      { name: 'revoked_at', type: 'DATETIME(3)', constraint: 'NULL' },
    ],
  },
  {
    name: 'user_settings',
    domain: 'Identity',
    purpose: 'Theme mode, locale, distance units, and auto-sync preferences.',
    indexes: ['UNIQUE(user_id)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id UNIQUE' },
      { name: 'theme_mode', type: 'ENUM', constraint: 'SYSTEM | LIGHT | DARK' },
      { name: 'distance_unit', type: 'ENUM', constraint: 'KM | MI' },
      { name: 'auto_sync_enabled', type: 'BOOLEAN', constraint: 'DEFAULT TRUE' },
    ],
  },
  {
    name: 'devices',
    domain: 'Devices',
    purpose: 'Registered wearable hardware metadata, connection protocol, battery, and sync timestamp.',
    indexes: ['UNIQUE(user_id, hardware_identifier, deleted_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'name', type: 'VARCHAR(120)', constraint: 'NOT NULL' },
      { name: 'manufacturer', type: 'VARCHAR(120)', constraint: 'NOT NULL' },
      { name: 'protocol', type: 'ENUM', constraint: 'BLE | HEALTH_CONNECT | HEALTHKIT | SDK | DEMO' },
      { name: 'status', type: 'ENUM', constraint: 'CONNECTED | DISCONNECTED | FAILED | UNSUPPORTED' },
      { name: 'battery_level', type: 'TINYINT', constraint: 'NULL' },
      { name: 'last_synced_at', type: 'DATETIME(3)', constraint: 'NULL' },
    ],
  },
  {
    name: 'device_connections',
    domain: 'Devices',
    purpose: 'Connection lifecycle events and troubleshooting error codes.',
    indexes: ['INDEX(device_id, occurred_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'device_id', type: 'CHAR(36)', constraint: 'FK -> devices.id' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'event_type', type: 'ENUM', constraint: 'PAIRED | CONNECTED | DISCONNECTED | FAILED' },
      { name: 'error_code', type: 'VARCHAR(64)', constraint: 'NULL' },
      { name: 'occurred_at', type: 'DATETIME(3)', constraint: 'NOT NULL' },
    ],
  },
  {
    name: 'device_sync_logs',
    domain: 'Devices',
    purpose: 'Audit trail for every synchronization batch including synced record counts and failure reasons.',
    indexes: ['INDEX(device_id, started_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'device_id', type: 'CHAR(36)', constraint: 'FK -> devices.id' },
      { name: 'data_source', type: 'ENUM', constraint: 'BLE_GATT | HEALTH_CONNECT | HEALTHKIT | MANUAL' },
      { name: 'status', type: 'ENUM', constraint: 'STARTED | SUCCESS | PARTIAL | FAILED' },
      { name: 'records_synced', type: 'INT', constraint: 'DEFAULT 0' },
      { name: 'completed_at', type: 'DATETIME(3)', constraint: 'NULL' },
    ],
  },
  {
    name: 'activity_records',
    domain: 'Activity & Health',
    purpose: 'Granular steps, distance, active minutes, and calories with external ID deduplication.',
    indexes: ['UNIQUE(user_id, data_source, external_record_id)', 'INDEX(user_id, recorded_start_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'device_id', type: 'CHAR(36)', constraint: 'FK -> devices.id NULL' },
      { name: 'external_record_id', type: 'VARCHAR(191)', constraint: 'NULL' },
      { name: 'data_source', type: 'ENUM', constraint: 'BLE_GATT | HEALTH_CONNECT | HEALTHKIT | MANUAL | DEMO' },
      { name: 'steps', type: 'INT', constraint: 'DEFAULT 0' },
      { name: 'distance_meters', type: 'DECIMAL(10,2)', constraint: 'DEFAULT 0' },
      { name: 'active_minutes', type: 'INT', constraint: 'DEFAULT 0' },
      { name: 'is_demo', type: 'BOOLEAN', constraint: 'DEFAULT FALSE' },
    ],
  },
  {
    name: 'daily_activity_summaries',
    domain: 'Activity & Health',
    purpose: 'Pre-aggregated local-date totals for fast dashboard and weekly/monthly chart rendering.',
    indexes: ['UNIQUE(user_id, summary_date)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'summary_date', type: 'DATE', constraint: 'NOT NULL' },
      { name: 'total_steps', type: 'INT', constraint: 'DEFAULT 0' },
      { name: 'total_distance_meters', type: 'DECIMAL(10,2)', constraint: 'DEFAULT 0' },
      { name: 'total_active_minutes', type: 'INT', constraint: 'DEFAULT 0' },
      { name: 'primary_source', type: 'VARCHAR(32)', constraint: 'NOT NULL' },
    ],
  },
  {
    name: 'heart_rate_records',
    domain: 'Activity & Health',
    purpose: 'Authorized BPM measurements with context, timestamp, and provenance source.',
    indexes: ['INDEX(user_id, measured_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'bpm', type: 'SMALLINT', constraint: 'NOT NULL' },
      { name: 'measurement_context', type: 'ENUM', constraint: 'RESTING | ACTIVE | RECOVERY | UNSPECIFIED' },
      { name: 'data_source', type: 'ENUM', constraint: 'NOT NULL' },
      { name: 'measured_at', type: 'DATETIME(3)', constraint: 'NOT NULL' },
    ],
  },
  {
    name: 'sleep_records',
    domain: 'Activity & Health',
    purpose: 'Sleep intervals and stage durations when provided by a supported platform/wearable.',
    indexes: ['INDEX(user_id, sleep_start_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'sleep_start_at', type: 'DATETIME(3)', constraint: 'NOT NULL' },
      { name: 'sleep_end_at', type: 'DATETIME(3)', constraint: 'NOT NULL' },
      { name: 'duration_minutes', type: 'INT', constraint: 'NOT NULL' },
      { name: 'data_source', type: 'ENUM', constraint: 'NOT NULL' },
    ],
  },
  {
    name: 'workout_records',
    domain: 'Activity & Health',
    purpose: 'Individual workout sessions with type, duration, distance, calories, and average BPM.',
    indexes: ['INDEX(user_id, started_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'workout_type', type: 'VARCHAR(64)', constraint: 'NOT NULL' },
      { name: 'duration_minutes', type: 'INT', constraint: 'NOT NULL' },
      { name: 'avg_heart_rate', type: 'SMALLINT', constraint: 'NULL' },
      { name: 'data_source', type: 'ENUM', constraint: 'NOT NULL' },
    ],
  },
  {
    name: 'activity_goals',
    domain: 'Activity & Health',
    purpose: 'User-defined daily or weekly targets for steps, active minutes, distance, or sleep.',
    indexes: ['INDEX(user_id, is_active)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'goal_type', type: 'ENUM', constraint: 'STEPS | ACTIVE_MINUTES | DISTANCE_METERS | SLEEP_MINUTES' },
      { name: 'target_value', type: 'INT', constraint: 'NOT NULL' },
      { name: 'period', type: 'ENUM', constraint: 'DAILY | WEEKLY' },
      { name: 'is_active', type: 'BOOLEAN', constraint: 'DEFAULT TRUE' },
    ],
  },
  {
    name: 'notifications',
    domain: 'Notifications',
    purpose: 'In-app notification history for goal progress, sync alerts, and reminders.',
    indexes: ['INDEX(user_id, is_read, created_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'category', type: 'ENUM', constraint: 'GOAL_PROGRESS | GOAL_COMPLETED | DEVICE_SYNC | REMINDER' },
      { name: 'title', type: 'VARCHAR(160)', constraint: 'NOT NULL' },
      { name: 'is_read', type: 'BOOLEAN', constraint: 'DEFAULT FALSE' },
      { name: 'created_at', type: 'DATETIME(3)', constraint: 'NOT NULL' },
    ],
  },
  {
    name: 'notification_settings',
    domain: 'Notifications',
    purpose: 'Per-category notification opt-ins and preferred daily reminder schedule.',
    indexes: ['UNIQUE(user_id)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id UNIQUE' },
      { name: 'daily_reminders_enabled', type: 'BOOLEAN', constraint: 'DEFAULT TRUE' },
      { name: 'daily_reminder_time', type: 'CHAR(5)', constraint: "DEFAULT '19:00'" },
      { name: 'goal_alerts_enabled', type: 'BOOLEAN', constraint: 'DEFAULT TRUE' },
      { name: 'sync_alerts_enabled', type: 'BOOLEAN', constraint: 'DEFAULT TRUE' },
    ],
  },
  {
    name: 'ai_insight_records',
    domain: 'AI Insights',
    purpose: 'Cached informational summaries with explicit non-medical disclaimers.',
    indexes: ['INDEX(user_id, period_start)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'period_type', type: 'ENUM', constraint: 'DAILY | WEEKLY | TREND' },
      { name: 'summary_text', type: 'TEXT', constraint: 'NOT NULL' },
      { name: 'disclaimer_text', type: 'VARCHAR(512)', constraint: 'NOT NULL' },
      { name: 'generated_at', type: 'DATETIME(3)', constraint: 'NOT NULL' },
    ],
  },
  {
    name: 'ai_conversations',
    domain: 'AI Insights',
    purpose: 'Scoped conversational threads for user-authorized activity questions.',
    indexes: ['INDEX(user_id, updated_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'title', type: 'VARCHAR(160)', constraint: 'NOT NULL' },
      { name: 'deleted_at', type: 'DATETIME(3)', constraint: 'NULL' },
    ],
  },
  {
    name: 'ai_messages',
    domain: 'AI Insights',
    purpose: 'Message history inside an AI conversation including graceful fallback indicator.',
    indexes: ['INDEX(conversation_id, created_at)'],
    columns: [
      { name: 'id', type: 'CHAR(36)', constraint: 'PRIMARY KEY' },
      { name: 'conversation_id', type: 'CHAR(36)', constraint: 'FK -> ai_conversations.id' },
      { name: 'user_id', type: 'CHAR(36)', constraint: 'FK -> users.id' },
      { name: 'role', type: 'ENUM', constraint: 'USER | ASSISTANT' },
      { name: 'content', type: 'TEXT', constraint: 'NOT NULL' },
      { name: 'is_fallback', type: 'BOOLEAN', constraint: 'DEFAULT FALSE' },
    ],
  },
];

export const COLOR_TOKENS: ColorToken[] = [
  { name: 'Primary', light: '#635BFF', dark: '#7A73FF', usage: 'Primary CTAs, active tabs, goal progress arcs' },
  { name: 'Secondary', light: '#14B8A6', dark: '#2DD4BF', usage: 'Connected device indicator, sleep & recovery metrics' },
  { name: 'Accent', light: '#F59E0B', dark: '#FBBF24', usage: 'Goal streaks, demo data attribution, caution prompts' },
  { name: 'Background', light: '#F7F8FC', dark: '#12131A', usage: 'Primary scaffold and page canvas' },
  { name: 'Card Surface', light: '#FFFFFF', dark: '#1C1D27', usage: 'Elevated cards, bottom sheets, nav surfaces' },
  { name: 'Text Primary', light: '#171923', dark: '#F3F4F8', usage: 'Display headings and tabular metric numbers' },
  { name: 'Text Secondary', light: '#73778A', dark: '#9CA1B8', usage: 'Labels, timestamps, data-source text' },
];

export const PHASES: PhaseItem[] = [
  { phase: 1, title: 'Project Architecture, Requirements & UI/UX Design', scope: 'System blueprint, 19-table MySQL schema, Material 3 tokens, repository layout', status: 'completed' },
  { phase: 2, title: 'Flutter SDK Verification & Mobile Project Setup', scope: 'pubspec.yaml, AndroidManifest, build.gradle.kts, Info.plist, AppEnv & main.dart', status: 'completed' },
  { phase: 3, title: 'Flutter Folder Structure & Reusable Design System', scope: 'AppTheme, AppColors, AppTypography, WearSyncButton/Card/TextField/Chart & feature tree', status: 'completed' },
  { phase: 4, title: 'Splash Screen & Onboarding', scope: 'WearSyncLogo, animated SplashScreen, 4-slide OnboardingScreen & startup routing', status: 'completed' },
  { phase: 5, title: 'Authentication Frontend', scope: 'Login, Register (with consent), Forgot/Reset Password, Dio client & SecureTokenStorage', status: 'completed' },
  { phase: 6, title: 'Express Backend Setup', scope: 'TypeScript Express app, Zod env config, Helmet, CORS, rate limiting, Swagger & Jest tests', status: 'completed' },
  { phase: 7, title: 'MySQL Database & Prisma ORM', scope: '19-table schema.prisma, MySQL SQL migration, seed.ts & PrismaClient verification', status: 'completed' },
  { phase: 8, title: 'Authentication Backend & API Integration', scope: 'JWT + refresh rotation, bcrypt, /api/auth/* & /api/users/me, Dio 401 refresh interceptor', status: 'completed' },
  { phase: 9, title: 'Flutter Navigation & State Management', scope: '5-tab StatefulShellRoute GoRouter, auth guard, ConnectivityStream & screen shells', status: 'completed' },
  { phase: 10, title: 'Dashboard Development', scope: 'Today/Yesterday/Weekly/Monthly views, /api/activity summaries, fl_chart, cache & Demo badges', status: 'completed' },
  { phase: 11, title: 'Device Management', scope: 'Device registry CRUD, connection history, sync logs, troubleshooting & unsupported states', status: 'completed' },
  { phase: 12, title: 'Wearable Integration Architecture', scope: 'Modular WearableDataProvider interface, /api/sync/batch deduplication, WearableSyncOrchestrator & sync logs', status: 'completed' },
  { phase: 13, title: 'Health Connect Integration (Android)', scope: 'HealthConnectWearableProvider, permission rationale UI, install prompt, steps/HR/sleep/workout sync', status: 'completed' },
  { phase: 14, title: 'Bluetooth Low Energy Integration', scope: 'BleGattWearableProvider, GATT 0x180D/0x180F/0x180A parsers, BleScannerScreen & unsupported checks', status: 'completed' },
  { phase: 15, title: 'Activity Tracking & History', scope: 'Paginated /api/activity/history & /workouts, manual entry sheets, source filters & record detail', status: 'completed' },
  { phase: 16, title: 'Heart-Rate & Sleep Modules', scope: '/api/metrics/heart-rate & /sleep endpoints, fl_chart BPM line & sleep stage UI, manual entry & non-medical disclaimers', status: 'completed' },
  { phase: 17, title: 'Goals & Notifications', scope: '/api/goals & /api/notifications CRUD, live progress calculation, local reminder scheduler & preference toggles', status: 'completed' },
  { phase: 18, title: 'AI Insights', scope: 'Server-side @google/genai gemini-4-hydrogen proxy, consent guard, weekly summaries, chat & offline cache', status: 'completed' },
  { phase: 19, title: 'Profile & Settings', scope: 'Profile editing, theme & locale prefs, privacy consent revocation, account deletion', status: 'completed' },
  { phase: 20, title: 'Offline Support', scope: 'Local dashboard cache, connectivity monitor, queued sync retry engine', status: 'completed' },
  { phase: 21, title: 'Security & Validation', scope: 'OWASP API audit, ownership enforcement checks, Swagger/OpenAPI spec', status: 'completed' },
  { phase: 22, title: 'Testing & Bug Fixing', scope: 'Flutter widget/unit/provider tests and Jest + Supertest API integration suite', status: 'completed' },
  { phase: 23, title: 'UI/UX Improvement', scope: 'Accessibility contrast pass, reduced-motion & skeleton polish, tablet/small screen check', status: 'completed' },
  { phase: 24, title: 'Documentation', scope: 'Complete API, DB, wearable integration, and deployment manuals', status: 'completed' },
  { phase: 25, title: 'Android Build & Deployment Preparation', scope: 'Release signing config, ProGuard/R8 rules, network security config, production Docker & Node startup guide', status: 'completed' },
];
