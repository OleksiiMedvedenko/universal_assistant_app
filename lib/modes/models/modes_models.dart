class ModeBinding {
  final String modeKey; // work/game/sleep/panic

  /// NEW: multi profile
  final List<String> profileIds;
  final List<ModeProfileSummary> profiles;

  final DateTime updatedUtc;

  /// quick steps przypięte do mode
  final List<ModeStep> steps;

  ModeBinding({
    required this.modeKey,
    required this.profileIds,
    required this.profiles,
    required this.updatedUtc,
    required this.steps,
  });

  factory ModeBinding.fromJson(Map<String, dynamic> j) {
    // ✅ kompatybilność wstecz (jakby backend kiedyś zwrócił stare pola)
    final legacyProfileId = j['profileId'] as String?;
    final legacyProfile = j['profile'] == null
        ? null
        : ModeProfileSummary.fromJson(j['profile'] as Map<String, dynamic>);

    final profileIds = (j['profileIds'] is List)
        ? (j['profileIds'] as List).map((x) => x.toString()).toList()
        : (legacyProfileId == null ? <String>[] : <String>[legacyProfileId]);

    final profiles = (j['profiles'] is List)
        ? (j['profiles'] as List)
              .map(
                (x) => ModeProfileSummary.fromJson(x as Map<String, dynamic>),
              )
              .toList()
        : (legacyProfile == null
              ? <ModeProfileSummary>[]
              : <ModeProfileSummary>[legacyProfile]);

    return ModeBinding(
      modeKey: (j['modeKey'] as String),
      profileIds: profileIds,
      profiles: profiles,
      updatedUtc: DateTime.parse(j['updatedUtc'] as String),
      steps: (j['steps'] is List)
          ? (j['steps'] as List)
                .map((x) => ModeStep.fromJson(x as Map<String, dynamic>))
                .toList()
          : <ModeStep>[],
    );
  }
}

class ModeProfileSummary {
  final String id;
  final String name;
  final String? description;
  final bool enabled;

  ModeProfileSummary({
    required this.id,
    required this.name,
    this.description,
    required this.enabled,
  });

  factory ModeProfileSummary.fromJson(Map<String, dynamic> j) =>
      ModeProfileSummary(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String?,
        enabled: j['enabled'] as bool,
      );
}

/// To jest 1 krok quick-config przypięty do Mode.
/// W UI trzymamy `type` jako STRING (np. "MediaPlayPause").
/// ALE do backendu wysyłamy INT zgodny z enumem C#:
/// 1 StartProgram
/// 2 OpenUrl
/// 3 WaitMs
/// 4 SetVolume
/// 5 MediaPlayPause
/// 6 MuteMic
/// 7 LockWorkstation
/// 8 WakePc
class ModeStep {
  final int order;
  final String phase; // "BeforeProfile" | "AfterProfile"
  final String type; // UI string: "MediaPlayPause"
  final int? intValue;
  final String? stringValue;

  ModeStep({
    required this.order,
    required this.phase,
    required this.type,
    this.intValue,
    this.stringValue,
  });

  static const Map<String, int> _typeNameToId = {
    'StartProgram': 1,
    'OpenUrl': 2,
    'WaitMs': 3,
    'SetVolume': 4,
    'MediaPlayPause': 5,
    'MuteMic': 6,
    'LockWorkstation': 7,
    'WakePc': 8,
  };

  static const Map<int, String> _typeIdToName = {
    1: 'StartProgram',
    2: 'OpenUrl',
    3: 'WaitMs',
    4: 'SetVolume',
    5: 'MediaPlayPause',
    6: 'MuteMic',
    7: 'LockWorkstation',
    8: 'WakePc',
  };

  static int _toWireType(String name) {
    // case-insensitive
    final found = _typeNameToId.entries.firstWhere(
      (e) => e.key.toLowerCase() == name.toLowerCase(),
      orElse: () => throw StateError(
        'Unknown ModeStep.type="$name". Allowed: ${_typeNameToId.keys.toList()}',
      ),
    );
    return found.value;
  }

  static String _fromWireType(dynamic raw) {
    if (raw is String) return raw; // backend może zwrócić string (np. ToString)
    if (raw is num) {
      final id = raw.toInt();
      final name = _typeIdToName[id];
      if (name == null) {
        throw StateError('Unknown ModeStep.type id="$id".');
      }
      return name;
    }
    throw StateError('Invalid ModeStep.type: ${raw.runtimeType} ($raw)');
  }

  factory ModeStep.fromJson(Map<String, dynamic> j) => ModeStep(
    order: (j['order'] as num).toInt(),
    phase: (j['phase'] as String),
    type: _fromWireType(j['type']),
    intValue: (j['intValue'] as num?)?.toInt(),
    stringValue: j['stringValue'] as String?,
  );

  Map<String, dynamic> toJson() {
    final wireType = _toWireType(type);

    return {
      'order': order,
      'phase': phase,
      'type': wireType, // ✅ TO JEST KLUCZ: backend dostaje int
      if (intValue != null) 'intValue': intValue,
      if (stringValue != null) 'stringValue': stringValue,
    };
  }
}
