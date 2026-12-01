import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/activity/domain/activity_models.dart';
import '../../features/activity/presentation/activity_controller.dart';
import '../../features/dashboard/presentation/dashboard_controller.dart';
import '../../features/goals/presentation/goals_controller.dart';
import '../../features/health/domain/health_models.dart';
import '../../features/health/presentation/health_controller.dart';
import '../../features/wearables/data/sync_orchestrator.dart';
import '../../features/wearables/domain/wearable_data_provider.dart';
import '../constants/app_constants.dart';
import '../network/api_client.dart';
import 'offline_cache_store.dart';

enum QueuedOperationType {
  wearableBatch('wearable_batch', 'Wearable Sync Batch', '/sync/batch'),
  manualActivity('manual_activity', 'Manual Activity', '/activity/manual'),
  manualWorkout('manual_workout', 'Manual Workout', '/activity/workouts'),
  manualHeartRate(
    'manual_heart_rate',
    'Heart Rate Entry',
    '/metrics/heart-rate/manual',
  ),
  manualSleep('manual_sleep', 'Sleep Entry', '/metrics/sleep/manual');

  const QueuedOperationType(this.id, this.label, this.endpoint);
  final String id;
  final String label;
  final String endpoint;

  static QueuedOperationType fromId(String raw) {
    return QueuedOperationType.values.firstWhere(
      (type) => type.id == raw,
      orElse: () => QueuedOperationType.wearableBatch,
    );
  }
}

class OfflineQueuedOperation {
  const OfflineQueuedOperation({
    required this.id,
    required this.type,
    required this.payload,
    required this.summaryLabel,
    required this.createdAt,
    this.scopedDedupKeys = const [],
    this.attemptCount = 0,
    this.lastError,
  });

  final String id;
  final QueuedOperationType type;
  final Map<String, dynamic> payload;
  final List<String> scopedDedupKeys;
  final String summaryLabel;
  final DateTime createdAt;
  final int attemptCount;
  final String? lastError;

  OfflineQueuedOperation copyWith({
    int? attemptCount,
    String? lastError,
    bool clearError = false,
  }) {
    return OfflineQueuedOperation(
      id: id,
      type: type,
      payload: payload,
      scopedDedupKeys: scopedDedupKeys,
      summaryLabel: summaryLabel,
      createdAt: createdAt,
      attemptCount: attemptCount ?? this.attemptCount,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.id,
        'payload': payload,
        'scopedDedupKeys': scopedDedupKeys,
        'summaryLabel': summaryLabel,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'attemptCount': attemptCount,
        if (lastError != null) 'lastError': lastError,
      };

  factory OfflineQueuedOperation.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'];
    final rawKeys = json['scopedDedupKeys'] as List<dynamic>? ?? const [];
    return OfflineQueuedOperation(
      id: (json['id'] ?? '').toString(),
      type: QueuedOperationType.fromId((json['type'] ?? '').toString()),
      payload: rawPayload is Map<String, dynamic>
          ? rawPayload
          : <String, dynamic>{},
      scopedDedupKeys: rawKeys.map((e) => e.toString()).toList(),
      summaryLabel: (json['summaryLabel'] ?? 'Pending Sync').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      attemptCount: (json['attemptCount'] as num?)?.toInt() ?? 0,
      lastError: json['lastError']?.toString(),
    );
  }
}

class OfflineSyncQueueState {
  const OfflineSyncQueueState({
    this.operations = const [],
    this.isFlushing = false,
    this.lastFlushedAt,
    this.lastFlushedCount = 0,
    this.lastError,
  });

  final List<OfflineQueuedOperation> operations;
  final bool isFlushing;
  final DateTime? lastFlushedAt;
  final int lastFlushedCount;
  final String? lastError;

  int get pendingCount => operations.length;
  bool get hasPending => operations.isNotEmpty;

  OfflineSyncQueueState copyWith({
    List<OfflineQueuedOperation>? operations,
    bool? isFlushing,
    DateTime? lastFlushedAt,
    int? lastFlushedCount,
    String? lastError,
    bool clearLastError = false,
  }) {
    return OfflineSyncQueueState(
      operations: operations ?? this.operations,
      isFlushing: isFlushing ?? this.isFlushing,
      lastFlushedAt: lastFlushedAt ?? this.lastFlushedAt,
      lastFlushedCount: lastFlushedCount ?? this.lastFlushedCount,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }
}

class OfflineFlushResult {
  const OfflineFlushResult({
    required this.succeededCount,
    required this.remainingCount,
    this.lastError,
  });

  final int succeededCount;
  final int remainingCount;
  final String? lastError;
}

/// Persistent FIFO retry engine for queued wearable sync batches and manual
/// health/activity logs captured while offline or experiencing transient 5xx.
class OfflineSyncQueue extends AsyncNotifier<OfflineSyncQueueState> {
  static int _idCounter = 0;

  String _nextId(QueuedOperationType type) {
    _idCounter += 1;
    return '${type.id}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  @override
  Future<OfflineSyncQueueState> build() async {
    final ops = await _readStoredOperations();
    return OfflineSyncQueueState(operations: ops);
  }

  Future<List<OfflineQueuedOperation>> _readStoredOperations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.offlineSyncQueueKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(OfflineQueuedOperation.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persist(List<OfflineQueuedOperation> operations) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.offlineSyncQueueKey,
        jsonEncode(operations.map((op) => op.toJson()).toList()),
      );
    } catch (_) {
      // Persistence failures should not crash in-memory state.
    }
  }

  Future<OfflineQueuedOperation> enqueueWearableBatch(
    WearableSyncBatch batch, {
    List<String> scopedDedupKeys = const [],
  }) {
    return _enqueue(
      type: QueuedOperationType.wearableBatch,
      payload: batch.toJson(),
      scopedDedupKeys: scopedDedupKeys,
      summaryLabel:
          '${batch.provenance.displayLabel} (${batch.totalCount} records)',
    );
  }

  Future<OfflineQueuedOperation> enqueueManualActivity(
    CreateManualActivityInput input,
  ) {
    return _enqueue(
      type: QueuedOperationType.manualActivity,
      payload: input.toJson(),
      summaryLabel: '${input.steps} steps (${input.activeMinutes} min)',
    );
  }

  Future<OfflineQueuedOperation> enqueueManualWorkout(
    CreateManualWorkoutInput input,
  ) {
    return _enqueue(
      type: QueuedOperationType.manualWorkout,
      payload: input.toJson(),
      summaryLabel: '${input.workoutType} (${input.durationMinutes} min)',
    );
  }

  Future<OfflineQueuedOperation> enqueueManualHeartRate(
    CreateManualHeartRateInput input,
  ) {
    return _enqueue(
      type: QueuedOperationType.manualHeartRate,
      payload: input.toJson(),
      summaryLabel: '${input.bpm} BPM (${input.context.displayLabel})',
    );
  }

  Future<OfflineQueuedOperation> enqueueManualSleep(
    CreateManualSleepInput input,
  ) {
    final hours =
        (input.sleepEndAt.difference(input.sleepStartAt).inMinutes / 60.0)
            .toStringAsFixed(1);
    return _enqueue(
      type: QueuedOperationType.manualSleep,
      payload: input.toJson(),
      summaryLabel: 'Sleep log (${hours}h)',
    );
  }

  Future<OfflineQueuedOperation> _enqueue({
    required QueuedOperationType type,
    required Map<String, dynamic> payload,
    required String summaryLabel,
    List<String> scopedDedupKeys = const [],
  }) async {
    final current = state.valueOrNull ??
        OfflineSyncQueueState(operations: await _readStoredOperations());

    final op = OfflineQueuedOperation(
      id: _nextId(type),
      type: type,
      payload: payload,
      scopedDedupKeys: scopedDedupKeys,
      summaryLabel: summaryLabel,
      createdAt: DateTime.now().toUtc(),
    );

    final updated = [...current.operations, op];
    await _persist(updated);
    state = AsyncData(
      current.copyWith(operations: updated, clearLastError: true),
    );
    return op;
  }

  Future<OfflineFlushResult> flushQueue() async {
    final current = state.valueOrNull ??
        OfflineSyncQueueState(operations: await _readStoredOperations());

    if (current.isFlushing || current.operations.isEmpty) {
      return OfflineFlushResult(
        succeededCount: 0,
        remainingCount: current.operations.length,
        lastError: current.lastError,
      );
    }

    state = AsyncData(
      current.copyWith(isFlushing: true, clearLastError: true),
    );

    final dio = ref.read(apiClientProvider);
    final deduplicator = ref.read(wearableDeduplicatorProvider);
    final remaining = <OfflineQueuedOperation>[];
    var succeeded = 0;
    String? latestError;
    var stopRetryingBatch = false;

    for (final op in current.operations) {
      if (stopRetryingBatch) {
        remaining.add(op);
        continue;
      }

      try {
        await dio.post<Map<String, dynamic>>(
          op.type.endpoint,
          data: op.payload,
        );
        if (op.scopedDedupKeys.isNotEmpty) {
          await deduplicator.markKeysSynced(op.scopedDedupKeys);
        }
        succeeded += 1;
      } on DioException catch (e) {
        final mapped = mapDioException(e);
        latestError = mapped.message;
        final status = e.response?.statusCode;

        if (isTransientNetworkError(e) || status == 401 || status == 403) {
          // Preserve for future retry when connectivity or session recovers.
          remaining.add(
            op.copyWith(
              attemptCount: op.attemptCount + 1,
              lastError: mapped.message,
            ),
          );
          if (isTransientNetworkError(e)) {
            stopRetryingBatch = true;
          }
        } else if (status != null && status >= 400 && status < 500) {
          // Permanent validation failure (400/422): drop to prevent infinite poison-pill retry loops.
        } else {
          remaining.add(
            op.copyWith(
              attemptCount: op.attemptCount + 1,
              lastError: mapped.message,
            ),
          );
        }
      } catch (e) {
        latestError = e.toString();
        remaining.add(
          op.copyWith(
            attemptCount: op.attemptCount + 1,
            lastError: latestError,
          ),
        );
      }
    }

    await _persist(remaining);
    state = AsyncData(
      OfflineSyncQueueState(
        operations: remaining,
        isFlushing: false,
        lastFlushedAt: DateTime.now().toUtc(),
        lastFlushedCount: succeeded,
        lastError: latestError,
      ),
    );

    if (succeeded > 0) {
      ref.invalidate(dashboardControllerProvider);
      ref.invalidate(activityHistoryControllerProvider);
      ref.invalidate(heartRateControllerProvider);
      ref.invalidate(sleepControllerProvider);
      ref.invalidate(goalsControllerProvider);
      ref.invalidate(syncLogsProvider);
    }

    return OfflineFlushResult(
      succeededCount: succeeded,
      remainingCount: remaining.length,
      lastError: latestError,
    );
  }

  Future<void> removeOperation(String id) async {
    final current = state.valueOrNull ??
        OfflineSyncQueueState(operations: await _readStoredOperations());
    final updated = current.operations.where((op) => op.id != id).toList();
    await _persist(updated);
    state = AsyncData(current.copyWith(operations: updated));
  }

  Future<void> clearAll() async {
    await _persist(const []);
    state = const AsyncData(OfflineSyncQueueState());
  }
}

final offlineSyncQueueProvider =
    AsyncNotifierProvider<OfflineSyncQueue, OfflineSyncQueueState>(
  OfflineSyncQueue.new,
);
