import '../../../core/api/api_client.dart';
import '../models/device_models.dart';

class DevicesRepository {
  final ApiClient api;
  DevicesRepository(this.api);

  Future<List<Device>> myDevices() async {
    final res = await api.dio.get('/api/devices/my');
    return (res.data as List).map((e) => Device.fromJson(e)).toList();
  }

  Future<RegisterDeviceResponse> registerDevice({
    required String deviceId,
    required String displayName,
    required String platform,
  }) async {
    final res = await api.dio.post(
      '/api/devices/register',
      data: {
        'deviceId': deviceId,
        'displayName': displayName,
        'platform': platform,
      },
    );
    return RegisterDeviceResponse.fromJson(res.data);
  }

  Future<String> lock(String deviceId) async {
    final res = await api.dio.post('/api/devices/$deviceId/actions/lock');
    return res.data['id'].toString();
  }

  Future<String> playPause(String deviceId) async {
    final res = await api.dio.post(
      '/api/devices/$deviceId/actions/media/play-pause',
    );
    return res.data['id'].toString();
  }

  Future<String> setVolume(String deviceId, int level) async {
    final res = await api.dio.post(
      '/api/devices/$deviceId/actions/volume',
      data: {'level': level},
    );
    return res.data['id'].toString();
  }

  Future<String> muteMic(String deviceId, bool mute) async {
    final res = await api.dio.post(
      '/api/devices/$deviceId/actions/mic/mute',
      data: {'mute': mute},
    );
    return res.data['id'].toString();
  }
}
