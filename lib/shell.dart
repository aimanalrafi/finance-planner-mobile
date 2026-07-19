import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/planning_screen.dart';
import 'screens/review_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/tour.dart';
import 'state/app_state.dart';

/// Routes between login → onboarding → the 4-tab shell based on app state.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    switch (state.auth) {
      case AuthStatus.unknown:
        return const _Splash();
      case AuthStatus.loggedOut:
        return const LoginScreen();
      case AuthStatus.loggedIn:
        final s = state.settings;
        if (s == null) {
          return state.error != null ? const _LoadError() : const _Splash();
        }
        if (!s.onboarded) return const OnboardingScreen();
        return const TabShell();
    }
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: FH.navy, strokeWidth: 3),
        ),
      );
}

class _LoadError extends StatelessWidget {
  const _LoadError();
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: FH.faint),
              const SizedBox(height: 12),
              Text(
                state.error ?? 'Could not reach the server',
                textAlign: TextAlign.center,
                style: const TextStyle(color: FH.muted),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => state.refresh(),
                child: const Text('Retry'),
              ),
              TextButton(
                onPressed: () => state.logout(),
                child: const Text('Sign out',
                    style: TextStyle(color: FH.faint, fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TabShell extends StatefulWidget {
  const TabShell({super.key});

  @override
  State<TabShell> createState() => _TabShellState();
}

class _TabShellState extends State<TabShell> {
  int _index = 0;
  bool _tourChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tourChecked) return;
    final s = context.read<AppState>().settings;
    if (s != null && s.onboarded && !s.tourSeen) {
      _tourChecked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showHelpTour(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      HomeScreen(),
      PlanningScreen(),
      ReviewScreen(),
      SettingsScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration:
                  const BoxDecoration(color: FH.navy, shape: BoxShape.circle),
              child: const Icon(Icons.savings, color: FH.mintStrong, size: 20),
            ),
            const SizedBox(width: 12),
            const Text(
              'Personal Finance',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 20),
            child: Icon(Icons.notifications_none, color: FH.ink),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Planning',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Review',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
