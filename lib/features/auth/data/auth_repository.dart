import '../../../core/api/api_client.dart';

class AuthRepository {
  final ApiClient api;
  AuthRepository(this.api);

  Future<AuthResponse> login(String email, String password) async {
    final res = await api.dio.post(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    );
    return AuthResponse.fromJson(res.data);
  }

  Future<AuthResponse> register(
    String email,
    String password,
    String displayName,
  ) async {
    final res = await api.dio.post(
      '/api/auth/register',
      data: {'email': email, 'password': password, 'displayName': displayName},
    );
    return AuthResponse.fromJson(res.data);
  }
}

class AuthResponse {
  final String userId;
  final String email;
  final String displayName;
  final String accessToken;

  AuthResponse({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.accessToken,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
    userId: (json['userId'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
    displayName: (json['displayName'] ?? '').toString(),
    accessToken: (json['accessToken'] ?? '').toString(),
  );
}
