import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:universal_assistant_app/commands/ui/profile_details_page.dart';

import '../models/device_models.dart';

class RegisterDevicePage extends ConsumerStatefulWidget {
  const RegisterDevicePage({super.key});

  @override
  ConsumerState<RegisterDevicePage> createState() => _RegisterDevicePageState();
}

class _RegisterDevicePageState extends ConsumerState<RegisterDevicePage> {
  final _deviceId = TextEditingController(text: 'PC-MATEUSZ');
  final _displayName = TextEditingController(text: 'Mój komputer');
  final _platform = TextEditingController(text: 'windows');

  bool _loading = false;
  String? _error;
  RegisterDeviceResponse? _result;

  @override
  void dispose() {
    _deviceId.dispose();
    _displayName.dispose();
    _platform.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final res = await ref
          .read(devicesRepoProvider)
          .registerDevice(
            deviceId: _deviceId.text,
            displayName: _displayName.text,
            platform: _platform.text,
          );
      setState(() => _result = res);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;

    return Scaffold(
      appBar: AppBar(title: const Text('Register device')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _deviceId,
              decoration: const InputDecoration(labelText: 'DeviceId (unique)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _displayName,
              decoration: const InputDecoration(labelText: 'Display name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _platform,
              decoration: const InputDecoration(
                labelText: 'Platform (windows/android/...)',
              ),
            ),
            const SizedBox(height: 16),

            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (result != null) ...[
              const SizedBox(height: 12),
              const Text('Device registered ✅'),
              const SizedBox(height: 8),
              SelectableText('DeviceToken:\n${result.deviceToken}'),
              const SizedBox(height: 6),
              const Text('Wklej ten token do agenta (appsettings albo store).'),
            ],

            const Spacer(),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Register'),
            ),
          ],
        ),
      ),
    );
  }
}
