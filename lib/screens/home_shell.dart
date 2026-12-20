import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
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
      // Notification access or exact-alarm access may have just changed in system settings.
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
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0x0F233B32),
              blurRadius: 22,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _select,
            destinations: const <NavigationDestination>[
              NavigationDestination(
                key: ValueKey<String>('nav-calendar'),
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month_rounded),
                label: '日历',
              ),
              NavigationDestination(
                key: ValueKey<String>('nav-roster'),
                icon: Icon(Icons.event_repeat_outlined),
                selectedIcon: Icon(Icons.event_repeat_rounded),
                label: '轮班',
              ),
              NavigationDestination(
                key: ValueKey<String>('nav-stats'),
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights_rounded),
                label: '统计',
              ),
              NavigationDestination(
                key: ValueKey<String>('nav-settings'),
                icon: Icon(Icons.tune_outlined),
                selectedIcon: Icon(Icons.tune_rounded),
                label: '设置',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
