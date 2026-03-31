import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:universal_assistant_app/commands/ui/profile_details_page.dart'
    show devicesRepoProvider;

import '../models/device_models.dart';
import 'register_device_page.dart';

final myDevicesProvider = FutureProvider<List<Device>>((ref) async {
  return ref.read(devicesRepoProvider).myDevices();
});

class DevicesPage extends ConsumerWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDevices = ref.watch(myDevicesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Devices'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RegisterDevicePage()),
              );
              ref.refresh(myDevicesProvider);
            },
          ),
        ],
      ),
      body: asyncDevices.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (devices) => ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: devices.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final d = devices[i];
            return ListTile(
              tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text(d.displayName),
              subtitle: Text('${d.deviceId} • ${d.platform}'),
            );
          },
        ),
      ),
    );
  }
}
