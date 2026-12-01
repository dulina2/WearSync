/// Authenticated user summary returned by the WearSync backend.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.fullName,
    this.timezone = 'UTC',
    this.isEmailVerified = false,
  });

  final String id;
  final String email;
  final String fullName;
  final String timezone;
  final bool isEmailVerified;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['full_name'] ?? '').toString(),
      timezone: (json['timezone'] ?? 'UTC').toString(),
      isEmailVerified: (json['isEmailVerified'] ?? json['is_email_verified'] ?? false) as bool,
    );
  }
}

/// Pair of short-lived JWT access token and rotatable refresh token.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
  });

  final String accessToken;
  final String refreshToken;

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: (json['accessToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? '').toString(),
    );
  }
}

/// Registration payload submitted to POST /api/auth/register.
class RegisterRequest {
  const RegisterRequest({
    required this.fullName,
    required this.email,
    required this.password,
    required this.privacyConsentAccepted,
    this.dateOfBirth,
    this.timezone,
  });

  final String fullName;
  final String email;
  final String password;
  final bool privacyConsentAccepted;
  final DateTime? dateOfBirth;
  final String? timezone;

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'privacyConsentAccepted': privacyConsentAccepted,
      if (dateOfBirth != null)
        'dateOfBirth': dateOfBirth!.toIso8601String().split('T').first,
      if (timezone != null && timezone!.trim().isNotEmpty)
        'timezone': timezone!.trim(),
    };
  }
}

/// Auth state managed by Riverpod AuthController.
class AuthState {
  const AuthState({
    this.user,
    this.isAuthenticated = false,
    this.isLoading = false,
    this.errorMessage,
  });

  final AuthUser? user;
  final bool isAuthenticated;
  final bool isLoading;
  final String? errorMessage;

  AuthState copyWith({
    AuthUser? user,
    bool? isAuthenticated,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: user ?? this.user,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
