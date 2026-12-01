import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/wearable_data_provider.dart';

/// Placeholder adapter for iOS Apple HealthKit. Never fabricates metrics.
class HealthKitProviderStub implements WearableDataProvider {
  @override
  String get providerId => 'apple_healthkit';

  @override
  String get displayName => 'Apple HealthKit';

  @override
  DataProvenance get provenance => DataProvenance.healthKit;

  @override
  Set<WearableCapability> get supportedCapabilities => const {
        WearableCapability.steps,
        WearableCapability.distance,
        WearableCapability.heartRate,
        WearableCapability.sleep,
        WearableCapability.workouts,
      };

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<WearablePermissionStatus> checkPermissions() async {
    return const WearablePermissionStatus(
      granted: false,
      canRequest: false,
      rationale: 'Apple HealthKit requires an authorized iOS physical device.',
    );
  }

  @override
  Future<WearablePermissionStatus> requestPermissions() => checkPermissions();

  @override
  Future<WearableSyncBatch> readRecords(
    WearableSyncWindow window, {
    String? deviceId,
  }) {
    throw const WearableFailure(
      'Apple HealthKit reader requires an iOS physical device entitlement.',
    );
  }
}
