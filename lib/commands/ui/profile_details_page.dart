import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:universal_assistant_app/app.dart' show apiClientProvider;
import 'package:universal_assistant_app/commands/models/command_models.dart'
    show CommandProfile;
import 'package:universal_assistant_app/commands/ui/profile_editor_page.dart';
import 'package:universal_assistant_app/commands/ui/profiles_page.dart'
    show commandsRepoProvider, profilesProvider;
import 'package:universal_assistant_app/devices/data/devices_repository.dart'
    show DevicesRepository;
import 'package:universal_assistant_app/devices/models/device_models.dart';

final devicesRepoProvider = Provider<DevicesRepository>(
  (ref) => DevicesRepository(ref.read(apiClientProvider)),
);
final myDevicesProvider = FutureProvider<List<Device>>(
  (ref) async => ref.read(devicesRepoProvider).myDevices(),
);

final profileProvider = FutureProvider.family<CommandProfile, String>((
  ref,
  id,
) async {
  return ref.read(commandsRepoProvider).getProfile(id);
});

class ProfileDetailsPage extends ConsumerStatefulWidget {
  final String profileId;
  const ProfileDetailsPage({super.key, required this.profileId});

  @override
  ConsumerState<ProfileDetailsPage> createState() => _ProfileDetailsPageState();
}

class _ProfileDetailsPageState extends ConsumerState<ProfileDetailsPage> {
  String? _deviceId;

  @override
  Widget build(BuildContext context) {
    final asyncProfile = ref.watch(profileProvider(widget.profileId));
    final asyncDevices = ref.watch(myDevicesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile 123'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final p = await ref.read(
                profileProvider(widget.profileId).future,
              );
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProfileEditorPage(initial: p),
                ),
              );
              ref.refresh(profileProvider(widget.profileId));
              ref.refresh(profilesProvider);
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Delete profile?'),
                  content: const Text('This cannot be undone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (ok != true) return;

              await ref
                  .read(commandsRepoProvider)
                  .deleteProfile(widget.profileId);
              if (!context.mounted) return;
              ref.refresh(profilesProvider);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
