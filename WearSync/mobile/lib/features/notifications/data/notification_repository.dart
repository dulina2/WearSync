import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/notification_models.dart';

abstract interface class NotificationsRepository {
  Future<NotificationsFeedData> fetchNotifications({bool unreadOnly = false});

  Future<void> markAsRead(String notificationId);

  Future<void> markAllAsRead();

  Future<NotificationPreferences> updateSettings(
    NotificationPreferences settings,
  );
}

class RemoteNotificationsRepository implements NotificationsRepository {
  RemoteNotificationsRepository(this._dio);

  final Dio _dio;

  @override
  Future<NotificationsFeedData> fetchNotifications({
    bool unreadOnly = false,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: {'unreadOnly': unreadOnly.toString()},
      );
      final body = response.data ?? <String, dynamic>{};
      final rawItems = body['notifications'] as List<dynamic>? ?? const [];
      final rawSettings =
          body['settings'] as Map<String, dynamic>? ?? <String, dynamic>{};

      return NotificationsFeedData(
        unreadCount: (body['unreadCount'] as num?)?.toInt() ?? 0,
        settings: NotificationPreferences.fromJson(rawSettings),
        notifications: rawItems
            .whereType<Map<String, dynamic>>()
            .map(AppNotificationItem.fromJson)
            .toList(),
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to load notifications.');
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/notifications/$notificationId/read',
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to mark notification as read.');
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await _dio.post<Map<String, dynamic>>('/notifications/read-all');
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to mark all notifications as read.');
    }
  }

  @override
  Future<NotificationPreferences> updateSettings(
    NotificationPreferences settings,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/notifications/settings',
        data: settings.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['settings'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Notification settings missing.');
      }
      return NotificationPreferences.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to save notification settings.');
    }
  }
}
