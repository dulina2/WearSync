# Phase 7: MySQL Database & Prisma ORM Setup Guide

## 1. Create MySQL Database & User

Run inside your local MySQL shell (`mysql -u root -p`):

```sql
CREATE DATABASE IF NOT EXISTS wearsync_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'wearsync_user'@'localhost' IDENTIFIED BY 'strong_password';
GRANT ALL PRIVILEGES ON wearsync_db.* TO 'wearsync_user'@'localhost';
FLUSH PRIVILEGES;
```

## 2. Configure `WearSync/backend/.env`

```env
DATABASE_URL="mysql://wearsync_user:strong_password@localhost:3306/wearsync_db"
```

## 3. Generate Client, Apply Migration & Seed Demo Data

Run inside `WearSync/backend/`:

```bash
# Validate Prisma schema
npx prisma validate

# Generate TypeScript PrismaClient
npx prisma generate

# Apply the initial migration to MySQL
npx prisma migrate deploy

# Seed clearly-labeled DEMO data (demo@wearsync.app)
npx prisma db seed
```

> All seeded activity records carry `is_demo = true` and `data_source = 'DEMO'` so demonstration records are never confused with real wearable telemetry.
