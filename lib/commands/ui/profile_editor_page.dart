// lib/commands/ui/profile_editor_page.dart

import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/jarvis_widgets.dart';
import '../models/command_models.dart';
import 'profiles_page.dart';

class ProfileEditorPage extends ConsumerStatefulWidget {
  final CommandProfile? initial;
  const ProfileEditorPage({super.key, this.initial});

  bool get isEdit => initial != null;

  @override
  ConsumerState<ProfileEditorPage> createState() => _ProfileEditorPageState();
}

class _TypeSection {
  final String title;
  final List<CommandStepType> types;
  const _TypeSection(this.title, this.types);
}

class _ProfileEditorPageState extends ConsumerState<ProfileEditorPage> {
  late final TextEditingController _name;
  late final TextEditingController _desc;
  bool _enabled = true;

  final List<_StepItem> _items = [];
  final Map<String, TextEditingController> _controllers = {};

  bool _loading = false;
  String? _error;

  final _rnd = Random();

  // cursor podczas drag
  bool _isDragging = false;

  bool get _isDesktopLike {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  bool get _canPickExe {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  String _newKey() =>
      '${DateTime.now().microsecondsSinceEpoch}_${_rnd.nextInt(2147483647)}';

  TextEditingController _ctrl(String stepKey, String field, String initial) {
    final k = '$stepKey:$field';
    final existing = _controllers[k];
    if (existing != null) return existing;

    final c = TextEditingController(text: initial);
    _controllers[k] = c;
    return c;
  }

  void _disposeStepControllers(String stepKey) {
    final keys = _controllers.keys
        .where((k) => k.startsWith('$stepKey:'))
        .toList();
    for (final k in keys) {
      _controllers[k]?.dispose();
      _controllers.remove(k);
    }
  }

  // ======= TYPE PICKER (grouped + search) =======

  List<_TypeSection> get _typeSections => [
    _TypeSection('Launch / Open', [
      CommandStepType.startProgram,
      CommandStepType.startProgramByName,
      CommandStepType.openUrl,
    ]),
    _TypeSection('Timing', [CommandStepType.waitMs]),
    _TypeSection('Audio / Media', [
      CommandStepType.setVolume,
      CommandStepType.mediaPlayPause,
      CommandStepType.muteMic,
    ]),
    _TypeSection('System', [CommandStepType.lockWorkstation]),
    _TypeSection('Processes / Windows', [
      CommandStepType.closeProcess,
      CommandStepType.killProcess,
      CommandStepType.closeWindowByTitle,
      CommandStepType.killByNameContains,
    ]),
  ];

  Future<CommandStepType?> _showTypePicker(CommandStepType current) async {
    return showModalBottomSheet<CommandStepType>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B1220),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        String q = '';

        bool allowed(CommandStepType t) => _allowedTypes.contains(t);

        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final query = q.trim().toLowerCase();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 14,
                  bottom: 16 + MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Choose step type',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (v) => setSheet(() => q = v),
                      decoration: _jarvisInput(
                        label: 'Search',
                        icon: Icons.search_rounded,
                        helper: 'Type e.g. "volume", "start", "kill"...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final section in _typeSections) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                              child: Text(
                                section.title.toUpperCase(),
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: const Color(0xFF00E5FF),
                                      letterSpacing: 1.8,
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                            ),
                            for (final t in section.types)
                              if (allowed(t))
                                if (query.isEmpty ||
                                    _typeLabel(t).toLowerCase().contains(query))
                                  ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    leading: Icon(
                                      _typeIcon(t),
                                      color: _accentForType(t),
                                    ),
                                    title: Text(
                                      _typeLabel(t),
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                    subtitle: _typeSubtitle(t),
                                    trailing: (t == current)
                                        ? const Icon(
                                            Icons.check_rounded,
                                            color: Color(0xFF2EE6A6),
                                          )
                                        : null,
                                    onTap: () => Navigator.of(ctx).pop(t),
                                  ),
                          ],
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget? _typeSubtitle(CommandStepType t) {
    switch (t) {
      case CommandStepType.startProgram:
        return const Text(
          'Run executable by full path (.exe)',
          style: TextStyle(color: Colors.white60),
        );
      case CommandStepType.startProgramByName:
        return const Text(
          'Run by app/process name (no file picker)',
          style: TextStyle(color: Colors.white60),
        );
      case CommandStepType.killProcess:
        return const Text(
          'Hard kill (force)',
          style: TextStyle(color: Colors.white60),
        );
      case CommandStepType.closeProcess:
        return const Text(
          'Gentle close (try to exit normally)',
          style: TextStyle(color: Colors.white60),
        );
      default:
        return null;
    }
  }

  // UI labels
  String _typeLabel(CommandStepType t) {
    switch (t) {
      case CommandStepType.startProgram:
        return 'Start program';
      case CommandStepType.startProgramByName:
        return 'Start program (by name)';
      case CommandStepType.openUrl:
        return 'Open URL';
      case CommandStepType.waitMs:
        return 'Wait (ms)';
      case CommandStepType.setVolume:
        return 'Set volume (0..100)';
      case CommandStepType.mediaPlayPause:
        return 'Media Play/Pause';
      case CommandStepType.muteMic:
        return 'Mute mic (0/1)';
      case CommandStepType.lockWorkstation:
        return 'Lock workstation';
      case CommandStepType.wakePc:
        return 'Wake PC (not supported)';
      case CommandStepType.runProfile:
        return 'Run profile (not supported)';
      case CommandStepType.closeProcess:
        return 'Close process (gentle)';
      case CommandStepType.killProcess:
        return 'Kill process (hard)';
      case CommandStepType.closeWindowByTitle:
        return 'Close window by title';
      case CommandStepType.killByNameContains:
        return 'Kill by name contains';
    }
  }

  // Agent support
  bool _agentSupports(CommandStepType t) {
    switch (t) {
      case CommandStepType.wakePc:
      case CommandStepType.runProfile:
        return false;
      default:
        return true;
    }
  }

  List<CommandStepType> get _allowedTypes =>
      CommandStepType.values.where(_agentSupports).toList();

  IconData _typeIcon(CommandStepType t) {
    switch (t) {
      case CommandStepType.startProgram:
        return Icons.rocket_launch_rounded;
      case CommandStepType.startProgramByName:
        return Icons.apps_rounded;
      case CommandStepType.openUrl:
        return Icons.public_rounded;
      case CommandStepType.waitMs:
        return Icons.timer_rounded;
      case CommandStepType.setVolume:
        return Icons.volume_up_rounded;
      case CommandStepType.mediaPlayPause:
        return Icons.play_circle_outline_rounded;
      case CommandStepType.muteMic:
        return Icons.mic_off_rounded;
      case CommandStepType.lockWorkstation:
        return Icons.lock_rounded;
      case CommandStepType.closeProcess:
        return Icons.close_rounded;
      case CommandStepType.killProcess:
        return Icons.stop_circle_rounded;
      case CommandStepType.closeWindowByTitle:
        return Icons.tab_rounded;
      case CommandStepType.killByNameContains:
        return Icons.cancel_presentation_rounded;
      case CommandStepType.wakePc:
        return Icons.bolt_rounded;
      case CommandStepType.runProfile:
        return Icons.playlist_play_rounded;
    }
  }

  Color _accentForType(CommandStepType t) {
    switch (t) {
      case CommandStepType.waitMs:
        return const Color(0xFF00E5FF);
      case CommandStepType.startProgram:
        return const Color(0xFF00E5FF);
      case CommandStepType.startProgramByName:
        return const Color(0xFF00E5FF);
      case CommandStepType.openUrl:
        return const Color(0xFF2EE6A6);
      case CommandStepType.setVolume:
        return const Color(0xFF7C4DFF);
      case CommandStepType.mediaPlayPause:
        return const Color(0xFFFFC107);
      case CommandStepType.muteMic:
        return const Color(0xFFFF4081);
      case CommandStepType.lockWorkstation:
        return const Color(0xFFFFB74D);
      case CommandStepType.closeProcess:
        return const Color(0xFFFFC107);
      case CommandStepType.killProcess:
        return const Color(0xFFFF5252);
      case CommandStepType.closeWindowByTitle:
        return const Color(0xFF40C4FF);
      case CommandStepType.killByNameContains:
        return const Color(0xFFFF5252);
      case CommandStepType.wakePc:
      case CommandStepType.runProfile:
        return const Color(0xFF9E9E9E);
    }
  }

  InputDecoration _jarvisInput({
    required String label,
    required IconData icon,
    String? helper,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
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
        borderSide: BorderSide(color: const Color(0xFF00E5FF).withOpacity(0.6)),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    final p = widget.initial;

    _name = TextEditingController(text: p?.name ?? '');
    _desc = TextEditingController(text: p?.description ?? '');
    _enabled = p?.enabled ?? true;

    if (p != null) {
      for (final s in p.steps..sort((a, b) => a.order.compareTo(b.order))) {
        _items.add(_StepItem.fromDto(_newKey(), s));
      }
    }

    if (_items.isEmpty) {
      _items.add(
        _StepItem(
          key: _newKey(),
          type: CommandStepType.waitMs,
          target: '',
          args: '',
          intValue: 500,
        ),
      );
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    super.dispose();
  }

  void _addStep() {
    setState(() {
      _items.add(
        _StepItem(
          key: _newKey(),
          type: CommandStepType.startProgram,
          target: '',
          args: '',
          intValue: 0,
        ),
      );
    });
  }

  Future<void> _pickExe(int index) async {
    if (!_canPickExe) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['exe'],
      withData: false,
    );

    if (result == null) return;
    final path = result.files.single.path;
    if (path == null || path.isEmpty) return;

    final item = _items[index];
    final tc = _ctrl(item.key, 'target', item.target);
    tc.text = path;

    setState(() {
      item.target = path;
    });
  }

  String? _validate() {
    if (_name.text.trim().isEmpty) return 'Name is required.';

    for (var i = 0; i < _items.length; i++) {
      final s = _items[i];

      if (!_agentSupports(s.type)) {
        return 'Step ${i + 1}: ${_typeLabel(s.type)} is not supported by agent yet.';
      }

      switch (s.type) {
        case CommandStepType.startProgram:
          if (s.target.trim().isEmpty) {
            return 'Step ${i + 1}: Exe path is required.';
          }
          break;

        case CommandStepType.startProgramByName:
          if (s.target.trim().isEmpty) {
            return 'Step ${i + 1}: Program name is required.';
          }
          break;

        case CommandStepType.openUrl:
          final u = s.target.trim();
          if (u.isEmpty) return 'Step ${i + 1}: URL is required.';
          if (!(u.startsWith('http://') || u.startsWith('https://'))) {
            return 'Step ${i + 1}: URL should start with http:// or https://';
          }
          break;

        case CommandStepType.waitMs:
          if (s.intValue < 0) {
            return 'Step ${i + 1}: Milliseconds must be >= 0.';
          }
          break;

        case CommandStepType.setVolume:
          if (s.intValue < 0 || s.intValue > 100) {
            return 'Step ${i + 1}: Volume must be 0..100.';
          }
          break;

        case CommandStepType.muteMic:
          if (!(s.intValue == 0 || s.intValue == 1)) {
            return 'Step ${i + 1}: Mic mute must be 0 (unmute) or 1 (mute).';
          }
          break;

        case CommandStepType.mediaPlayPause:
        case CommandStepType.lockWorkstation:
          break;

        case CommandStepType.closeProcess:
        case CommandStepType.killProcess:
        case CommandStepType.closeWindowByTitle:
        case CommandStepType.killByNameContains:
          if (s.target.trim().isEmpty) {
            return 'Step ${i + 1}: Target is required.';
          }
          break;

        case CommandStepType.wakePc:
        case CommandStepType.runProfile:
          return 'Step ${i + 1}: ${_typeLabel(s.type)} is not supported by agent yet.';
      }
    }

    return null;
  }

  List<CommandStepDto> _toDtos() {
    return List.generate(_items.length, (i) {
      final s = _items[i];

      switch (s.type) {
        case CommandStepType.startProgram:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: s.target.trim(),
            args: s.args.trim().isEmpty ? null : s.args.trim(),
            intValue: null,
          );

        case CommandStepType.startProgramByName:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: s.target.trim(),
            args: s.args.trim().isEmpty ? null : s.args.trim(),
            intValue: null,
          );

        case CommandStepType.openUrl:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: s.target.trim(),
            args: null,
            intValue: null,
          );

        case CommandStepType.waitMs:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: null,
            args: null,
            intValue: s.intValue,
          );

        case CommandStepType.setVolume:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: null,
            args: null,
            intValue: s.intValue.clamp(0, 100),
          );

        case CommandStepType.muteMic:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: null,
            args: null,
            intValue: (s.intValue == 1) ? 1 : 0,
          );

        case CommandStepType.mediaPlayPause:
        case CommandStepType.lockWorkstation:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: null,
            args: null,
            intValue: null,
          );

        case CommandStepType.closeProcess:
        case CommandStepType.killProcess:
        case CommandStepType.closeWindowByTitle:
        case CommandStepType.killByNameContains:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: s.target.trim(),
            args: null,
            intValue: null,
          );

        case CommandStepType.wakePc:
        case CommandStepType.runProfile:
          return CommandStepDto(
            order: i,
            type: s.type,
            target: s.target.trim().isEmpty ? null : s.target.trim(),
            args: null,
            intValue: null,
          );
      }
    });
  }

  Future<void> _save() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final msg = _validate();
      if (msg != null) throw Exception(msg);

      final steps = _toDtos();

      if (widget.isEdit) {
        await ref
            .read(commandsRepoProvider)
            .updateProfile(
              widget.initial!.id,
              name: _name.text.trim(),
              description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
              enabled: _enabled,
              steps: steps,
            );
      } else {
        await ref
            .read(commandsRepoProvider)
            .createProfile(
              name: _name.text.trim(),
              description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
              enabled: _enabled,
              steps: steps,
            );
      }

      if (!mounted) return;
      ref.refresh(profilesProvider);
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onTypeChanged(int index, CommandStepType newType) {
    final item = _items[index];

    setState(() {
      item.type = newType;

      switch (newType) {
        case CommandStepType.waitMs:
          item.intValue = item.intValue <= 0 ? 500 : item.intValue;
          item.target = '';
          item.args = '';
          break;

        case CommandStepType.openUrl:
          item.target = item.target.isEmpty ? 'https://' : item.target;
          item.args = '';
          item.intValue = 0;
          break;

        case CommandStepType.startProgram:
          item.intValue = 0;
          break;

        case CommandStepType.startProgramByName:
          item.intValue = 0;
          // target = nazwa programu, args zostaje opcjonalne
          break;

        case CommandStepType.setVolume:
          item.intValue = (item.intValue <= 0) ? 35 : item.intValue;
          item.target = '';
          item.args = '';
          break;

        case CommandStepType.muteMic:
          item.intValue = (item.intValue == 0 || item.intValue == 1)
              ? item.intValue
              : 1;
          item.target = '';
          item.args = '';
          break;

        case CommandStepType.mediaPlayPause:
        case CommandStepType.lockWorkstation:
          item.target = '';
          item.args = '';
          item.intValue = 0;
          break;

        case CommandStepType.closeProcess:
        case CommandStepType.killProcess:
        case CommandStepType.closeWindowByTitle:
        case CommandStepType.killByNameContains:
          item.args = '';
          item.intValue = 0;
          break;

        case CommandStepType.wakePc:
        case CommandStepType.runProfile:
          item.args = '';
          item.intValue = 0;
          break;
      }

      _ctrl(item.key, 'target', item.target).text = item.target;
      _ctrl(item.key, 'args', item.args).text = item.args;
      _ctrl(item.key, 'int', item.intValue.toString()).text = item.intValue
          .toString();
    });
  }

  void _deleteStep(int index) {
    final item = _items.removeAt(index);
    _disposeStepControllers(item.key);
    setState(() {});
  }

  Widget _stepHeader(int index, _StepItem s) {
    final accent = _accentForType(s.type);

    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: accent.withOpacity(0.12),
            border: Border.all(color: accent.withOpacity(0.35)),
          ),
          child: Icon(_typeIcon(s.type), color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'STEP ${index + 1}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w900,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _typeLabel(s.type),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        NeonIconButton(
          tooltip: 'Delete step',
          icon: Icons.delete_outline_rounded,
          onTap: _loading ? () {} : () => _deleteStep(index),
        ),
      ],
    );
  }

  // >>> Replaced dropdown with grouped picker
  Widget _stepTypePicker(int index, _StepItem s) {
    final accent = _accentForType(s.type);

    return InkWell(
      onTap: _loading
          ? null
          : () async {
              final picked = await _showTypePicker(s.type);
              if (picked == null) return;
              _onTypeChanged(index, picked);
            },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: const Color(0xFF050A12).withOpacity(0.35),
          border: Border.all(color: accent.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.tune_rounded, color: Color(0xFF00E5FF)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _typeLabel(s.type),
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white70,
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepBody(int index, _StepItem s) {
    final targetCtrl = _ctrl(s.key, 'target', s.target);
    final argsCtrl = _ctrl(s.key, 'args', s.args);
    final intCtrl = _ctrl(s.key, 'int', s.intValue.toString());

    Widget jarvisTextField({
      required TextEditingController controller,
      required String label,
      required IconData icon,
      String? helper,
      TextInputType? keyboardType,
      required ValueChanged<String> onChanged,
    }) {
      return TextField(
        controller: controller,
        keyboardType: keyboardType,
        onChanged: onChanged,
        decoration: _jarvisInput(label: label, icon: icon, helper: helper),
      );
    }

    Widget exeTargetField({required String label}) {
      return Row(
        children: [
          Expanded(
            child: jarvisTextField(
              controller: targetCtrl,
              label: label,
              icon: Icons.folder_open_rounded,
              onChanged: (v) => s.target = v,
            ),
          ),
          const SizedBox(width: 10),
          NeonIconButton(
            tooltip: _canPickExe
                ? 'Choose .exe'
                : 'Browse is not available on Web',
            icon: Icons.folder_open_rounded,
            onTap: (_loading || !_canPickExe) ? () {} : () => _pickExe(index),
          ),
        ],
      );
    }

    switch (s.type) {
      case CommandStepType.startProgram:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            exeTargetField(label: 'Exe path'),
            const SizedBox(height: 10),
            jarvisTextField(
              controller: argsCtrl,
              label: 'Args (optional)',
              icon: Icons.terminal_rounded,
              onChanged: (v) => s.args = v,
            ),
          ],
        );

      case CommandStepType.startProgramByName:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            jarvisTextField(
              controller: targetCtrl,
              label: 'Program name',
              icon: Icons.apps_rounded,
              helper: 'e.g. notepad, chrome, discord, powershell',
              onChanged: (v) => s.target = v,
            ),
            const SizedBox(height: 10),
            jarvisTextField(
              controller: argsCtrl,
              label: 'Args (optional)',
              icon: Icons.terminal_rounded,
              onChanged: (v) => s.args = v,
            ),
          ],
        );

      case CommandStepType.openUrl:
        return jarvisTextField(
          controller: targetCtrl,
          label: 'URL',
          icon: Icons.public_rounded,
          helper: 'https://...',
          onChanged: (v) => s.target = v,
        );

      case CommandStepType.waitMs:
        return jarvisTextField(
          controller: intCtrl,
          label: 'Milliseconds',
          icon: Icons.timer_rounded,
          keyboardType: TextInputType.number,
          onChanged: (v) => s.intValue = int.tryParse(v) ?? 0,
        );

      case CommandStepType.setVolume:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: jarvisTextField(
                    controller: intCtrl,
                    label: 'Volume (0..100)',
                    icon: Icons.volume_up_rounded,
                    keyboardType: TextInputType.number,
                    onChanged: (v) => s.intValue = int.tryParse(v) ?? 0,
                  ),
                ),
                const SizedBox(width: 12),
                NeonPill(
                  text: '${s.intValue.clamp(0, 100)}%',
                  icon: Icons.graphic_eq_rounded,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Slider(
              value: s.intValue.clamp(0, 100).toDouble(),
              min: 0,
              max: 100,
              onChanged: _loading
                  ? null
                  : (v) {
                      setState(() {
                        s.intValue = v.round();
                        _ctrl(s.key, 'int', s.intValue.toString()).text = s
                            .intValue
                            .toString();
                      });
                    },
            ),
          ],
        );

      case CommandStepType.muteMic:
        return Row(
          children: [
            Expanded(
              child: NeonDropdown<int>(
                value: (s.intValue == 0) ? 0 : 1,
                icon: Icons.mic_off_rounded,
                label: 'Mic',
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Mute')),
                  DropdownMenuItem(value: 0, child: Text('Unmute')),
                ],
                onChanged: _loading
                    ? (_) {}
                    : (v) {
                        if (v == null) return;
                        setState(() {
                          s.intValue = v;
                          _ctrl(s.key, 'int', s.intValue.toString()).text = s
                              .intValue
                              .toString();
                        });
                      },
              ),
            ),
            const SizedBox(width: 12),
            NeonPill(
              text: (s.intValue == 1) ? 'MUTED' : 'LIVE',
              icon: (s.intValue == 1)
                  ? Icons.mic_off_rounded
                  : Icons.mic_rounded,
            ),
          ],
        );

      case CommandStepType.mediaPlayPause:
      case CommandStepType.lockWorkstation:
        return Row(
          children: const [
            Icon(Icons.info_outline_rounded, color: Color(0xFF00E5FF)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'No parameters for this step.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        );

      case CommandStepType.closeProcess:
      case CommandStepType.killProcess:
        return exeTargetField(label: 'Target (exe / process / full path)');

      case CommandStepType.closeWindowByTitle:
        return jarvisTextField(
          controller: targetCtrl,
          label: 'Window title contains...',
          icon: Icons.tab_rounded,
          onChanged: (v) => s.target = v,
        );

      case CommandStepType.killByNameContains:
        return jarvisTextField(
          controller: targetCtrl,
          label: 'Process name contains...',
          icon: Icons.cancel_presentation_rounded,
          onChanged: (v) => s.target = v,
        );

      case CommandStepType.wakePc:
      case CommandStepType.runProfile:
        return const InlineWarn(text: 'Not supported by agent yet.');
    }
  }

  Widget _stepCard(int i, _StepItem s) {
    final accent = _accentForType(s.type);

    final card = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF0B1220).withOpacity(0.92),
                accent.withOpacity(0.06),
                const Color(0xFF0B1220).withOpacity(0.70),
              ],
            ),
            border: Border.all(color: accent.withOpacity(0.22), width: 1),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(0.10),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(width: 5, color: accent.withOpacity(0.65)),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _stepHeader(i, s),
                    const SizedBox(height: 12),
                    _stepTypePicker(i, s),
                    const SizedBox(height: 12),
                    _stepBody(i, s),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: NeonPill(
                        text: _isDesktopLike ? 'DRAG' : 'HOLD & DRAG',
                        icon: Icons.drag_indicator_rounded,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final wrappedWithCursor = MouseRegion(
      cursor: _loading
          ? SystemMouseCursors.basic
          : (_isDragging
                ? SystemMouseCursors.grabbing
                : SystemMouseCursors.click),
      child: card,
    );

    final listener = _isDesktopLike
        ? ReorderableDragStartListener(
            key: ValueKey(s.key),
            index: i,
            child: wrappedWithCursor,
          )
        : ReorderableDelayedDragStartListener(
            key: ValueKey(s.key),
            index: i,
            child: wrappedWithCursor,
          );

    return listener;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEdit
        ? 'APP NAME // EDIT PROFILE'
        : 'APP NAME // CREATE PROFILE';
    final subtitle = widget.isEdit
        ? 'Modify automation profile & steps'
        : 'Create a new automation profile';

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
                    title: title,
                    subtitle: subtitle,
                    rightWidget: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NeonIconButton(
                          tooltip: 'Back',
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 10),
                        NeonButton(
                          icon: Icons.save_rounded,
                          label: _loading ? 'SAVING...' : 'SAVE',
                          onTap: _loading ? null : _save,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: [
                        GlassPanel(
                          child: Column(
                            children: [
                              const SizedBox(height: 10),
                              TextField(
                                controller: _name,
                                decoration: _jarvisInput(
                                  label: 'Profile name',
                                  icon: Icons.badge_rounded,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _desc,
                                decoration: _jarvisInput(
                                  label: 'Description (optional)',
                                  icon: Icons.notes_rounded,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: SwitchListTile(
                                      value: _enabled,
                                      onChanged: _loading
                                          ? null
                                          : (v) => setState(() => _enabled = v),
                                      title: const Text(
                                        'Enabled',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      subtitle: const Text(
                                        'Allow execution',
                                        style: TextStyle(color: Colors.white60),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  NeonPill(
                                    text: _enabled ? 'ACTIVE' : 'DISABLED',
                                    icon: _enabled
                                        ? Icons.check_circle_rounded
                                        : Icons.pause_circle_rounded,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          InlineWarn(text: _error!),
                        ],
                        const SizedBox(height: 14),
                        GlassPanel(
                          child: Row(
                            children: [
                              Text(
                                'STEPS',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: const Color(0xFF00E5FF),
                                      letterSpacing: 2,
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                              const Spacer(),
                              NeonButton(
                                icon: Icons.add_rounded,
                                label: 'ADD STEP',
                                onTap: _loading ? null : _addStep,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        ReorderableListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _items.length,
                          buildDefaultDragHandles: false,
                          onReorderStart: (_) {
                            if (!_loading) setState(() => _isDragging = true);
                          },
                          onReorderEnd: (_) {
                            if (mounted) setState(() => _isDragging = false);
                          },
                          onReorder: _loading
                              ? (_, __) {}
                              : (oldIndex, newIndex) {
                                  setState(() {
                                    if (newIndex > oldIndex) newIndex--;
                                    final item = _items.removeAt(oldIndex);
                                    _items.insert(newIndex, item);
                                  });
                                },
                          itemBuilder: (context, i) {
                            final s = _items[i];
                            return _stepCard(i, s);
                          },
                        ),
                        const SizedBox(height: 12),
                        GlassPanel(
                          child: Row(
                            children: [
                              Expanded(
                                child: NeonButton(
                                  icon: Icons.save_rounded,
                                  label: _loading
                                      ? 'SAVING...'
                                      : 'SAVE PROFILE',
                                  onTap: _loading ? null : _save,
                                ),
                              ),
                              const SizedBox(width: 12),
                              NeonIconButton(
                                tooltip: 'Reset error',
                                icon: Icons.cleaning_services_rounded,
                                onTap: () => setState(() => _error = null),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_loading) const InlineLoadingBar(),
                      ],
                    ),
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

class _StepItem {
  final String key;
  CommandStepType type;
  String target;
  String args;
  int intValue;

  _StepItem({
    required this.key,
    required this.type,
    required this.target,
    required this.args,
    required this.intValue,
  });

  factory _StepItem.fromDto(String key, CommandStepDto dto) {
    switch (dto.type) {
      case CommandStepType.startProgram:
        return _StepItem(
          key: key,
          type: dto.type,
          target: dto.target ?? '',
          args: dto.args ?? '',
          intValue: 0,
        );

      case CommandStepType.startProgramByName:
        return _StepItem(
          key: key,
          type: dto.type,
          target: dto.target ?? '',
          args: dto.args ?? '',
          intValue: 0,
        );

      case CommandStepType.openUrl:
        return _StepItem(
          key: key,
          type: dto.type,
          target: dto.target ?? '',
          args: '',
          intValue: 0,
        );

      case CommandStepType.waitMs:
        return _StepItem(
          key: key,
          type: dto.type,
          target: '',
          args: '',
          intValue: dto.intValue ?? 500,
        );

      case CommandStepType.setVolume:
        return _StepItem(
          key: key,
          type: dto.type,
          target: '',
          args: '',
          intValue: dto.intValue ?? 35,
        );

      case CommandStepType.muteMic:
        return _StepItem(
          key: key,
          type: dto.type,
          target: '',
          args: '',
          intValue: dto.intValue ?? 1,
        );

      case CommandStepType.mediaPlayPause:
      case CommandStepType.lockWorkstation:
        return _StepItem(
          key: key,
          type: dto.type,
          target: '',
          args: '',
          intValue: 0,
        );

      case CommandStepType.closeProcess:
      case CommandStepType.killProcess:
      case CommandStepType.closeWindowByTitle:
      case CommandStepType.killByNameContains:
        return _StepItem(
          key: key,
          type: dto.type,
          target: dto.target ?? '',
          args: '',
          intValue: 0,
        );

      case CommandStepType.wakePc:
      case CommandStepType.runProfile:
        return _StepItem(
          key: key,
          type: dto.type,
          target: dto.target ?? '',
          args: '',
          intValue: 0,
        );
    }
  }
}
