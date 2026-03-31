import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app.dart';
import '../../commands/ui/profiles_page.dart';
import '../../devices/ui/devices_page.dart';
import '../../jobs/ui/jobs_page.dart';
import '../../modes/ui/modes_page.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const ModesPage(),
      const ProfilesPage(),
      const JobsPage(),
      const DevicesPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Universal Assistant'),
        actions: [
          IconButton(
            onPressed: () => ref.read(authStateProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Modes',
          ),
          NavigationDestination(
            icon: Icon(Icons.playlist_play),
            label: 'Profiles',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Jobs'),
          NavigationDestination(icon: Icon(Icons.devices), label: 'Devices'),
        ],
        onDestinationSelected: (i) => setState(() => _index = i),
      ),
    );
  }
}
