import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:universal_assistant_app/app.dart' show apiClientProvider;

import '../data/jobs_repository.dart';
import '../models/job_models.dart';
import 'job_details_page.dart';

final jobsRepoProvider = Provider<JobsRepository>(
  (ref) => JobsRepository(ref.read(apiClientProvider)),
);

final myJobsProvider = FutureProvider<List<ExecutionJob>>((ref) async {
  return ref.read(jobsRepoProvider).myJobs();
});

class JobsPage extends ConsumerWidget {
  const JobsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncJobs = ref.watch(myJobsProvider);

    return asyncJobs.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (jobs) => RefreshIndicator(
        onRefresh: () async => ref.refresh(myJobsProvider),
        child: ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: jobs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final j = jobs[i];
            return ListTile(
              tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text('Job ${j.id.substring(0, 8)} • ${j.status.name}'),
              subtitle: Text(
                'ProfileId: ${j.commandProfileId.substring(0, 8)}  Device: ${j.deviceId ?? "-"}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => JobDetailsPage(jobId: j.id),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
