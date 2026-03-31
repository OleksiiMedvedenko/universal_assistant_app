import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:universal_assistant_app/jobs/ui/jobs_page.dart'
    show jobsRepoProvider;

import '../models/job_models.dart';

class JobDetailsPage extends ConsumerStatefulWidget {
  final String jobId;
  const JobDetailsPage({super.key, required this.jobId});

  @override
  ConsumerState<JobDetailsPage> createState() => _JobDetailsPageState();
}

class _JobDetailsPageState extends ConsumerState<JobDetailsPage> {
  Timer? _timer;
  ExecutionJob? _job;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final job = await ref.read(jobsRepoProvider).getJob(widget.jobId);
      if (!mounted) return;

      setState(() {
        _job = job;
        _loading = false;
        _error = null;
      });

      if (job.status == JobStatus.succeeded || job.status == JobStatus.failed) {
        _timer?.cancel();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;

    return Scaffold(
      appBar: AppBar(title: const Text('Job details')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Text('Error: $_error')
            : job == null
            ? const Text('No data')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status: ${job.status.name}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text('JobId: ${job.id}'),
                  Text('ProfileId: ${job.commandProfileId}'),
                  Text('DeviceId: ${job.deviceId ?? "-"}'),
                  const SizedBox(height: 12),
                  if (job.error != null)
                    Text(
                      'Error: ${job.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  const SizedBox(height: 12),
                  const Text('Auto-refresh every 2s until done.'),
                ],
              ),
      ),
    );
  }
}
