import 'package:dio/dio.dart';
import 'package:universal_assistant_app/core/api/api_client.dart';
import 'package:universal_assistant_app/modes/models/modes_models.dart';

class ModesRepository {
  final ApiClient _api;
  ModesRepository(this._api);

  Future<List<ModeBinding>> getModes() async {
    final Response res = await _api.dio.get('/api/modes');

    final data = res.data;
    if (data is! List) {
      throw StateError(
        'Expected List from /api/modes, got: ${data.runtimeType}',
      );
    }

    return data
        .map((x) => ModeBinding.fromJson(x as Map<String, dynamic>))
        .toList();
  }

  /// Upsert Mode = profileId + steps (quick-config)
  /// Upsert Mode = profileId + steps (quick-config)
  Future<ModeBinding> upsertMode(
    String modeKey, {
    List<String>? profileIds,
    List<ModeStep>? steps,
  }) async {
    final payload = <String, dynamic>{};

    final ids = (profileIds ?? [])
        .map((x) => x.trim())
        .where((x) => x.isNotEmpty)
        .toList();

    if (ids.isNotEmpty) {
      payload['profileIds'] = ids;
    }

    if (steps != null && steps.isNotEmpty) {
      payload['steps'] = steps.map((s) => s.toJson()).toList();
    }

    if (payload.isEmpty) {
      throw StateError('Provide at least one setting: profileIds or steps.');
    }

    try {
      final res = await _api.dio.put('/api/modes/$modeKey', data: payload);

      final data = res.data;
      if (data is! Map<String, dynamic>) {
        throw StateError(
          'Expected Map from PUT /api/modes/$modeKey, got: ${data.runtimeType}',
        );
      }

      return ModeBinding.fromJson(data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final body = e.response?.data;
      throw StateError('PUT /api/modes/$modeKey failed ($status): $body');
    }
  }

  Future<void> deleteMode(String modeKey) async {
    await _api.dio.delete('/api/modes/$modeKey');
  }

  /// jeśli używasz endpointu run:
  Future<String> runMode(String modeKey, String deviceId) async {
    final Response res = await _api.dio.post(
      '/api/modes/$modeKey/run',
      data: {'deviceId': deviceId},
    );
    final data = res.data;
    if (data is! Map)
      throw StateError('Expected Map from POST run, got: ${data.runtimeType}');
    return data['id'] as String;
  }
}
