import 'package:flutter/material.dart';

import '../screens/home_screen.dart';
import '../screens/list_screen.dart';
import '../screens/search_screen.dart';
import '../screens/timeline_screen.dart';

/// The four browse tabs. None of these push an entity focus, so while you're on
/// them the chat is anchored to the whole vault (DESIGN.md, route-aware chat);
/// opening a detail/editor pushes focus, popping back restores it.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  String? _browseStatus;
  int _browseRequest = 0;

  // A counter on Home opens a clean list. Normal tab changes preserve filters.
  void _browse(String? status) {
    setState(() {
      _index = 1;
      _browseStatus = status;
      _browseRequest++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onBrowse: _browse),
          ListScreen(
            key: ValueKey(_browseRequest),
            initialStatus: _browseStatus,
          ),
          const TimelineScreen(),
          const SearchScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Entities',
          ),
          NavigationDestination(
            icon: Icon(Icons.timeline_outlined),
            selectedIcon: Icon(Icons.timeline),
            label: 'Timeline',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Search',
          ),
        ],
      ),
    );
  }
}
