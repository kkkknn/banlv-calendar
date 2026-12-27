import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../widgets/floating_nav_bar.dart';
import 'calendar_screen.dart';
import 'roster_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final AppController controller = AppScope.of(context, listen: false);
      // Notification access may have changed while the app was in the background.
      controller.syncReminders();
    }
  }

  void _select(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: <Widget>[
            CalendarScreen(onOpenRoster: () => _select(1)),
            const RosterScreen(),
            StatsScreen(
              onOpenRoster: () => _select(1),
              onOpenSettings: () => _select(3),
            ),
            SettingsScreen(onOpenRoster: () => _select(1)),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(18, 0, 18, 10),
        child: FloatingNavBar(currentIndex: _index, onSelected: _select),
      ),
    );
  }
}
