import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_models.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return RemoteDashboardRepository(dio: ref.watch(apiClientProvider));
});

class DashboardViewState {
  const DashboardViewState({
    this.timeframe = DashboardTimeframe.today,
    this.useDemoPreview = false,
    this.summary,
  });

  final DashboardTimeframe timeframe;
  final bool useDemoPreview;
  final DashboardSummary? summary;
}

class DashboardController extends AsyncNotifier<DashboardViewState> {
  DashboardTimeframe _timeframe = DashboardTimeframe.today;
  bool _useDemoPreview = false;

  @override
  Future<DashboardViewState> build() async {
    return _fetchCurrent();
  }

  Future<DashboardViewState> _fetchCurrent() async {
    final repo = ref.read(dashboardRepositoryProvider);
    if (_useDemoPreview) {
      return DashboardViewState(
        timeframe: _timeframe,
        useDemoPreview: true,
        summary: repo.buildDemoPreview(_timeframe),
      );
    }

    final summary = await repo.fetchSummary(_timeframe);
    return DashboardViewState(
      timeframe: _timeframe,
      useDemoPreview: false,
      summary: summary,
    );
  }

  Future<void> setTimeframe(DashboardTimeframe timeframe) async {
    if (_timeframe == timeframe) return;
    _timeframe = timeframe;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchCurrent);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchCurrent);
  }

  Future<void> toggleDemoPreview(bool enabled) async {
    _useDemoPreview = enabled;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchCurrent);
  }
}

final dashboardControllerProvider =
    AsyncNotifierProvider<DashboardController, DashboardViewState>(
  DashboardController.new,
);
