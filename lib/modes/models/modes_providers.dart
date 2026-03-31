import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../commands/data/commands_repository.dart';
import '../../commands/models/command_models.dart';
import '../data/modes_repository.dart';
import 'modes_models.dart';

final commandsRepoProvider = Provider<CommandsRepository>(
  (ref) => CommandsRepository(ref.read(apiClientProvider)),
);

final profilesProvider = FutureProvider<List<CommandProfile>>((ref) async {
  return ref.read(commandsRepoProvider).myProfiles();
});

final modesRepoProvider = Provider<ModesRepository>(
  (ref) => ModesRepository(ref.read(apiClientProvider)),
);

final modesProvider = FutureProvider<List<ModeBinding>>((ref) async {
  return ref.read(modesRepoProvider).getModes();
});

final selectedDeviceIdProvider = StateProvider<String?>((ref) => null);
