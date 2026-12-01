import 'package:shared_preferences/shared_preferences.dart';

import '../domain/wearable_data_provider.dart';

class DeduplicatedBatchResult {
  const DeduplicatedBatchResult({
    required this.batch,
    required this.skippedDuplicates,
  });

  final WearableSyncBatch batch;
  final int skippedDuplicates;
}

/// Deterministic client-side deduplication engine using `(source, externalRecordId)`
/// to prevent duplicate record uploads across overlapping sync windows.
class WearableDeduplicator {
  WearableDeduplicator({
    Future<SharedPreferences> Function()? prefsFactory,
  }) : _prefsFactory = prefsFactory ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsFactory;

  static const String _cacheKey = 'wearsync_synced_external_keys_v1';
  static const int _maxStoredKeys = 1500;

  String _scopedKey(String source, String externalRecordId) =>
      '$source::$externalRecordId';

  Future<Set<String>> loadKnownKeys() async {
    try {
      final prefs = await _prefsFactory();
      final list = prefs.getStringList(_cacheKey) ?? const <String>[];
      return list.toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> markKeysSynced(Iterable<String> keys) async {
    if (keys.isEmpty) return;
    try {
      final prefs = await _prefsFactory();
      final current = (prefs.getStringList(_cacheKey) ?? const <String>[]).toList();
      final known = current.toSet();
      for (final key in keys) {
        if (known.add(key)) {
          current.add(key);
        }
      }
      final trimmed = current.length > _maxStoredKeys
          ? current.sublist(current.length - _maxStoredKeys)
          : current;
      await prefs.setStringList(_cacheKey, trimmed);
    } catch (_) {
      // Non-fatal: server-side unique constraint still guarantees idempotency.
    }
  }

  Future<DeduplicatedBatchResult> deduplicate(WearableSyncBatch input) async {
    final source = input.apiDataSource;
    final known = await loadKnownKeys();
    final batchSeen = <String>{};
    var skipped = 0;

    final activity = <NormalizedActivitySample>[];
    for (final item in input.activityRecords) {
      final key = _scopedKey(source, 'activity:${item.externalRecordId}');
      if (known.contains(key) || !batchSeen.add(key)) {
        skipped += 1;
        continue;
      }
      activity.add(item);
    }

    final heartRate = <NormalizedHeartRateSample>[];
    for (final item in input.heartRateRecords) {
      final key = _scopedKey(source, 'hr:${item.externalRecordId}');
      if (known.contains(key) || !batchSeen.add(key)) {
        skipped += 1;
        continue;
      }
      heartRate.add(item);
    }

    final sleep = <NormalizedSleepSample>[];
    for (final item in input.sleepRecords) {
      final key = _scopedKey(source, 'sleep:${item.externalRecordId}');
      if (known.contains(key) || !batchSeen.add(key)) {
        skipped += 1;
        continue;
      }
      sleep.add(item);
    }

    final workouts = <NormalizedWorkoutSample>[];
    for (final item in input.workoutRecords) {
      final key = _scopedKey(source, 'workout:${item.externalRecordId}');
      if (known.contains(key) || !batchSeen.add(key)) {
        skipped += 1;
        continue;
      }
      workouts.add(item);
    }

    return DeduplicatedBatchResult(
      batch: WearableSyncBatch(
        provenance: input.provenance,
        deviceId: input.deviceId,
        activityRecords: activity,
        heartRateRecords: heartRate,
        sleepRecords: sleep,
        workoutRecords: workouts,
      ),
      skippedDuplicates: skipped,
    );
  }

  List<String> extractScopedKeys(WearableSyncBatch batch) {
    final source = batch.apiDataSource;
    return [
      ...batch.activityRecords
          .map((r) => _scopedKey(source, 'activity:${r.externalRecordId}')),
      ...batch.heartRateRecords
          .map((r) => _scopedKey(source, 'hr:${r.externalRecordId}')),
      ...batch.sleepRecords
          .map((r) => _scopedKey(source, 'sleep:${r.externalRecordId}')),
      ...batch.workoutRecords
          .map((r) => _scopedKey(source, 'workout:${r.externalRecordId}')),
    ];
  }
}
