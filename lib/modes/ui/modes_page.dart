import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../devices/ui/devices_page.dart';
import '../../shared/jarvis_widgets.dart';
import '../models/modes_providers.dart';
import 'widgets/mode_setup_sheet.dart';
import 'widgets/mode_tile.dart';
import 'widgets/mode_tile_config.dart';

class ModesPage extends ConsumerWidget {
  const ModesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devices = ref.watch(myDevicesProvider);
    final modes = ref.watch(modesProvider);
    final profiles = ref.watch(profilesProvider);
    final selectedDeviceId = ref.watch(selectedDeviceIdProvider);

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: JarvisBackground()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: HudHeader(
                    title: 'APP NAME // MODES',
                    subtitle: 'Mode Switcher (Work/Game/Sleep/Panic)',
                    rightWidget: const SizedBox.shrink(),
                  ),
                ),

                // Device bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: GlassPanel(
                    child: Row(
                      children: [
                        Expanded(
                          child: devices.when(
                            loading: () => const InlineLoadingBar(),
                            error: (e, _) =>
                                const InlineWarn(text: 'Devices error'),
                            data: (list) {
                              if (list.isEmpty) {
                                return const InlineWarn(
                                  text: 'No devices paired',
                                );
                              }

                              final selected =
                                  (selectedDeviceId != null &&
                                      list.any(
                                        (x) => x.deviceId == selectedDeviceId,
                                      ))
                                  ? selectedDeviceId
                                  : list.first.deviceId;

                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                final cur = ref.read(selectedDeviceIdProvider);
                                if (cur != selected) {
                                  ref
                                          .read(
                                            selectedDeviceIdProvider.notifier,
                                          )
                                          .state =
                                      selected;
                                }
                              });

                              return NeonDropdown<String>(
                                value: selected,
                                icon: Icons.computer,
                                label: 'Device',
                                items: list
                                    .map(
                                      (d) => DropdownMenuItem(
                                        value: d.deviceId,
                                        child: Text(
                                          '${d.displayName} (${d.deviceId})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) =>
                                    ref
                                            .read(
                                              selectedDeviceIdProvider.notifier,
                                            )
                                            .state =
                                        v,
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        NeonIconButton(
                          tooltip: 'Refresh',
                          icon: Icons.refresh,
                          onTap: () {
                            ref.invalidate(myDevicesProvider);
                            ref.invalidate(modesProvider);
                            ref.invalidate(profilesProvider);
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Grid
                Expanded(
                  child: modes.when(
                    loading: () => const Center(child: JarvisSpinner()),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: JarvisError(
                        title: 'Failed to load modes',
                        details: e.toString(),
                        onRetry: () => ref.invalidate(modesProvider),
                      ),
                    ),
                    data: (bindings) {
                      final map = {
                        for (final b in bindings) b.modeKey.toLowerCase(): b,
                      };

                      return profiles.when(
                        loading: () => const Center(child: JarvisSpinner()),
                        error: (e, _) => Padding(
                          padding: const EdgeInsets.all(16),
                          child: JarvisError(
                            title: 'Failed to load profiles',
                            details: e.toString(),
                            onRetry: () => ref.invalidate(profilesProvider),
                          ),
                        ),
                        data: (profileList) {
                          final canExecute =
                              selectedDeviceId != null &&
                              selectedDeviceId.isNotEmpty;

                          const tiles = <ModeTileConfig>[
                            ModeTileConfig(
                              keyName: 'work',
                              title: 'WORK',
                              subtitle: 'Focus & productivity',
                              icon: Icons.work_rounded,
                            ),
                            ModeTileConfig(
                              keyName: 'game',
                              title: 'GAME',
                              subtitle: 'Play setup',
                              icon: Icons.sports_esports_rounded,
                            ),
                            ModeTileConfig(
                              keyName: 'sleep',
                              title: 'SLEEP',
                              subtitle: 'Night routine',
                              icon: Icons.bedtime_rounded,
                            ),
                            ModeTileConfig(
                              keyName: 'panic',
                              title: 'PANIC',
                              subtitle: 'Emergency actions',
                              icon: Icons.warning_rounded,
                            ),
                          ];

                          return GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 520,
                                  mainAxisExtent: 250,
                                  mainAxisSpacing: 14,
                                  crossAxisSpacing: 14,
                                ),
                            itemCount: tiles.length,
                            itemBuilder: (context, i) {
                              final t = tiles[i];
                              final binding = map[t.keyName];

                              return ModeTile(
                                config: t,
                                canExecute: canExecute,
                                selectedDeviceId: selectedDeviceId,
                                binding: binding,
                                onRun: (!canExecute)
                                    ? null
                                    : () async {
                                        final id = await ref
                                            .read(modesRepoProvider)
                                            .runMode(
                                              t.keyName,
                                              selectedDeviceId,
                                            );

                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'MODE RUNNING: ${t.title} (job: $id)',
                                            ),
                                          ),
                                        );
                                      },
                                onSetup: () => ModeSetupSheet.open(
                                  context,
                                  ref,
                                  modeKey: t.keyName,
                                  modeTitle: t.title,
                                  existingBinding: binding,
                                  profiles: profileList,
                                ),
                                onClear: (binding == null)
                                    ? null
                                    : () async {
                                        await ref
                                            .read(modesRepoProvider)
                                            .deleteMode(t.keyName);
                                        ref.invalidate(modesProvider);
                                      },
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
