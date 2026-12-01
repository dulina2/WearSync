import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_cache_store.dart';
import '../domain/device_models.dart';

abstract interface class DeviceRepository {
  Future<List<WearableDevice>> listDevices();

  Future<WearableDevice> getDeviceDetail(String deviceId);

  Future<WearableDevice> registerDevice(CreateDeviceInput input);

  Future<WearableDevice> reconnectDevice(String deviceId);

  Future<WearableDevice> disconnectDevice(String deviceId);

  Future<WearableDevice> syncDevice(String deviceId, {int recordsSynced = 0});

  Future<void> removeDevice(String deviceId);
}

class RemoteDeviceRepository implements DeviceRepository {
  RemoteDeviceRepository(
    this._dio, {
    OfflineCacheStore? cacheStore,
  }) : _cacheStore = cacheStore ?? OfflineCacheStore();

  static const _cacheKey = 'wearsync_cached_devices_v1';
  final Dio _dio;
  final OfflineCacheStore _cacheStore;

  @override
  Future<List<WearableDevice>> listDevices() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/devices');
      final body = response.data ?? <String, dynamic>{};
      final items = body['devices'] as List<dynamic>? ?? const [];
      final maps = items.whereType<Map<String, dynamic>>().toList();
      await _cacheStore.writeList(_cacheKey, maps);
      return maps.map(WearableDevice.fromJson).toList();
    } on DioException catch (e) {
      if (isTransientNetworkError(e)) {
        final cached = await _cacheStore.readList(_cacheKey);
        if (cached != null) {
          return cached.items.map(WearableDevice.fromJson).toList();
        }
      }
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to load wearable devices.');
    }
  }

  @override
  Future<WearableDevice> getDeviceDetail(String deviceId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/devices/$deviceId',
      );
      final body = response.data ?? <String, dynamic>{};
      final rawDevice = body['device'] as Map<String, dynamic>?;
      if (rawDevice == null) {
        throw const NetworkFailure('Device payload missing from server response.');
      }
      return WearableDevice.fromJson(rawDevice);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to load device details.');
    }
  }

  @override
  Future<WearableDevice> registerDevice(CreateDeviceInput input) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/devices',
        data: input.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final rawDevice = body['device'] as Map<String, dynamic>?;
      if (rawDevice == null) {
        throw const NetworkFailure('Registered device missing from server response.');
      }
      return WearableDevice.fromJson(rawDevice);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to register wearable device.');
    }
  }

  @override
  Future<WearableDevice> reconnectDevice(String deviceId) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/devices/$deviceId',
        data: {'status': WearableStatus.connected.apiValue},
      );
      final body = response.data ?? <String, dynamic>{};
      final rawDevice = body['device'] as Map<String, dynamic>?;
      if (rawDevice == null) {
        throw const NetworkFailure('Updated device missing from server response.');
      }
      return WearableDevice.fromJson(rawDevice);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to reconnect device.');
    }
  }

  @override
  Future<WearableDevice> disconnectDevice(String deviceId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/devices/$deviceId/disconnect',
      );
      final body = response.data ?? <String, dynamic>{};
      final rawDevice = body['device'] as Map<String, dynamic>?;
      if (rawDevice == null) {
        throw const NetworkFailure('Disconnected device missing from server response.');
      }
      return WearableDevice.fromJson(rawDevice);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to disconnect device.');
    }
  }

  @override
  Future<WearableDevice> syncDevice(
    String deviceId, {
    int recordsSynced = 0,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/devices/$deviceId/sync',
        data: {
          'recordsSynced': recordsSynced,
          'status': 'SUCCESS',
        },
      );
      final body = response.data ?? <String, dynamic>{};
      final rawDevice = body['device'] as Map<String, dynamic>?;
      if (rawDevice == null) {
        throw const NetworkFailure('Synced device missing from server response.');
      }
      return WearableDevice.fromJson(rawDevice);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to synchronize wearable.');
    }
  }

  @override
  Future<void> removeDevice(String deviceId) async {
    try {
      await _dio.delete<Map<String, dynamic>>('/devices/$deviceId');
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to remove wearable device.');
    }
  }
}
