enum JobStatus { queued, running, succeeded, failed }

JobStatus jobStatusFromInt(int v) {
  switch (v) {
    case 1:
      return JobStatus.queued;
    case 2:
      return JobStatus.running;
    case 3:
      return JobStatus.succeeded;
    case 4:
      return JobStatus.failed;
    default:
      return JobStatus.queued;
  }
}

class ExecutionJob {
  final String id;
  final String userId;
  final String commandProfileId;
  final JobStatus status;
  final String? deviceId;
  final String? error;
  final DateTime createdUtc;

  ExecutionJob({
    required this.id,
    required this.userId,
    required this.commandProfileId,
    required this.status,
    required this.deviceId,
    required this.error,
    required this.createdUtc,
  });

  factory ExecutionJob.fromJson(Map<String, dynamic> json) => ExecutionJob(
    id: json['id'].toString(),
    userId: json['userId'].toString(),
    commandProfileId: json['commandProfileId'].toString(),
    status: jobStatusFromInt(json['status'] as int),
    deviceId: json['deviceId']?.toString(),
    error: json['error']?.toString(),
    createdUtc: DateTime.parse(json['createdUtc'].toString()),
  );
}
