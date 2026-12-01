import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../providers/theme_provider.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/profile_repository.dart';
import '../domain/profile_models.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return RemoteProfileRepository(ref.watch(apiClientProvider));
});

class ProfileDetailsController extends AsyncNotifier<UserProfileDetails> {
  @override
  Future<UserProfileDetails> build() {
    return ref.read(profileRepositoryProvider).fetchProfile();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).fetchProfile(),
    );
  }

  Future<void> saveProfile(UpdateProfileInput input) async {
    final updated =
        await ref.read(profileRepositoryProvider).updateProfile(input);
    state = AsyncData(updated);
    await ref.read(authControllerProvider.notifier).hydrateSession();
  }
}

final profileDetailsControllerProvider =
    AsyncNotifierProvider<ProfileDetailsController, UserProfileDetails>(
  ProfileDetailsController.new,
);

class UserSettingsController extends AsyncNotifier<UserSettingsData> {
  @override
  Future<UserSettingsData> build() async {
    final settings = await ref.read(profileRepositoryProvider).fetchSettings();
    await ref.read(themeModeProvider.notifier).setThemeMode(settings.themeMode);
    return settings;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final settings =
          await ref.read(profileRepositoryProvider).fetchSettings();
      await ref
          .read(themeModeProvider.notifier)
          .setThemeMode(settings.themeMode);
      return settings;
    });
  }

  Future<void> updateSettings(UserSettingsData next) async {
    await ref.read(themeModeProvider.notifier).setThemeMode(next.themeMode);
    final saved =
        await ref.read(profileRepositoryProvider).updateSettings(next);
    state = AsyncData(saved);
  }
}

final userSettingsControllerProvider =
    AsyncNotifierProvider<UserSettingsController, UserSettingsData>(
  UserSettingsController.new,
);

class PrivacyConsentsController
    extends AsyncNotifier<List<PrivacyConsentItem>> {
  @override
  Future<List<PrivacyConsentItem>> build() {
    return ref.read(profileRepositoryProvider).listConsents();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).listConsents(),
    );
  }

  Future<void> setConsent(PrivacyConsentType type, bool granted) async {
    final updated =
        await ref.read(profileRepositoryProvider).updateConsent(type, granted);
    final current = state.valueOrNull ?? const <PrivacyConsentItem>[];
    state = AsyncData(
      current
          .map((c) => c.consentType == type ? updated : c)
          .toList(),
    );
  }

  Future<void> deleteAccount() async {
    await ref.read(profileRepositoryProvider).deleteAccount();
    await ref.read(authControllerProvider.notifier).logout();
  }
}

final privacyConsentsControllerProvider =
    AsyncNotifierProvider<PrivacyConsentsController, List<PrivacyConsentItem>>(
  PrivacyConsentsController.new,
);
