# Phase 1: Material 3 UI/UX Design System & Navigation Plan

## 1. Design Tokens

### Color System (Light & Dark Modes)
| Token | Light Mode | Dark Mode | Role |
| :--- | :--- | :--- | :--- |
| `primary` | `#635BFF` | `#7A73FF` | Primary CTAs, active nav tab, progress arcs |
| `secondary` | `#14B8A6` | `#2DD4BF` | Synced device badges, active minutes, sleep trends |
| `accent` | `#F59E0B` | `#FBBF24` | Goal streaks, demo-data indicators, warning states |
| `background` | `#F7F8FC` | `#12131A` | Scaffold & page canvas (60% budget) |
| `surfaceCard` | `#FFFFFF` | `#1C1D27` | Cards, bottom sheets, navigation bar (30% budget) |
| `borderSubtle` | `#E4E7F0` | `#2B2D3C` | 1px hairline dividers and card borders |
| `textPrimary` | `#171923` | `#F3F4F8` | Headings, primary metric figures |
| `textSecondary` | `#73778A` | `#9CA1B8` | Labels, timestamps, data-source attributions |
| `error` | `#DC2626` | `#F87171` | Failed sync, validation errors (always paired with icon + text) |

### Typography Scale
- **Display / Headings:** `Plus Jakarta Sans` (Weights 600, 700), tight tracking (`-0.02em`), `text-wrap: balance`.
- **Body / Controls:** `DM Sans` (Weights 400, 500, 600), 14px–16px body with 1.5 line height.
- **Metrics / Telemetry:** `JetBrains Mono` / tabular numerals (`fontFeatureSettings: [FontFeature.tabularFigures()]`) for steps, BPM, durations, and timestamps.

### Spacing, Radii & Elevation
- **Spacing Scale:** `4, 8, 12, 16, 20, 24, 32, 48` logical pixels (`AppSpacing`).
- **Border Radius:** `12dp` (inputs, small buttons), `16dp` (metric cards), `24dp` (bottom sheets & dialogs).
- **Elevation:** Flat single-level cards (`elevation: 0` with `1px` `borderSubtle` or subtle `0 4px 16px rgba(23,25,35,0.04)` shadow in light mode). Avoid unnecessary gradients and nested cards.

## 2. Reusable Flutter Widget Catalog (Planned for Phase 3)
- `WearSyncButton` (primary, secondary, outlined, destructive; 48dp min touch target; loading spinner state)
- `WearSyncCard` (consistent padding, optional tap ripple, hairline border)
- `WearSyncTextField` (Material 3 outlined field, inline validation, password toggle)
- `DataSourceLabel` (unboxed inline attribution: `Health Connect · Synced 5m ago` or `Demo Data`)
- `SkeletonLoader` (shimmering placeholder matching metric card & list tile geometry)
- `EmptyStateView`, `ErrorStateView`, `OfflineBanner` (actionable retry/manual-entry buttons)
- `ActivityRingIndicator` & `WeeklyBarChart` (`fl_chart` interactive tooltips)

## 3. GoRouter Screen Map & Bottom Navigation

### Primary Bottom Navigation (5 Tabs via `StatefulShellRoute.indexedStack`)
1. **Home** (`/home`) — Personalized greeting, active device status, daily steps/distance/active-minutes overview, goal progress, weekly chart, quick actions.
2. **Activity** (`/activity`) — Daily/weekly/monthly breakdowns, goals, workout history, manual entry sheet, date filters.
3. **Devices** (`/devices`) — Connected wearables, BLE scanner, pairing flow, supported-device matrix, sync logs, troubleshooting.
4. **Insights** (`/insights`) — AI weekly summaries, trend explanations, privacy notice, conversational AI chat.
5. **Profile** (`/profile`) — User details, connected data sources, notification preferences, privacy consents, settings.

### Secondary & Auth Routes
- `/splash`, `/onboarding`
- `/login`, `/register`, `/forgot-password`
- `/activity/history`, `/activity/:id`, `/goals`
- `/devices/pair`, `/devices/:id`
- `/health/heart-rate`, `/health/sleep`
- `/insights/chat`
- `/notifications`, `/profile/edit`, `/settings`, `/settings/privacy`
