import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/strings.dart';
import '../explore/explore_page.dart';
import '../home/home_page.dart';
import '../library/library_page.dart';
import '../profile/profile_page.dart';

/// Bottom navigation: Home / Explore / Library / Profile.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  ExploreRequest _request = const ExploreRequest();

  void _goExplore({String? category}) {
    setState(() {
      _index = 1;
      _request = ExploreRequest(
        category: category,
        id: DateTime.now().microsecondsSinceEpoch,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            HomePage(onGoExplore: _goExplore),
            ExplorePage(request: _request),
            const LibraryPage(),
            const ProfilePage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) {
            HapticFeedback.selectionClick();
            setState(() => _index = i);
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: context.tr('nav_home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore),
              label: context.tr('nav_explore'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.collections_bookmark_outlined),
              selectedIcon: const Icon(Icons.collections_bookmark),
              label: context.tr('nav_library'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: context.tr('nav_profile'),
            ),
          ],
        ),
      ),
    );
  }
}
