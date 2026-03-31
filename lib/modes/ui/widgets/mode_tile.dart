import 'package:flutter/material.dart';

import '../../../shared/jarvis_widgets.dart';
import '../../models/modes_models.dart';
import 'mode_tile_config.dart';

class ModeTile extends StatelessWidget {
  final ModeTileConfig config;
  final bool canExecute;
  final String? selectedDeviceId;

  final ModeBinding? binding;

  final VoidCallback? onRun;
  final VoidCallback onSetup;
  final VoidCallback? onClear;

  const ModeTile({
    super.key,
    required this.config,
    required this.canExecute,
    required this.selectedDeviceId,
    required this.binding,
    required this.onRun,
    required this.onSetup,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final hasProfile = (binding?.profileIds.isNotEmpty == true);
    final hasQuick = (binding?.steps.isNotEmpty == true);

    final titleRight = (hasProfile || hasQuick) ? 'CONFIGURED' : 'NOT SET';

    String profileName;
    final profiles = binding?.profiles ?? const <ModeProfileSummary>[];
    final profileIds = binding?.profileIds ?? const <String>[];

    if (profiles.isNotEmpty) {
      if (profiles.length == 1) {
        profileName = profiles.first.name;
      } else {
        profileName = '${profiles.first.name} +${profiles.length - 1}';
      }
    } else if (hasProfile) {
      profileName = 'Profiles: ${profileIds.length}';
    } else {
      profileName = 'No profile';
    }

    final quickPills = _buildQuickPills(binding?.steps ?? const []);

    return GestureDetector(
      onTap: (canExecute && (hasProfile || hasQuick)) ? onRun : null,
      child: NeonCard(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NeonIcon(icon: config.icon),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              config.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              config.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      NeonPill(
                        text: titleRight,
                        icon: (hasProfile || hasQuick)
                            ? Icons.check_circle
                            : Icons.link_off,
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        tooltip: 'Actions',
                        color: const Color(0xFF0B1220),
                        onSelected: (v) {
                          if (v == 'setup') onSetup();
                          if (v == 'clear' && onClear != null) onClear!();
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'setup',
                            child: Text('Set up / Change'),
                          ),
                          PopupMenuItem(
                            value: 'clear',
                            enabled: onClear != null,
                            child: const Text('Clear mode'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Profile summary
                  GlassPanel(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        NeonPill(
                          text: hasProfile ? 'PROFILES' : 'NO PROFILE',
                          icon: hasProfile ? Icons.account_tree : Icons.block,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            profileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Quick config pills
                  if (quickPills.isNotEmpty)
                    Wrap(spacing: 8, runSpacing: 8, children: quickPills)
                  else
                    const Text(
                      'No quick config',
                      style: TextStyle(color: Colors.white54),
                    ),

                  const Spacer(),

                  Row(
                    children: [
                      NeonPill(
                        text: selectedDeviceId == null
                            ? 'NO DEVICE'
                            : 'DEVICE OK',
                        icon: selectedDeviceId == null
                            ? Icons.portable_wifi_off
                            : Icons.check_circle,
                      ),
                      const Spacer(),
                      NeonButton(
                        icon: (hasProfile || hasQuick)
                            ? Icons.play_arrow_rounded
                            : Icons.tune,
                        label: (hasProfile || hasQuick) ? 'RUN' : 'SET UP',
                        onTap: (hasProfile || hasQuick)
                            ? (canExecute ? onRun : null)
                            : onSetup,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (!canExecute)
              const IgnorePointer(
                ignoring: true,
                child: TileOverlay(text: 'SELECT DEVICE'),
              ),
          ],
        ),
      ),
    );
  }
}

List<Widget> _buildQuickPills(List<ModeStep> steps) {
  bool lock = false;
  bool playPause = false;
  int? mic; // 0/1
  int? volume;

  for (final s in steps) {
    // type to String (np. "MediaPlayPause")
    final n = s.type.toLowerCase();

    if (n.contains('lock')) lock = true;
    if (n.contains('playpause') || n.contains('media')) playPause = true;
    if (n.contains('mic') && n.contains('mute')) mic = s.intValue ?? 1;
    if (n.contains('volume')) volume = s.intValue;
  }

  final pills = <Widget>[];

  if (lock) {
    pills.add(NeonPill(text: 'LOCK', icon: Icons.lock));
  }
  if (playPause) {
    pills.add(NeonPill(text: 'PLAY/PAUSE', icon: Icons.play_circle));
  }
  if (mic != null) {
    pills.add(
      NeonPill(
        text: mic == 1 ? 'MIC: MUTE' : 'MIC: UNMUTE',
        icon: Icons.mic_off,
      ),
    );
  }
  if (volume != null) {
    pills.add(NeonPill(text: 'VOL: $volume', icon: Icons.volume_up));
  }

  return pills;
}
