-- CreateTable
CREATE TABLE `users` (
    `id` CHAR(36) NOT NULL,
    `email` VARCHAR(255) NOT NULL,
    `password_hash` VARCHAR(255) NOT NULL,
    `is_email_verified` BOOLEAN NOT NULL DEFAULT false,
    `role` ENUM('USER', 'ADMIN') NOT NULL DEFAULT 'USER',
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `updated_at` DATETIME(3) NOT NULL,
    `deleted_at` DATETIME(3) NULL,

    UNIQUE INDEX `users_email_key`(`email`),
    INDEX `users_deleted_at_idx`(`deleted_at`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `user_profiles` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `full_name` VARCHAR(120) NOT NULL,
    `avatar_url` VARCHAR(512) NULL,
    `date_of_birth` DATE NULL,
    `height_cm` DECIMAL(5, 2) NULL,
    `weight_kg` DECIMAL(5, 2) NULL,
    `timezone` VARCHAR(64) NOT NULL DEFAULT 'UTC',
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `updated_at` DATETIME(3) NOT NULL,

    UNIQUE INDEX `user_profiles_user_id_key`(`user_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `refresh_tokens` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `token_hash` VARCHAR(255) NOT NULL,
    `device_info` VARCHAR(255) NULL,
    `expires_at` DATETIME(3) NOT NULL,
    `revoked_at` DATETIME(3) NULL,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    UNIQUE INDEX `refresh_tokens_token_hash_key`(`token_hash`),
    INDEX `refresh_tokens_user_id_idx`(`user_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `privacy_consents` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `consent_type` ENUM('TERMS', 'PRIVACY', 'HEALTH_DATA', 'AI_PROCESSING', 'BLUETOOTH') NOT NULL,
    `granted` BOOLEAN NOT NULL,
    `policy_version` VARCHAR(32) NOT NULL,
    `granted_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `revoked_at` DATETIME(3) NULL,

    INDEX `privacy_consents_user_id_consent_type_idx`(`user_id`, `consent_type`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `user_settings` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `theme_mode` ENUM('SYSTEM', 'LIGHT', 'DARK') NOT NULL DEFAULT 'SYSTEM',
    `locale` VARCHAR(16) NOT NULL DEFAULT 'en',
    `distance_unit` ENUM('KM', 'MI') NOT NULL DEFAULT 'KM',
    `auto_sync_enabled` BOOLEAN NOT NULL DEFAULT true,
    `updated_at` DATETIME(3) NOT NULL,

    UNIQUE INDEX `user_settings_user_id_key`(`user_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `devices` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `name` VARCHAR(120) NOT NULL,
    `manufacturer` VARCHAR(120) NOT NULL,
    `model` VARCHAR(120) NOT NULL,
    `hardware_identifier` VARCHAR(128) NOT NULL,
    `protocol` ENUM('BLE', 'HEALTH_CONNECT', 'HEALTHKIT', 'SDK', 'DEMO') NOT NULL,
    `status` ENUM('CONNECTED', 'CONNECTING', 'DISCONNECTED', 'PAIRING', 'SYNCHRONIZING', 'FAILED', 'UNSUPPORTED') NOT NULL DEFAULT 'DISCONNECTED',
    `battery_level` TINYINT UNSIGNED NULL,
    `firmware_version` VARCHAR(64) NULL,
    `last_synced_at` DATETIME(3) NULL,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `updated_at` DATETIME(3) NOT NULL,
    `deleted_at` DATETIME(3) NULL,

    INDEX `devices_user_id_status_idx`(`user_id`, `status`),
    UNIQUE INDEX `devices_user_id_hardware_identifier_key`(`user_id`, `hardware_identifier`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `device_connections` (
    `id` CHAR(36) NOT NULL,
    `device_id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `event_type` ENUM('PAIRED', 'CONNECTED', 'DISCONNECTED', 'RECONNECTED', 'FAILED') NOT NULL,
    `error_code` VARCHAR(64) NULL,
    `error_message` VARCHAR(255) NULL,
    `occurred_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `device_connections_device_id_occurred_at_idx`(`device_id`, `occurred_at`),
    INDEX `device_connections_user_id_occurred_at_idx`(`user_id`, `occurred_at`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `device_sync_logs` (
    `id` CHAR(36) NOT NULL,
    `device_id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `data_source` ENUM('BLE_GATT', 'HEALTH_CONNECT', 'HEALTHKIT', 'MANUFACTURER_SDK', 'MANUAL', 'DEMO') NOT NULL,
    `status` ENUM('STARTED', 'SUCCESS', 'PARTIAL', 'FAILED') NOT NULL,
    `records_synced` INTEGER UNSIGNED NOT NULL DEFAULT 0,
    `error_detail` TEXT NULL,
    `started_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `completed_at` DATETIME(3) NULL,

    INDEX `device_sync_logs_device_id_started_at_idx`(`device_id`, `started_at`),
    INDEX `device_sync_logs_user_id_started_at_idx`(`user_id`, `started_at`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `activity_records` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `device_id` CHAR(36) NULL,
    `external_record_id` VARCHAR(191) NULL,
    `data_source` ENUM('BLE_GATT', 'HEALTH_CONNECT', 'HEALTHKIT', 'MANUFACTURER_SDK', 'MANUAL', 'DEMO') NOT NULL,
    `steps` INTEGER UNSIGNED NOT NULL DEFAULT 0,
    `distance_meters` DECIMAL(10, 2) NOT NULL DEFAULT 0,
    `active_minutes` INTEGER UNSIGNED NOT NULL DEFAULT 0,
    `calories_kcal` DECIMAL(8, 2) NULL,
    `recorded_start_at` DATETIME(3) NOT NULL,
    `recorded_end_at` DATETIME(3) NOT NULL,
    `is_demo` BOOLEAN NOT NULL DEFAULT false,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `updated_at` DATETIME(3) NOT NULL,
    `deleted_at` DATETIME(3) NULL,

    INDEX `activity_records_user_id_recorded_start_at_idx`(`user_id`, `recorded_start_at`),
    UNIQUE INDEX `activity_records_user_id_data_source_external_record_id_key`(`user_id`, `data_source`, `external_record_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `daily_activity_summaries` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `summary_date` DATE NOT NULL,
    `total_steps` INTEGER UNSIGNED NOT NULL DEFAULT 0,
    `total_distance_meters` DECIMAL(10, 2) NOT NULL DEFAULT 0,
    `total_active_minutes` INTEGER UNSIGNED NOT NULL DEFAULT 0,
    `total_calories_kcal` DECIMAL(8, 2) NULL,
    `primary_source` VARCHAR(32) NOT NULL,
    `last_aggregated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    UNIQUE INDEX `daily_activity_summaries_user_id_summary_date_key`(`user_id`, `summary_date`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `heart_rate_records` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `device_id` CHAR(36) NULL,
    `external_record_id` VARCHAR(191) NULL,
    `bpm` SMALLINT UNSIGNED NOT NULL,
    `measurement_context` ENUM('RESTING', 'ACTIVE', 'RECOVERY', 'UNSPECIFIED') NOT NULL DEFAULT 'UNSPECIFIED',
    `data_source` ENUM('BLE_GATT', 'HEALTH_CONNECT', 'HEALTHKIT', 'MANUFACTURER_SDK', 'MANUAL', 'DEMO') NOT NULL,
    `is_demo` BOOLEAN NOT NULL DEFAULT false,
    `measured_at` DATETIME(3) NOT NULL,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `heart_rate_records_user_id_measured_at_idx`(`user_id`, `measured_at`),
    UNIQUE INDEX `heart_rate_records_user_id_data_source_external_record_id_key`(`user_id`, `data_source`, `external_record_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `sleep_records` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `device_id` CHAR(36) NULL,
    `external_record_id` VARCHAR(191) NULL,
    `sleep_start_at` DATETIME(3) NOT NULL,
    `sleep_end_at` DATETIME(3) NOT NULL,
    `duration_minutes` INTEGER UNSIGNED NOT NULL,
    `deep_minutes` INTEGER UNSIGNED NULL,
    `light_minutes` INTEGER UNSIGNED NULL,
    `rem_minutes` INTEGER UNSIGNED NULL,
    `awake_minutes` INTEGER UNSIGNED NULL,
    `data_source` ENUM('BLE_GATT', 'HEALTH_CONNECT', 'HEALTHKIT', 'MANUFACTURER_SDK', 'MANUAL', 'DEMO') NOT NULL,
    `is_demo` BOOLEAN NOT NULL DEFAULT false,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `sleep_records_user_id_sleep_start_at_idx`(`user_id`, `sleep_start_at`),
    UNIQUE INDEX `sleep_records_user_id_data_source_external_record_id_key`(`user_id`, `data_source`, `external_record_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `workout_records` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `device_id` CHAR(36) NULL,
    `external_record_id` VARCHAR(191) NULL,
    `workout_type` VARCHAR(64) NOT NULL,
    `duration_minutes` INTEGER UNSIGNED NOT NULL,
    `distance_meters` DECIMAL(10, 2) NULL,
    `calories_kcal` DECIMAL(8, 2) NULL,
    `avg_heart_rate` SMALLINT UNSIGNED NULL,
    `data_source` ENUM('BLE_GATT', 'HEALTH_CONNECT', 'HEALTHKIT', 'MANUFACTURER_SDK', 'MANUAL', 'DEMO') NOT NULL,
    `is_demo` BOOLEAN NOT NULL DEFAULT false,
    `started_at` DATETIME(3) NOT NULL,
    `ended_at` DATETIME(3) NOT NULL,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `workout_records_user_id_started_at_idx`(`user_id`, `started_at`),
    UNIQUE INDEX `workout_records_user_id_data_source_external_record_id_key`(`user_id`, `data_source`, `external_record_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `activity_goals` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `goal_type` ENUM('STEPS', 'ACTIVE_MINUTES', 'DISTANCE_METERS', 'SLEEP_MINUTES') NOT NULL,
    `target_value` INTEGER UNSIGNED NOT NULL,
    `period` ENUM('DAILY', 'WEEKLY') NOT NULL,
    `is_active` BOOLEAN NOT NULL DEFAULT true,
    `starts_at` DATE NOT NULL,
    `ends_at` DATE NULL,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `updated_at` DATETIME(3) NOT NULL,
    `deleted_at` DATETIME(3) NULL,

    INDEX `activity_goals_user_id_is_active_idx`(`user_id`, `is_active`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `notifications` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `category` ENUM('GOAL_PROGRESS', 'GOAL_COMPLETED', 'DEVICE_SYNC', 'DEVICE_CONNECTION', 'WEEKLY_SUMMARY', 'REMINDER') NOT NULL,
    `title` VARCHAR(160) NOT NULL,
    `body` TEXT NOT NULL,
    `is_read` BOOLEAN NOT NULL DEFAULT false,
    `scheduled_for` DATETIME(3) NULL,
    `sent_at` DATETIME(3) NULL,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `notifications_user_id_is_read_created_at_idx`(`user_id`, `is_read`, `created_at`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `notification_settings` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `daily_reminders_enabled` BOOLEAN NOT NULL DEFAULT true,
    `daily_reminder_time` CHAR(5) NOT NULL DEFAULT '19:00',
    `goal_alerts_enabled` BOOLEAN NOT NULL DEFAULT true,
    `sync_alerts_enabled` BOOLEAN NOT NULL DEFAULT true,
    `weekly_summary_enabled` BOOLEAN NOT NULL DEFAULT true,
    `updated_at` DATETIME(3) NOT NULL,

    UNIQUE INDEX `notification_settings_user_id_key`(`user_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `ai_insight_records` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `period_type` ENUM('DAILY', 'WEEKLY', 'TREND') NOT NULL,
    `period_start` DATE NOT NULL,
    `period_end` DATE NOT NULL,
    `summary_text` TEXT NOT NULL,
    `highlights_json` JSON NOT NULL,
    `disclaimer_text` VARCHAR(512) NOT NULL,
    `model_name` VARCHAR(64) NOT NULL,
    `generated_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `ai_insight_records_user_id_period_start_idx`(`user_id`, `period_start`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `ai_conversations` (
    `id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `title` VARCHAR(160) NOT NULL,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `updated_at` DATETIME(3) NOT NULL,
    `deleted_at` DATETIME(3) NULL,

    INDEX `ai_conversations_user_id_updated_at_idx`(`user_id`, `updated_at`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `ai_messages` (
    `id` CHAR(36) NOT NULL,
    `conversation_id` CHAR(36) NOT NULL,
    `user_id` CHAR(36) NOT NULL,
    `role` ENUM('USER', 'ASSISTANT') NOT NULL,
    `content` TEXT NOT NULL,
    `is_fallback` BOOLEAN NOT NULL DEFAULT false,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `ai_messages_conversation_id_created_at_idx`(`conversation_id`, `created_at`),
    INDEX `ai_messages_user_id_idx`(`user_id`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- AddForeignKey
ALTER TABLE `user_profiles` ADD CONSTRAINT `user_profiles_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `refresh_tokens` ADD CONSTRAINT `refresh_tokens_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `privacy_consents` ADD CONSTRAINT `privacy_consents_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `user_settings` ADD CONSTRAINT `user_settings_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `devices` ADD CONSTRAINT `devices_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `device_connections` ADD CONSTRAINT `device_connections_device_id_fkey` FOREIGN KEY (`device_id`) REFERENCES `devices`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `device_connections` ADD CONSTRAINT `device_connections_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `device_sync_logs` ADD CONSTRAINT `device_sync_logs_device_id_fkey` FOREIGN KEY (`device_id`) REFERENCES `devices`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `device_sync_logs` ADD CONSTRAINT `device_sync_logs_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `activity_records` ADD CONSTRAINT `activity_records_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `activity_records` ADD CONSTRAINT `activity_records_device_id_fkey` FOREIGN KEY (`device_id`) REFERENCES `devices`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `daily_activity_summaries` ADD CONSTRAINT `daily_activity_summaries_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `heart_rate_records` ADD CONSTRAINT `heart_rate_records_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `heart_rate_records` ADD CONSTRAINT `heart_rate_records_device_id_fkey` FOREIGN KEY (`device_id`) REFERENCES `devices`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `sleep_records` ADD CONSTRAINT `sleep_records_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `sleep_records` ADD CONSTRAINT `sleep_records_device_id_fkey` FOREIGN KEY (`device_id`) REFERENCES `devices`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `workout_records` ADD CONSTRAINT `workout_records_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `workout_records` ADD CONSTRAINT `workout_records_device_id_fkey` FOREIGN KEY (`device_id`) REFERENCES `devices`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `activity_goals` ADD CONSTRAINT `activity_goals_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `notifications` ADD CONSTRAINT `notifications_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `notification_settings` ADD CONSTRAINT `notification_settings_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `ai_insight_records` ADD CONSTRAINT `ai_insight_records_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `ai_conversations` ADD CONSTRAINT `ai_conversations_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `ai_messages` ADD CONSTRAINT `ai_messages_conversation_id_fkey` FOREIGN KEY (`conversation_id`) REFERENCES `ai_conversations`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `ai_messages` ADD CONSTRAINT `ai_messages_user_id_fkey` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE ON UPDATE CASCADE;

