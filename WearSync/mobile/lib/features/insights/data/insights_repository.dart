import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/insights_models.dart';

abstract interface class InsightsRepository {
  Future<InsightsDashboardData> fetchDashboard();

  Future<AiInsightSummaryItem> generateSummary({String periodType = 'WEEKLY'});

  Future<AiConversationThread> fetchConversation(String conversationId);

  Future<AiConversationThread> sendChatMessage({
    String? conversationId,
    required String message,
  });

  Future<void> deleteConversation(String conversationId);
}

class RemoteInsightsRepository implements InsightsRepository {
  RemoteInsightsRepository(this._dio);

  static const _cacheKey = 'wearsync_cached_insights_v1';
  final Dio _dio;

  @override
  Future<InsightsDashboardData> fetchDashboard() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/insights');
      final body = response.data ?? <String, dynamic>{};
      final data = InsightsDashboardData.fromJson(body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(data.toJson()));
      return data;
    } on DioException catch (e) {
      final cached = await _readCache();
      if (cached != null) {
        return cached.copyWith(isCachedOffline: true);
      }
      throw mapDioException(e);
    } catch (_) {
      final cached = await _readCache();
      if (cached != null) {
        return cached.copyWith(isCachedOffline: true);
      }
      throw const UnknownFailure('Failed to load AI insights.');
    }
  }

  Future<InsightsDashboardData?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return InsightsDashboardData.fromJson(decoded, isCachedOffline: true);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<AiInsightSummaryItem> generateSummary({
    String periodType = 'WEEKLY',
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/insights/summary',
        data: {'periodType': periodType},
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['insight'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Generated insight missing from response.');
      }
      return AiInsightSummaryItem.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to generate AI insight summary.');
    }
  }

  @override
  Future<AiConversationThread> fetchConversation(String conversationId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/insights/conversations/$conversationId',
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['conversation'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Conversation missing from response.');
      }
      return AiConversationThread.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to load conversation.');
    }
  }

  @override
  Future<AiConversationThread> sendChatMessage({
    String? conversationId,
    required String message,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/insights/chat',
        data: {
          if (conversationId != null) 'conversationId': conversationId,
          'message': message,
        },
      );
      final body = response.data ?? <String, dynamic>{};
      final conv = body['conversation'] as Map<String, dynamic>?;
      final userMsg = body['userMessage'] as Map<String, dynamic>?;
      final assistantMsg = body['assistantMessage'] as Map<String, dynamic>?;
      if (conv == null || userMsg == null || assistantMsg == null) {
        throw const NetworkFailure('Incomplete AI chat response.');
      }

      return AiConversationThread(
        id: (conv['id'] ?? '').toString(),
        title: (conv['title'] ?? 'WearSync AI Chat').toString(),
        messages: [
          AiChatMessage.fromJson(userMsg),
          AiChatMessage.fromJson(assistantMsg),
        ],
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to send message to AI Insights.');
    }
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        '/insights/conversations/$conversationId',
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to delete conversation.');
    }
  }
}
