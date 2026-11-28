import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_links/app_links.dart';
import 'core/auth/auth_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/transcript/transcript_screen.dart';
import 'features/exams/exams_screen.dart';
import 'features/profile/more_screen.dart';
import 'features/studyplan/studyplan_screen.dart';
import 'features/inbox/inbox_screen.dart';

/// Root application widget that handles authentication state and deep links
class UniToApp extends ConsumerStatefulWidget {
  const UniToApp({super.key});

  @override
  ConsumerState<UniToApp> createState() => _UniToAppState();
}

class _UniToAppState extends ConsumerState<UniToApp> {
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  /// Initialize app_links to listen for unito-prod:// callbacks
  Future<void> _initDeepLinks() async {
    _appLinks = AppLinks();

    // Check initial link if app was opened via one
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleLink(initialUri);
      }
    } catch (e) {
      debugPrint('Failed to get initial link: $e');
    }

    // Subscribe to incoming links
    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      _handleLink(uri);
    });
  }

  void _handleLink(Uri uri) {
    ref.read(authProvider.notifier).handleDeepLink(uri);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return MaterialApp(
      title: 'UniTo Client',
      theme: appTheme,
      darkTheme: amoledTheme,
      themeMode: ThemeMode.system,
      debugShowCheckedModeBanner: false,
      home: authState.isAuthenticated
          ? const _MainNavigation()
          : const LoginScreen(),
    );
  }
}

/// Main navigation with 4 tabs per spec
class _MainNavigation extends ConsumerStatefulWidget {
  const _MainNavigation({super.key});

  @override
  ConsumerState<_MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends ConsumerState<_MainNavigation> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'Transcript',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum),
            label: 'Exams',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_vert_outlined),
            selectedIcon: Icon(Icons.more_vert),
            label: 'More',
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          DashboardScreen(),
          TranscriptScreen(),
          ExamsScreen(),
          MoreScreen(),
        ],
      ),
    );
  }
}