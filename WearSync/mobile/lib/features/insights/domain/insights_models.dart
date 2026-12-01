import '../../../core/constants/app_constants.dart';

class InsightsMetricsSnapshot {
  const InsightsMetricsSnapshot({
    required this.daysWithActivity,
    required this.totalSteps,
    required this.totalActiveMinutes,
    required this.totalDistanceMeters,
    required this.sleepNightsRecorded,
    this.avgSleepMinutes,
    this.avgHeartRateBpm,
  });

  final int daysWithActivity;
  final int totalSteps;
  final int totalActiveMinutes;
  final int totalDistanceMeters;
  final int sleepNightsRecorded;
  final int? avgSleepMinutes;
  final int? avgHeartRateBpm;

  factory InsightsMetricsSnapshot.fromJson(Map<String, dynamic> json) {
    return InsightsMetricsSnapshot(
      daysWithActivity: (json['daysWithActivity'] as num?)?.toInt() ?? 0,
      totalSteps: (json['totalSteps'] as num?)?.toInt() ?? 0,
      totalActiveMinutes: (json['totalActiveMinutes'] as num?)?.toInt() ?? 0,
      totalDistanceMeters: (json['totalDistanceMeters'] as num?)?.toInt() ?? 0,
      sleepNightsRecorded: (json['sleepNightsRecorded'] as num?)?.toInt() ?? 0,
      avgSleepMinutes: (json['avgSleepMinutes'] as num?)?.toInt(),
      avgHeartRateBpm: (json['avgHeartRateBpm'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'daysWithActivity': daysWithActivity,
        'totalSteps': totalSteps,
        'totalActiveMinutes': totalActiveMinutes,
        'totalDistanceMeters': totalDistanceMeters,
        'sleepNightsRecorded': sleepNightsRecorded,
        if (avgSleepMinutes != null) 'avgSleepMinutes': avgSleepMinutes,
        if (avgHeartRateBpm != null) 'avgHeartRateBpm': avgHeartRateBpm,
      };
}

class AiInsightSummaryItem {
  const AiInsightSummaryItem({
    required this.id,
    required this.periodType,
    required this.summaryText,
    required this.highlights,
    required this.disclaimerText,
    required this.modelName,
    required this.generatedAt,
  });

  final String id;
  final String periodType;
  final String summaryText;
  final List<String> highlights;
  final String disclaimerText;
  final String modelName;
  final DateTime generatedAt;

  factory AiInsightSummaryItem.fromJson(Map<String, dynamic> json) {
    final rawHighlights = json['highlights'] as List<dynamic>? ?? const [];
    return AiInsightSummaryItem(
      id: (json['id'] ?? '').toString(),
      periodType: (json['periodType'] ?? 'WEEKLY').toString(),
      summaryText: (json['summaryText'] ?? '').toString(),
      highlights: rawHighlights.map((e) => e.toString()).toList(),
      disclaimerText: (json['disclaimerText'] ?? AppConstants.healthDisclaimer)
          .toString(),
      modelName: (json['modelName'] ?? 'gemini-4-hydrogen').toString(),
      generatedAt: DateTime.tryParse((json['generatedAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'periodType': periodType,
        'summaryText': summaryText,
        'highlights': highlights,
        'disclaimerText': disclaimerText,
        'modelName': modelName,
        'generatedAt': generatedAt.toUtc().toIso8601String(),
      };
}

class AiConversationSummary {
  const AiConversationSummary({
    required this.id,
    required this.title,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime updatedAt;

  factory AiConversationSummary.fromJson(Map<String, dynamic> json) {
    return AiConversationSummary(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Conversation').toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

class AiChatMessage {
  const AiChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role.toUpperCase() == 'USER';

  factory AiChatMessage.fromJson(Map<String, dynamic> json) {
    return AiChatMessage(
      id: (json['id'] ?? '').toString(),
      role: (json['role'] ?? 'ASSISTANT').toString(),
      content: (json['content'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

class AiConversationThread {
  const AiConversationThread({
    required this.id,
    required this.title,
    required this.messages,
  });

  final String id;
  final String title;
  final List<AiChatMessage> messages;

  factory AiConversationThread.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'] as List<dynamic>? ?? const [];
    return AiConversationThread(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'WearSync AI Chat').toString(),
      messages: rawMsgs
          .whereType<Map<String, dynamic>>()
          .map(AiChatMessage.fromJson)
          .toList(),
    );
  }
}

class InsightsDashboardData {
  const InsightsDashboardData({
    required this.aiConsentGranted,
    required this.disclaimer,
    required this.recentMetrics,
    required this.insights,
    required this.conversations,
    this.isCachedOffline = false,
  });

  final bool aiConsentGranted;
  final String disclaimer;
  final InsightsMetricsSnapshot recentMetrics;
  final List<AiInsightSummaryItem> insights;
  final List<AiConversationSummary> conversations;
  final bool isCachedOffline;

  InsightsDashboardData copyWith({bool? isCachedOffline}) {
    return InsightsDashboardData(
      aiConsentGranted: aiConsentGranted,
      disclaimer: disclaimer,
      recentMetrics: recentMetrics,
      insights: insights,
      conversations: conversations,
      isCachedOffline: isCachedOffline ?? this.isCachedOffline,
    );
  }

  factory InsightsDashboardData.fromJson(
    Map<String, dynamic> json, {
    bool isCachedOffline = false,
  }) {
    final rawInsights = json['insights'] as List<dynamic>? ?? const [];
    final rawConvs = json['conversations'] as List<dynamic>? ?? const [];
    final rawMetrics =
        json['recentMetrics'] as Map<String, dynamic>? ?? <String, dynamic>{};

    return InsightsDashboardData(
      aiConsentGranted: (json['aiConsentGranted'] ?? true) as bool,
      disclaimer:
          (json['disclaimer'] ?? AppConstants.healthDisclaimer).toString(),
      recentMetrics: InsightsMetricsSnapshot.fromJson(rawMetrics),
      insights: rawInsights
          .whereType<Map<String, dynamic>>()
          .map(AiInsightSummaryItem.fromJson)
          .toList(),
      conversations: rawConvs
          .whereType<Map<String, dynamic>>()
          .map(AiConversationSummary.fromJson)
          .toList(),
      isCachedOffline: isCachedOffline,
    );
  }

  Map<String, dynamic> toJson() => {
        'aiConsentGranted': aiConsentGranted,
        'disclaimer': disclaimer,
        'recentMetrics': recentMetrics.toJson(),
        'insights': insights.map((i) => i.toJson()).toList(),
        'conversations': conversations.map((c) => c.toJson()).toList(),
      };
}
