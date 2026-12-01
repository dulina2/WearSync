/// Standardized application failure types mapped across network, storage, and wearable layers.
sealed class AppFailure {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message, {super.code});
}

final class AuthFailure extends AppFailure {
  const AuthFailure(super.message, {super.code});
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.code});
}

final class PermissionFailure extends AppFailure {
  const PermissionFailure(super.message, {super.code});
}

final class WearableFailure extends AppFailure {
  const WearableFailure(super.message, {super.code});
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message, {super.code});
}
