import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:universal_assistant_app/commands/ui/profile_details_page.dart';

import '../../../app.dart';
import '../../devices/data/devices_repository.dart';
import '../../devices/models/device_models.dart';
import '../data/commands_repository.dart';
import '../models/command_models.dart';
import 'profile_editor_page.dart';

// Providers
final commandsRepoProvider = Provider<CommandsRepository>(
  (ref) => CommandsRepository(ref.read(apiClientProvider)),
);

final devicesRepoProvider = Provider<DevicesRepository>(
  (ref) => DevicesRepository(ref.read(apiClientProvider)),
);

final profilesProvider = FutureProvider<List<CommandProfile>>((ref) async {
  return ref.read(commandsRepoProvider).myProfiles();
});

class ProfilesPage extends ConsumerStatefulWidget {
  const ProfilesPage({super.key});

  @override
  ConsumerState<ProfilesPage> createState() => _ProfilesPageState();
}

class _AudioState {
  final double volume;
  final bool micMuted;
  const _AudioState(this.volume, this.micMuted);
}

class _ProfilesPageState extends ConsumerState<ProfilesPage> {
  String? _selectedDeviceId;
  String _query = '';
  Timer? _devicesTimer;

  // UI state (optimistic) — UWAGA: nie pokazujemy ich dopóki audioLoading=true
  double _volume = 30;
  bool _uiMicMuted = false;

  // debounce + guards
  Timer? _volDebounce;
  bool _volumeDragging = false;
  int? _pendingVolume; // czekamy aż backend pokaże tę wartość
  bool? _pendingMic; // czekamy aż backend pokaże ten stan

  // cache audio per device + loading state (żeby nie migało domyślnymi wartościami)
  final Map<String, _AudioState> _audioCache = {};
  bool _audioLoading = true;

  ProviderSubscription<AsyncValue<List<Device>>>? _devicesSub;

  @override
  void initState() {
    super.initState();

    _devicesTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      ref.invalidate(myDevicesProvider);
    });

    _devicesSub = ref.listenManual<AsyncValue<List<Device>>>(myDevicesProvider, (
      prev,
      next,
    ) {
      next.whenData((list) {
        if (!mounted || list.isEmpty) return;

        final selected =
            (_selectedDeviceId != null &&
                list.any((x) => x.deviceId == _selectedDeviceId))
            ? _selectedDeviceId!
            : list.first.deviceId;

        final d = list.firstWhere((x) => x.deviceId == selected);

        bool dirty = false;
        String? newSelected;
        double? newVol;
        bool? newMic;

        // jeśli system sam podmienił selected (np. po wejściu na tab)
        if (_selectedDeviceId != selected) {
          newSelected = selected;
          dirty = true;
        }

        final serverVol = d.volumeLevel;
        final serverMic = d.micMuted;
        final hasServerAudio = serverVol != null && serverMic != null;

        if (hasServerAudio) {
          // cache
          _audioCache[selected] = _AudioState(serverVol.toDouble(), serverMic);

          // pending clean-up
          if (_pendingVolume != null && serverVol == _pendingVolume) {
            _pendingVolume = null;
          }
          if (_pendingMic != null && serverMic == _pendingMic) {
            _pendingMic = null;
          }

          // możemy zaciągnąć stan z backendu do UI?
          final canApplyVol = !_volumeDragging && _pendingVolume == null;
          final canApplyMic = _pendingMic == null;

          final cached = _audioCache[selected]!;

          // zdejmij loading gdy tylko mamy dane audio
          if (_audioLoading) {
            _audioLoading = false;
            newVol = cached.volume;
            newMic = cached.micMuted;
            dirty = true;
          }

          if (canApplyVol && _volume.round() != cached.volume.round()) {
            newVol = cached.volume;
            dirty = true;
          }

          if (canApplyMic && _uiMicMuted != cached.micMuted) {
            newMic = cached.micMuted;
            dirty = true;
          }
        } else {
          // nadal brak audio -> pokaż loading (bez pokazywania domyślnych 30/false)
          if (!_audioLoading) {
            _audioLoading = true;
            dirty = true;
          }
        }

        if (!dirty) return;

        setState(() {
          if (newSelected != null) _selectedDeviceId = newSelected;
          if (!_audioLoading) {
            if (newVol != null) _volume = newVol;
            if (newMic != null) _uiMicMuted = newMic;
          }
        });
      });
    });
  }

  @override
  void dispose() {
    _devicesSub?.close();
    _devicesTimer?.cancel();
    _volDebounce?.cancel();
    super.dispose();
  }

  Future<void> _runQuickAction(
    BuildContext context, {
    required String label,
    required Future<void> Function() call,
  }) async {
    try {
      await call();
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF0B1220),
          content: Text('SENT: $label'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF0B1220),
          content: Text('ERROR: $label — $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _selectDevice(String deviceId) {
    setState(() {
      _selectedDeviceId = deviceId;

      // reset guards przy zmianie device
      _pendingVolume = null;
      _pendingMic = null;
      _volumeDragging = false;

      final cached = _audioCache[deviceId];
      if (cached != null) {
        _volume = cached.volume;
        _uiMicMuted = cached.micMuted;
        _audioLoading = false;
      } else {
        _audioLoading = true; // nie pokazuj domyślnych wartości
      }
    });

    // dociągnij świeże dane
    ref.invalidate(myDevicesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(profilesProvider);
    final devices = ref.watch(myDevicesProvider);

    return Scaffold(
      body: Stack(
        children: [
          const _JarvisBackground(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: _HudHeader(
                    title: 'APP NAME // PROFILES',
                    subtitle: 'Description...',
                    rightWidget: _NeonButton(
                      icon: Icons.add,
                      label: 'New Profile',
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ProfileEditorPage(),
                          ),
                        );
                        ref.refresh(profilesProvider);
                      },
                    ),
                  ),
                ),

                // --- top bar ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: _GlassPanel(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: _NeonTextField(
                            hint: 'Search profiles...',
                            icon: Icons.search,
                            onChanged: (v) => setState(() => _query = v),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 4,
                          child: devices.when(
                            loading: () => const _InlineLoadingBar(),
                            error: (e, _) =>
                                const _InlineWarn(text: 'Devices error'),
                            data: (list) {
                              if (list.isEmpty) {
                                return const _InlineWarn(
                                  text: 'No devices paired',
                                );
                              }

                              final selected =
                                  (_selectedDeviceId != null &&
                                      list.any(
                                        (x) => x.deviceId == _selectedDeviceId,
                                      ))
                                  ? _selectedDeviceId!
                                  : list.first.deviceId;

                              return _NeonDropdown<String>(
                                value: selected,
                                icon: Icons.computer,
                                label: 'Device',
                                items: list
                                    .map(
                                      (d) => DropdownMenuItem(
                                        value: d.deviceId,
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 320,
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 10,
                                                height: 10,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: d.isOnline
                                                      ? const Color(0xFF00E5FF)
                                                      : Colors.white24,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${d.displayName} (${d.deviceId})',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                d.isOnline
                                                    ? 'ONLINE'
                                                    : 'OFFLINE',
                                                style: TextStyle(
                                                  color: d.isOnline
                                                      ? const Color(0xFF00E5FF)
                                                      : Colors.white38,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.8,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v == null) return;
                                  _selectDevice(v);
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        _NeonIconButton(
                          tooltip: 'Refresh',
                          icon: Icons.refresh,
                          onTap: () {
                            // przy odświeżeniu też nie pokazuj domyślnych wartości
                            setState(() => _audioLoading = true);
                            ref.refresh(myDevicesProvider);
                            ref.refresh(profilesProvider);
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // ---- QUICK ACTIONS ----
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: _GlassPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _NeonButton(
                              icon: Icons.lock,
                              label: 'LOCK',
                              onTap: _selectedDeviceId == null
                                  ? null
                                  : () => _runQuickAction(
                                      context,
                                      label: 'LOCK',
                                      call: () async {
                                        await ref
                                            .read(devicesRepoProvider)
                                            .lock(_selectedDeviceId!);
                                      },
                                    ),
                            ),
                            _NeonButton(
                              icon: Icons.play_circle_outline,
                              label: 'PLAY/PAUSE',
                              onTap: _selectedDeviceId == null
                                  ? null
                                  : () => _runQuickAction(
                                      context,
                                      label: 'PLAY/PAUSE',
                                      call: () async {
                                        await ref
                                            .read(devicesRepoProvider)
                                            .playPause(_selectedDeviceId!);
                                      },
                                    ),
                            ),

                            // MIC: jeśli audioLoading -> pokaż loader zamiast domyślnego stanu
                            if (_selectedDeviceId != null && _audioLoading)
                              const _AudioInlineLoadingChip()
                            else
                              _NeonButton(
                                icon: _uiMicMuted ? Icons.mic_off : Icons.mic,
                                label: _uiMicMuted ? 'MIC MUTED' : 'MIC ON',
                                onTap:
                                    (_selectedDeviceId == null || _audioLoading)
                                    ? null
                                    : () => _runQuickAction(
                                        context,
                                        label: _uiMicMuted
                                            ? 'UNMUTE MIC'
                                            : 'MUTE MIC',
                                        call: () async {
                                          final next = !_uiMicMuted;

                                          setState(() {
                                            _uiMicMuted = next;
                                            _pendingMic = next;
                                          });

                                          await ref
                                              .read(devicesRepoProvider)
                                              .muteMic(
                                                _selectedDeviceId!,
                                                next,
                                              );

                                          ref.invalidate(myDevicesProvider);
                                        },
                                      ),
                              ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // --- Volume slider ---
                        if (_selectedDeviceId != null && _audioLoading)
                          const _AudioLoadingRow()
                        else
                          Opacity(
                            opacity: (_selectedDeviceId == null) ? 0.45 : 1,
                            child: IgnorePointer(
                              ignoring:
                                  _selectedDeviceId == null || _audioLoading,
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.volume_down,
                                    color: Color(0xFF00E5FF),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        activeTrackColor: const Color(
                                          0xFF00E5FF,
                                        ),
                                        inactiveTrackColor: const Color(
                                          0xFF00E5FF,
                                        ).withOpacity(0.20),
                                        thumbColor: const Color(0xFF00E5FF),
                                        overlayColor: const Color(
                                          0xFF00E5FF,
                                        ).withOpacity(0.12),
                                        trackHeight: 3,
                                      ),
                                      child: Slider(
                                        value: _volume.clamp(0, 100),
                                        min: 0,
                                        max: 100,
                                        divisions: 100,
                                        label: _volume.round().toString(),
                                        onChanged: (v) {
                                          setState(() {
                                            _volumeDragging = true;
                                            _volume = v;
                                          });
                                        },
                                        onChangeEnd: (v) {
                                          setState(() {
                                            _volumeDragging = false;
                                            _pendingVolume = v.round();
                                          });

                                          _volDebounce?.cancel();
                                          _volDebounce = Timer(
                                            const Duration(milliseconds: 220),
                                            () async {
                                              if (_selectedDeviceId == null)
                                                return;

                                              await _runQuickAction(
                                                context,
                                                label: 'VOLUME ${v.round()}',
                                                call: () async {
                                                  await ref
                                                      .read(devicesRepoProvider)
                                                      .setVolume(
                                                        _selectedDeviceId!,
                                                        v.round(),
                                                      );
                                                },
                                              );

                                              ref.invalidate(myDevicesProvider);
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(
                                    width: 46,
                                    child: Text(
                                      '${_volume.round()}%',
                                      textAlign: TextAlign.right,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            color: Colors.white70,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.6,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // ---- PROFILES GRID ----
                Expanded(
                  child: profiles.when(
                    loading: () => const Center(child: _JarvisSpinner()),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: _JarvisError(
                        title: 'Failed to load profiles',
                        details: e.toString(),
                        onRetry: () => ref.refresh(profilesProvider),
                      ),
                    ),
                    data: (list) {
                      final filtered = list.where((p) {
                        if (_query.trim().isEmpty) return true;
                        final q = _query.trim().toLowerCase();
                        return p.name.toLowerCase().contains(q) ||
                            (p.description ?? '').toLowerCase().contains(q);
                      }).toList();

                      if (filtered.isEmpty) {
                        return _JarvisEmpty(
                          title: list.isEmpty
                              ? 'No profiles yet'
                              : 'No matches',
                          subtitle: list.isEmpty
                              ? 'Create your first automation profile.'
                              : 'Try another search phrase.',
                          onCreate: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ProfileEditorPage(),
                              ),
                            );
                            ref.refresh(profilesProvider);
                          },
                        );
                      }

                      final canExecute =
                          _selectedDeviceId != null &&
                          _selectedDeviceId!.isNotEmpty;

                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 420,
                              mainAxisExtent: 210,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                            ),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final p = filtered[i];

                          return _JarvisProfileTile(
                            profile: p,
                            canExecute: canExecute,
                            onRun: () async {
                              if (!p.enabled) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: Color(0xFF0B1220),
                                    content: Text(
                                      'This profile is DISABLED. Edit it to enable.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              final job = await ref
                                  .read(commandsRepoProvider)
                                  .executeProfile(
                                    p.id,
                                    deviceId: _selectedDeviceId!,
                                  );
                            },
                            onEdit: () async {
                              final full = await ref
                                  .read(commandsRepoProvider)
                                  .getProfile(p.id);
                              if (!context.mounted) return;

                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProfileEditorPage(initial: full),
                                ),
                              );
                              ref.refresh(profilesProvider);
                            },
                            onDelete: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  backgroundColor: const Color(0xFF0B1220),
                                  title: const Text('Delete profile?'),
                                  content: Text(
                                    'Profile "${p.name}" will be deleted permanently.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok != true) return;

                              await ref
                                  .read(commandsRepoProvider)
                                  .deleteProfile(p.id);
                              ref.refresh(profilesProvider);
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

// ==================== TILE (Edit zawsze dostępny + DISABLED overlay zostaje) ====================

class _JarvisProfileTile extends StatelessWidget {
  final CommandProfile profile;
  final bool canExecute;
  final VoidCallback onRun;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _JarvisProfileTile({
    required this.profile,
    required this.canExecute,
    required this.onRun,
    required this.onEdit,
    required this.onDelete,
  });

  IconData _iconFor(CommandProfile p) {
    final name = p.name.toLowerCase();
    if (name.contains('work') || name.contains('dev')) {
      return Icons.rocket_launch_rounded;
    }
    if (name.contains('music') || name.contains('spotify')) {
      return Icons.music_note_rounded;
    }
    if (name.contains('meeting') || name.contains('call')) {
      return Icons.video_call_rounded;
    }
    if (name.contains('browser') || name.contains('web')) {
      return Icons.public_rounded;
    }
    return Icons.auto_awesome_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = profile.enabled;

    return GestureDetector(
      onTap: (canExecute && enabled) ? onRun : null,
      child: _NeonCard(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _NeonIcon(icon: _iconFor(profile)),
                      const Spacer(),
                      PopupMenuButton<String>(
                        tooltip: 'Actions',
                        color: const Color(0xFF0B1220),
                        onSelected: (v) {
                          if (v == 'edit') onEdit();
                          if (v == 'delete') onDelete();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    profile.description?.isNotEmpty == true
                        ? profile.description!
                        : 'No description',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      _NeonPill(
                        text: enabled ? 'ONLINE' : 'OFFLINE',
                        icon: enabled ? Icons.power : Icons.power_off,
                      ),
                      const SizedBox(width: 8),
                      _NeonPill(
                        text: '${profile.steps.length} STEPS',
                        icon: Icons.schema_rounded,
                      ),
                      const Spacer(),
                      _NeonButton(
                        icon: Icons.play_arrow_rounded,
                        label: 'EXECUTE',
                        onTap: (canExecute && enabled) ? onRun : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // wygląd "SELECT DEVICE" jak wcześniej
            if (!canExecute)
              const IgnorePointer(
                ignoring: true,
                child: _TileOverlay(text: 'SELECT DEVICE'),
              ),

            // ✅ zachowujemy "DISABLED" overlay (ale IgnorePointer żeby nie blokował menu Edit)
            if (canExecute && !enabled)
              const IgnorePointer(
                ignoring: true,
                child: _TileOverlay(text: 'DISABLED'),
              ),
          ],
        ),
      ),
    );
  }
}

// ==================== Audio loading UI ====================

class _AudioInlineLoadingChip extends StatelessWidget {
  const _AudioInlineLoadingChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0xFF00E5FF).withOpacity(0.08),
        border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 8),
          Text(
            'AUDIO LOADING',
            style: TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioLoadingRow extends StatelessWidget {
  const _AudioLoadingRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Icon(Icons.volume_down, color: Color(0xFF00E5FF)),
        SizedBox(width: 10),
        Expanded(child: LinearProgressIndicator()),
        SizedBox(width: 10),
        SizedBox(
          width: 46,
          child: Text(
            '...',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}

// ==================== JARVIS UI (Twoje, bez zmian) ====================

class _JarvisBackground extends StatelessWidget {
  const _JarvisBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _JarvisBackgroundPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _JarvisBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF050A12);
    canvas.drawRect(Offset.zero & size, bg);

    final glow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.7, -0.8),
        radius: 1.2,
        colors: [const Color(0xFF00E5FF).withOpacity(0.12), Colors.transparent],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glow);

    final line = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.06)
      ..strokeWidth = 1;

    const step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    final hud = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.22)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(16, 16, size.width - 32, size.height - 32),
      const Radius.circular(18),
    );
    canvas.drawRRect(r, hud);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HudHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget rightWidget;

  const _HudHeader({
    required this.title,
    required this.subtitle,
    required this.rightWidget,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF00E5FF),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          rightWidget,
        ],
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _GlassPanel({
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: const Color(0xFF0B1220).withOpacity(0.65),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFF00E5FF).withOpacity(0.18),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _NeonCard extends StatelessWidget {
  final Widget child;
  const _NeonCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0B1220).withOpacity(0.92),
            const Color(0xFF0B1220).withOpacity(0.65),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF00E5FF).withOpacity(0.22),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5FF).withOpacity(0.14),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(22), child: child),
    );
  }
}

class _NeonIcon extends StatelessWidget {
  final IconData icon;
  const _NeonIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF00E5FF).withOpacity(0.10),
        border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.35)),
      ),
      child: Icon(icon, color: const Color(0xFF00E5FF)),
    );
  }
}

class _NeonPill extends StatelessWidget {
  final String text;
  final IconData icon;

  const _NeonPill({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: const Color(0xFF00E5FF).withOpacity(0.08),
        border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF00E5FF)),
          const SizedBox(width: 6),
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 0.8,
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _NeonButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _NeonButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: enabled
              ? const Color(0xFF00E5FF).withOpacity(0.10)
              : Colors.white.withOpacity(0.04),
          border: Border.all(
            color: enabled
                ? const Color(0xFF00E5FF).withOpacity(0.55)
                : Colors.white24,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withOpacity(0.18),
                    blurRadius: 16,
                  ),
                ]
              : [],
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
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                letterSpacing: 1.0,
                fontWeight: FontWeight.w900,
                color: enabled ? Colors.white : Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NeonIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _NeonIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFF00E5FF).withOpacity(0.08),
            border: Border.all(
              color: const Color(0xFF00E5FF).withOpacity(0.25),
            ),
          ),
          child: Icon(icon, color: const Color(0xFF00E5FF)),
        ),
      ),
    );
  }
}

class _NeonTextField extends StatelessWidget {
  final String hint;
  final IconData icon;
  final ValueChanged<String> onChanged;

  const _NeonTextField({
    required this.hint,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF00E5FF)),
        filled: true,
        fillColor: const Color(0xFF050A12).withOpacity(0.35),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.25),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.18),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.6),
          ),
        ),
      ),
    );
  }
}

class _NeonDropdown<T> extends StatelessWidget {
  final T value;
  final IconData icon;
  final String label;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _NeonDropdown({
    required this.value,
    required this.icon,
    required this.label,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF00E5FF)),
        labelText: label,
        filled: true,
        fillColor: const Color(0xFF050A12).withOpacity(0.35),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.25),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.18),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.6),
          ),
        ),
      ),
    );
  }
}

class _TileOverlay extends StatelessWidget {
  final String text;
  const _TileOverlay({required this.text});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF050A12).withOpacity(0.80),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: const Color(0xFF00E5FF),
            letterSpacing: 2.0,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _JarvisSpinner extends StatelessWidget {
  const _JarvisSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 46,
      height: 46,
      child: CircularProgressIndicator(strokeWidth: 3),
    );
  }
}

class _InlineLoadingBar extends StatelessWidget {
  const _InlineLoadingBar();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 48, child: LinearProgressIndicator());
  }
}

class _InlineWarn extends StatelessWidget {
  final String text;
  const _InlineWarn({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0xFF0B1220).withOpacity(0.75),
        border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white70)),
    );
  }
}

class _JarvisError extends StatelessWidget {
  final String title;
  final String details;
  final VoidCallback onRetry;

  const _JarvisError({
    required this.title,
    required this.details,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            details,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          _NeonButton(icon: Icons.refresh, label: 'RETRY', onTap: onRetry),
        ],
      ),
    );
  }
}

class _JarvisEmpty extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onCreate;

  const _JarvisEmpty({
    required this.title,
    required this.subtitle,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _GlassPanel(
        padding: const EdgeInsets.all(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 56,
                color: Color(0xFF00E5FF),
              ),
              const SizedBox(height: 10),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 14),
              _NeonButton(icon: Icons.add, label: 'CREATE', onTap: onCreate),
            ],
          ),
        ),
      ),
    );
  }
}
