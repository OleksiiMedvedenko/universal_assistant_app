import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../commands/models/command_models.dart';
import '../../../commands/ui/profile_editor_page.dart';
import '../../../shared/jarvis_widgets.dart';
import '../../models/modes_models.dart';
import '../../models/modes_providers.dart';

class ModeSetupSheet {
  static Future<void> open(
    BuildContext context,
    WidgetRef ref, {
    required String modeKey,
    required String modeTitle,
    required ModeBinding? existingBinding,
    required List<CommandProfile> profiles,
  }) async {
    String query = '';

    // --- initial state from existing binding ---
    final selectedProfileIds = <String>{
      ...(existingBinding?.profileIds ?? const <String>[]),
    };

    bool lockEnabled = false;
    bool playPauseEnabled = false;

    int? micMuted; // null=no change, 0=unmute, 1=mute
    int? volumeLevel; // null=no change, 0..100

    String phase = 'BeforeProfile';

    // read existing steps
    if (existingBinding != null && existingBinding.steps.isNotEmpty) {
      phase = existingBinding.steps.first.phase;

      for (final s in existingBinding.steps) {
        final t = s.type.toLowerCase();

        if (t == 'lockworkstation') lockEnabled = true;
        if (t == 'mediaplaypause') playPauseEnabled = true;
        if (t == 'mutemic') micMuted = (s.intValue == null) ? 1 : s.intValue;
        if (t == 'setvolume') volumeLevel = s.intValue;
      }
    }

    final suggestions = profiles
        .where((p) => p.name.toLowerCase().contains(modeKey.toLowerCase()))
        .toList();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            final filtered = profiles.where((p) {
              if (query.trim().isEmpty) return true;
              final q = query.trim().toLowerCase();
              return p.name.toLowerCase().contains(q) ||
                  (p.description ?? '').toLowerCase().contains(q);
            }).toList();

            List<ModeStep> buildSteps() {
              final steps = <ModeStep>[];
              var order = 0;

              if (lockEnabled) {
                steps.add(
                  ModeStep(
                    order: order++,
                    phase: phase,
                    type: 'LockWorkstation',
                  ),
                );
              }

              if (playPauseEnabled) {
                steps.add(
                  ModeStep(
                    order: order++,
                    phase: phase,
                    type: 'MediaPlayPause',
                  ),
                );
              }

              if (micMuted != null) {
                steps.add(
                  ModeStep(
                    order: order++,
                    phase: phase,
                    type: 'MuteMic',
                    intValue: micMuted, // 0/1
                  ),
                );
              }

              if (volumeLevel != null) {
                steps.add(
                  ModeStep(
                    order: order++,
                    phase: phase,
                    type: 'SetVolume',
                    intValue: volumeLevel!.clamp(0, 100),
                  ),
                );
              }

              return steps;
            }

            Future<void> save() async {
              final steps = buildSteps();

              final ids = selectedProfileIds.toList();

              if (ids.isEmpty && steps.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Set profile(s) or at least one quick setting.',
                    ),
                  ),
                );
                return;
              }

              await ref
                  .read(modesRepoProvider)
                  .upsertMode(modeKey, profileIds: ids, steps: steps);

              ref.invalidate(modesProvider);
              if (context.mounted) Navigator.pop(context);
            }

            Future<void> clearAll() async {
              await ref.read(modesRepoProvider).deleteMode(modeKey);
              ref.invalidate(modesProvider);
              if (context.mounted) Navigator.pop(context);
            }

            Widget phasePicker() {
              return Row(
                children: [
                  Expanded(
                    child: NeonDropdown<String>(
                      value: phase,
                      icon: Icons.timeline,
                      label: 'Quick steps phase',
                      items: const [
                        DropdownMenuItem(
                          value: 'BeforeProfile',
                          child: Text('Before profile'),
                        ),
                        DropdownMenuItem(
                          value: 'AfterProfile',
                          child: Text('After profile'),
                        ),
                      ],
                      onChanged: (v) =>
                          setLocal(() => phase = v ?? 'BeforeProfile'),
                    ),
                  ),
                ],
              );
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 12,
                right: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 12,
              ),
              child: GlassPanel(
                padding: const EdgeInsets.all(14),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'SET UP: $modeTitle',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: const Color(0xFF00E5FF),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // -------- QUICK CONFIG --------
                      Text(
                        'QUICK CONFIG (RUN WITH MODE)',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white70,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),

                      phasePicker(),
                      const SizedBox(height: 10),

                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _toggleChip(
                            label: 'LOCK',
                            icon: Icons.lock,
                            enabled: lockEnabled,
                            onTap: () =>
                                setLocal(() => lockEnabled = !lockEnabled),
                          ),
                          _toggleChip(
                            label: 'PLAY/PAUSE',
                            icon: Icons.play_circle,
                            enabled: playPauseEnabled,
                            onTap: () => setLocal(
                              () => playPauseEnabled = !playPauseEnabled,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // MIC
                      GlassPanel(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(Icons.mic, color: Color(0xFF00E5FF)),
                            const SizedBox(width: 10),
                            const Expanded(child: Text('Microphone')),
                            DropdownButton<int?>(
                              value: micMuted,
                              dropdownColor: const Color(0xFF0B1220),
                              underline: const SizedBox.shrink(),
                              items: const [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text('No change'),
                                ),
                                DropdownMenuItem(value: 1, child: Text('Mute')),
                                DropdownMenuItem(
                                  value: 0,
                                  child: Text('Unmute'),
                                ),
                              ],
                              onChanged: (v) => setLocal(() => micMuted = v),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // VOLUME
                      GlassPanel(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.volume_up,
                                  color: Color(0xFF00E5FF),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(child: Text('Volume')),
                                Switch(
                                  value: volumeLevel != null,
                                  onChanged: (v) => setLocal(() {
                                    if (v) {
                                      volumeLevel ??= 35;
                                    } else {
                                      volumeLevel = null;
                                    }
                                  }),
                                ),
                              ],
                            ),
                            if (volumeLevel != null) ...[
                              Slider(
                                value: volumeLevel!.toDouble(),
                                min: 0,
                                max: 100,
                                divisions: 100,
                                onChanged: (v) => setLocal(
                                  () => volumeLevel = v.round().clamp(0, 100),
                                ),
                              ),
                              Text(
                                'LEVEL: $volumeLevel',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // -------- PROFILE BIND --------
                      Text(
                        'PROFILE (OPTIONAL)',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white70,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),

                      NeonTextField(
                        hint: 'Search profiles...',
                        icon: Icons.search,
                        onChanged: (v) => setLocal(() => query = v),
                      ),

                      const SizedBox(height: 12),

                      if (suggestions.isNotEmpty && query.trim().isEmpty) ...[
                        Text(
                          'SUGGESTED',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Colors.white70,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: suggestions.take(6).map((p) {
                            return NeonButton(
                              icon: Icons.auto_awesome_rounded,
                              label: p.name,
                              onTap: () => setLocal(() {
                                if (selectedProfileIds.contains(p.id)) {
                                  selectedProfileIds.remove(p.id);
                                } else {
                                  selectedProfileIds.add(p.id);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                      ],

                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 320),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              Divider(color: Colors.white.withOpacity(0.08)),
                          itemBuilder: (_, i) {
                            final p = filtered[i];
                            final selected = selectedProfileIds.contains(p.id);

                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                p.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: selected
                                      ? const Color(0xFF00E5FF)
                                      : Colors.white,
                                ),
                              ),
                              subtitle: Text(
                                p.description?.isNotEmpty == true
                                    ? p.description!
                                    : 'No description',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70),
                              ),
                              trailing: NeonButton(
                                icon: selected ? Icons.check : Icons.link,
                                label: selected ? 'SELECTED' : 'SELECT',
                                onTap: () => setLocal(() {
                                  if (selected) {
                                    selectedProfileIds.remove(p.id);
                                  } else {
                                    selectedProfileIds.add(p.id);
                                  }
                                }),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          NeonButton(
                            icon: Icons.delete,
                            label: 'CLEAR MODE',
                            onTap: clearAll,
                          ),
                          const Spacer(),
                          NeonButton(
                            icon: Icons.add,
                            label: 'NEW PROFILE',
                            onTap: () async {
                              Navigator.pop(context);
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const ProfileEditorPage(),
                                ),
                              );
                              ref.invalidate(profilesProvider);
                            },
                          ),
                          const SizedBox(width: 10),
                          NeonButton(
                            icon: Icons.save,
                            label: 'SAVE',
                            onTap: save,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

Widget _toggleChip({
  required String label,
  required IconData icon,
  required bool enabled,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(999),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: enabled
            ? const Color(0xFF00E5FF).withOpacity(0.12)
            : Colors.white.withOpacity(0.04),
        border: Border.all(
          color: enabled
              ? const Color(0xFF00E5FF).withOpacity(0.55)
              : Colors.white24,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 18,
            color: enabled ? const Color(0xFF00E5FF) : Colors.white54,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: enabled ? Colors.white : Colors.white54,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    ),
  );
}
