enum DeviceStatus { offline, online }

DeviceStatus deviceStatusFromInt(dynamic v) {
  // jeśli status wraca jako int (np. enum w .NET)
  if (v is int) return v == 1 ? DeviceStatus.online : DeviceStatus.offline;

  // jeśli status wraca jako string
  final s = v?.toString().toLowerCase() ?? 'offline';
  if (s.contains('online')) return DeviceStatus.online;
  return DeviceStatus.offline;
}

class Device {
  final String id;
  final String deviceId;
  final String displayName;
  final String platform;

  final DeviceStatus status;
  final DateTime? lastSeenUtc;

  bool get isOnline => status == DeviceStatus.online;

  bool get isMicMuted => micMuted == true;

  final int? volumeLevel; // NEW
  final bool? micMuted; // NEW

  Device({
    required this.id,
    required this.deviceId,
    required this.displayName,
    required this.platform,
    required this.status,
    required this.lastSeenUtc,
    required this.volumeLevel,
    required this.micMuted,
  });

  factory Device.fromJson(Map<String, dynamic> json) => Device(
    id: json['id'].toString(),
    deviceId: json['deviceId'].toString(),
    displayName: json['displayName'].toString(),
    platform: json['platform'].toString(),
    status: deviceStatusFromInt(json['status']),
    lastSeenUtc: json['lastSeenUtc'] == null
        ? null
        : DateTime.parse(json['lastSeenUtc'].toString()),
    volumeLevel: json['volumeLevel'] == null
        ? null
        : (json['volumeLevel'] as num).toInt(),
    micMuted: json['micMuted'] as bool?,
  );
}

class RegisterDeviceResponse {
  final String id;
  final String deviceId;
  final String displayName;
  final String platform;
  final String deviceToken;

  RegisterDeviceResponse({
    required this.id,
    required this.deviceId,
    required this.displayName,
    required this.platform,
    required this.deviceToken,
  });

  factory RegisterDeviceResponse.fromJson(Map<String, dynamic> json) =>
      RegisterDeviceResponse(
        id: json['id'].toString(),
        deviceId: json['deviceId'].toString(),
        displayName: json['displayName'].toString(),
        platform: json['platform'].toString(),
        deviceToken: json['deviceToken'].toString(),
      );
}
