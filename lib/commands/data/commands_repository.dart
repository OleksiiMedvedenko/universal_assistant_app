import '../../../core/api/api_client.dart';
import '../../jobs/models/job_models.dart';
import '../models/command_models.dart';

class CommandsRepository {
  final ApiClient api;
  CommandsRepository(this.api);

  Future<List<CommandProfile>> myProfiles() async {
    final res = await api.dio.get('/api/commands/profiles/my');
    return (res.data as List).map((e) => CommandProfile.fromJson(e)).toList();
  }

  Future<CommandProfile> getProfile(String profileId) async {
    final res = await api.dio.get('/api/commands/profiles/$profileId');
    return CommandProfile.fromJson(res.data);
  }

  Future<ExecutionJob> executeProfile(
    String profileId, {
    String? deviceId,
  }) async {
    final res = await api.dio.post(
      '/api/commands/profiles/$profileId/execute',
      data: {'deviceId': deviceId},
    );
    return ExecutionJob.fromJson(res.data);
  }

  Future<CommandProfile> createProfile({
    required String name,
    String? description,
    required bool enabled,
    required List<CommandStepDto> steps,
  }) async {
    final res = await api.dio.post(
      '/api/commands/profiles',
      data: {
        'name': name,
        'description': description,
        'enabled': enabled,
        'steps': steps.map((s) => s.toJson()).toList(),
      },
    );
    return CommandProfile.fromJson(res.data);
  }

  Future<CommandProfile> updateProfile(
    String profileId, {
    required String name,
    String? description,
    required bool enabled,
    required List<CommandStepDto> steps,
  }) async {
    final res = await api.dio.put(
      '/api/commands/profiles/$profileId',
      data: {
        'name': name,
        'description': description,
        'enabled': enabled,
        'steps': steps.map((s) => s.toJson()).toList(),
      },
    );
    return CommandProfile.fromJson(res.data);
  }

  Future<void> deleteProfile(String profileId) async {
    await api.dio.delete('/api/commands/profiles/$profileId');
  }
}
