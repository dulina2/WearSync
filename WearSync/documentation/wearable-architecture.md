# WearSync Wearable Integration Architecture (Phase 12)

WearSync isolates hardware and OS health-store integrations behind a modular `WearableDataProvider` contract so UI features never couple directly to vendor-specific APIs or Bluetooth payloads.

## 1. Modular `WearableDataProvider` Contract
Defined in `WearSync/mobile/lib/features/wearables/domain/wearable_data_provider.dart`:
- `isAvailable()` — Verifies OS/hardware capability honestly before prompting permissions.
- `checkPermissions()` & `requestPermissions()` — Returns explicit `WearablePermissionStatus` including user-facing rationale.
- `readRecords(WearableSyncWindow window, {String? deviceId})` — Emits a normalized `WearableSyncBatch` tagged with `DataProvenance`.

### Concrete Adapter Slots
| Provider ID | Adapter Class | DataProvenance | Primary Capabilities |
|---|---|---|---|
| `health_connect` | Android Health Connect (Phase 13) | `HEALTH_CONNECT` | Steps, distance, calories, heart rate, sleep, workouts |
| `apple_healthkit` | Apple HealthKit (iOS) | `HEALTHKIT` | Steps, distance, heart rate, sleep, workouts |
| `ble_gatt` | Bluetooth LE GATT (Phase 14) | `BLE_GATT` | Heart rate (`0x180D`), battery (`0x180F`), device info (`0x180A`) |

## 2. Two-Stage Deduplication Strategy
1. **Mobile Client (`WearableDeduplicator`)**: Filters duplicate `externalRecordId`s within a single read batch and compares keys against locally cached `(dataSource, externalRecordId)` entries in `SharedPreferences` (`wearsync_synced_external_keys_v1`).
2. **Backend (`wearableSyncService.ingestBatch`)**: Verifies target device ownership (`req.user.id`), rejects `UNSUPPORTED` devices, deduplicates against MySQL composite unique constraints (`@@unique([userId, dataSource, externalRecordId])`), recomputes affected `DailyActivitySummary` rollups atomically, and writes a `DeviceSyncLog` row.

## 3. Data Provenance & Honesty Guardrails
- `DEMO` preview records are blocked from ingestion into real sensor/summary endpoints.
- Unavailable OS stores or denied permissions return explicit `WearableFailure` / `PermissionFailure` results rather than fabricated data.
- Sync history is exposed via `GET /api/sync/logs` scoped strictly to `req.user.id`.

## 4. Phase 13 — Android Health Connect Integration
- **Adapter**: `HealthConnectWearableProvider` (`WearSync/mobile/lib/features/wearables/data/health_connect_provider.dart`) backed by `package:health` (`FlutterHealthConnectGateway`).
- **Requested Read Scopes**: `STEPS`, `DISTANCE_DELTA`, `ACTIVE_ENERGY_BURNED`, `HEART_RATE`, `SLEEP_ASLEEP`, `SLEEP_DEEP`, `SLEEP_LIGHT`, `SLEEP_REM`, `SLEEP_AWAKE`, and `WORKOUT` (`HealthDataAccess.READ` only).
- **Manifest & OS Requirements**: `minSdk = 26`, `<queries>` for `com.google.android.apps.healthdata`, `androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE` intent filter, and Android 14+ `ViewPermissionUsageActivity` alias.
- **UI Flow**: `HealthConnectScreen` displays a plain-language rationale before requesting OS permissions, prompts Health Connect installation when missing on Android 8–13, and triggers deduplicated 24-hour or 7-day syncs via `WearableSyncOrchestrator`.

## 5. Phase 14 — Bluetooth Low Energy (BLE GATT) Integration
- **Adapter & Parsers**: `BleGattWearableProvider` (`ble_gatt_provider.dart`) and `BleGattParser` (`ble_gatt_parser.dart`) backed by `flutter_blue_plus` + `permission_handler`.
- **Supported SIG GATT Profiles**: Heart Rate Service (`0x180D`, Measurement `0x2A37` uint8 & uint16 LE), Battery Service (`0x180F`, Level `0x2A19`), and Device Information (`0x180A`: Manufacturer `0x2A29`, Model `0x2A24`, Firmware `0x2A26`).
- **Unsupported Hardware Transparency**: During peripheral inspection (`BleScannerScreen`), wearables that do not expose standard GATT health/battery services are explicitly flagged as `UNSUPPORTED` and routed toward Android Health Connect or Apple HealthKit export instead of inventing telemetry.


