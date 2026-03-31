// lib/commands/models/command_models.dart

enum CommandStepType {
  startProgram,
  openUrl,
  waitMs,

  setVolume,
  mediaPlayPause,
  muteMic,
  lockWorkstation,
  wakePc,

  runProfile,

  closeProcess,
  killProcess,
  closeWindowByTitle,
  killByNameContains,

  // NEW (backend: 14)
  startProgramByName,
}

CommandStepType commandStepTypeFromInt(int v) {
  switch (v) {
    case 1:
      return CommandStepType.startProgram;
    case 2:
      return CommandStepType.openUrl;
    case 3:
      return CommandStepType.waitMs;

    case 4:
      return CommandStepType.setVolume;
    case 5:
      return CommandStepType.mediaPlayPause;
    case 6:
      return CommandStepType.muteMic;
    case 7:
      return CommandStepType.lockWorkstation;
    case 8:
      return CommandStepType.wakePc;

    case 9:
      return CommandStepType.runProfile;

    case 10:
      return CommandStepType.closeProcess;
    case 11:
      return CommandStepType.killProcess;
    case 12:
      return CommandStepType.closeWindowByTitle;
    case 13:
      return CommandStepType.killByNameContains;

    case 14:
      return CommandStepType.startProgramByName;

    default:
      throw StateError('Unknown CommandStepType int="$v"');
  }
}

int commandStepTypeToInt(CommandStepType t) {
  switch (t) {
    case CommandStepType.startProgram:
      return 1;
    case CommandStepType.openUrl:
      return 2;
    case CommandStepType.waitMs:
      return 3;

    case CommandStepType.setVolume:
      return 4;
    case CommandStepType.mediaPlayPause:
      return 5;
    case CommandStepType.muteMic:
      return 6;
    case CommandStepType.lockWorkstation:
      return 7;
    case CommandStepType.wakePc:
      return 8;

    case CommandStepType.runProfile:
      return 9;

    case CommandStepType.closeProcess:
      return 10;
    case CommandStepType.killProcess:
      return 11;
    case CommandStepType.closeWindowByTitle:
      return 12;
    case CommandStepType.killByNameContains:
      return 13;

    case CommandStepType.startProgramByName:
      return 14;
  }
}

class CommandStepDto {
  final int order;
  final CommandStepType type;
  final String? target;
  final String? args;
  final int? intValue;

  CommandStepDto({
    required this.order,
    required this.type,
    this.target,
    this.args,
    this.intValue,
  });

  factory CommandStepDto.fromJson(Map<String, dynamic> json) => CommandStepDto(
    order: (json['order'] as num).toInt(),
    type: commandStepTypeFromInt((json['type'] as num).toInt()),
    target: json['target']?.toString(),
    args: json['args']?.toString(),
    intValue: (json['intValue'] as num?)?.toInt(),
  );

  Map<String, dynamic> toJson() => {
    'order': order,
    'type': commandStepTypeToInt(type),
    if (target != null) 'target': target,
    if (args != null) 'args': args,
    if (intValue != null) 'intValue': intValue,
  };
}

class CommandProfile {
  final String id;
  final String userId;
  final String name;
  final String? description;
  final bool enabled;
  final List<CommandStepDto> steps;

  CommandProfile({
    required this.id,
    required this.userId,
    required this.name,
    required this.description,
    required this.enabled,
    required this.steps,
  });

  factory CommandProfile.fromJson(Map<String, dynamic> json) => CommandProfile(
    id: json['id'].toString(),
    userId: json['userId'].toString(),
    name: json['name'].toString(),
    description: json['description']?.toString(),
    enabled: json['enabled'] as bool,
    steps: (json['steps'] as List<dynamic>)
        .map((e) => CommandStepDto.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
