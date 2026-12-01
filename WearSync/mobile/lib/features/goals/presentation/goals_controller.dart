import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/goal_repository.dart';
import '../domain/goal_models.dart';

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) {
  return RemoteGoalsRepository(ref.watch(apiClientProvider));
});

class GoalsController extends AsyncNotifier<List<ActivityGoalItem>> {
  @override
  Future<List<ActivityGoalItem>> build() {
    return ref.read(goalsRepositoryProvider).listGoals();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(goalsRepositoryProvider).listGoals(),
    );
  }

  Future<void> createGoal(CreateGoalInput input) async {
    await ref.read(goalsRepositoryProvider).createGoal(input);
    state = await AsyncValue.guard(
      () => ref.read(goalsRepositoryProvider).listGoals(),
    );
  }

  Future<void> updateGoal(String goalId, UpdateGoalInput input) async {
    await ref.read(goalsRepositoryProvider).updateGoal(goalId, input);
    state = await AsyncValue.guard(
      () => ref.read(goalsRepositoryProvider).listGoals(),
    );
  }

  Future<void> deleteGoal(String goalId) async {
    await ref.read(goalsRepositoryProvider).deleteGoal(goalId);
    state = await AsyncValue.guard(
      () => ref.read(goalsRepositoryProvider).listGoals(),
    );
  }
}

final goalsControllerProvider =
    AsyncNotifierProvider<GoalsController, List<ActivityGoalItem>>(
  GoalsController.new,
);
