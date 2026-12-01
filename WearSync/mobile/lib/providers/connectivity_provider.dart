import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/offline/offline_sync_queue.dart';

/// Broadcasts whether the device currently has an active network interface.
/// Falls back safely to `true` if the host platform lacks connectivity_plus
/// support (e.g., headless unit/widget test environments).
final connectivityStreamProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  try {
    final initial = await connectivity.checkConnectivity();
    yield _hasConnection(initial);

    await for (final results in connectivity.onConnectivityChanged) {
      yield _hasConnection(results);
    }
  } on MissingPluginException {
    yield true;
  } on PlatformException {
    yield true;
  }
});

/// Automatically triggers queued offline sync retries whenever connectivity
/// restores (`false` -> `true`) or opens online with pending operations.
final offlineSyncCoordinatorProvider = Provider<void>((ref) {
  ref.listen<AsyncValue<bool>>(connectivityStreamProvider, (prev, next) {
    final wasOnline = prev?.valueOrNull;
    final isNowOnline = next.valueOrNull;
    if (isNowOnline != true) return;

    final queueState = ref.read(offlineSyncQueueProvider).valueOrNull;
    final hasPending = queueState?.hasPending ?? false;
    if (!hasPending) return;

    if (wasOnline == false || wasOnline == null) {
      unawaited(ref.read(offlineSyncQueueProvider.notifier).flushQueue());
    }
  });
});

bool _hasConnection(List<ConnectivityResult> results) {
  return results.any((result) => result != ConnectivityResult.none);
}
