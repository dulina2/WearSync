import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/device_repository.dart';
import '../domain/device_models.dart';

final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  return RemoteDeviceRepository(ref.watch(apiClientProvider));
});

final devicesControllerProvider =
    AsyncNotifierProvider<DevicesController, List<WearableDevice>>(
  DevicesController.new,
);

final deviceDetailProvider =
    FutureProvider.autoDispose.family<WearableDevice, String>((ref, id) {
  return ref.watch(deviceRepositoryProvider).getDeviceDetail(id);
});

class DevicesController extends AsyncNotifier<List<WearableDevice>> {
  @override
  Future<List<WearableDevice>> build() {
    return ref.read(deviceRepositoryProvider).listDevices();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(deviceRepositoryProvider).listDevices(),
    );
  }

  Future<WearableDevice> registerDevice(CreateDeviceInput input) async {
    final created =
        await ref.read(deviceRepositoryProvider).registerDevice(input);
    final current = state.valueOrNull ?? const <WearableDevice>[];
    final next = [
      created,
      ...current.where((d) => d.id != created.id),
    ];
    state = AsyncValue.data(next);
    return created;
  }

  Future<WearableDevice> syncDevice(String deviceId) async {
    final updated =
        await ref.read(deviceRepositoryProvider).syncDevice(deviceId);
    _replaceInList(updated);
    ref.invalidate(deviceDetailProvider(deviceId));
    return updated;
  }

  Future<WearableDevice> reconnectDevice(String deviceId) async {
    final updated =
        await ref.read(deviceRepositoryProvider).reconnectDevice(deviceId);
    _replaceInList(updated);
    ref.invalidate(deviceDetailProvider(deviceId));
    return updated;
  }

  Future<WearableDevice> disconnectDevice(String deviceId) async {
    final updated =
        await ref.read(deviceRepositoryProvider).disconnectDevice(deviceId);
    _replaceInList(updated);
    ref.invalidate(deviceDetailProvider(deviceId));
    return updated;
  }

  Future<void> removeDevice(String deviceId) async {
    await ref.read(deviceRepositoryProvider).removeDevice(deviceId);
    final current = state.valueOrNull ?? const <WearableDevice>[];
    state = AsyncValue.data(current.where((d) => d.id != deviceId).toList());
  }

  void _replaceInList(WearableDevice updated) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue.data(
      current.map((d) => d.id == updated.id ? updated : d).toList(),
    );
  }
}
