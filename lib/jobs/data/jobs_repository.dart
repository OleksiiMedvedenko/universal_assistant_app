import '../../../core/api/api_client.dart';
import '../models/job_models.dart';

class JobsRepository {
  final ApiClient api;
  JobsRepository(this.api);

  Future<List<ExecutionJob>> myJobs() async {
    final res = await api.dio.get('/api/jobs/my');
    return (res.data as List).map((e) => ExecutionJob.fromJson(e)).toList();
  }

  Future<ExecutionJob> getJob(String jobId) async {
    final res = await api.dio.get('/api/jobs/$jobId');
    return ExecutionJob.fromJson(res.data);
  }
}
