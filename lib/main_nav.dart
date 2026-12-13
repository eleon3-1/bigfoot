import 'package:flutter/material.dart';

import 'discover_trails_screen.dart';
import 'record_hike_screen.dart';
import 'community_feed_screen.dart';
import 'trophies_screen.dart';
import 'offline_maps_screen.dart';
import 'home_screen.dart';
import 'trail_detail_screen.dart';
import 'trail_ranking_screen.dart';

import 'profile_safety_screen.dart';

class MainNav extends StatefulWidget {
  const MainNav({super.key});

  @override
  State<MainNav> createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int currentIndex = 0;

  Trail? selectedTrail;

  final recorder = GlobalKey<RecordHikeScreenState>();

  void selectTab(int index) {
    setState(() {
      currentIndex = index;
      selectedTrail = null;
    });
  }

  late final screens = <Widget>[
    HomeScreen(selectTab: selectTab),

    DiscoverTrailsScreen(
      onTrail: (trail) {
        setState(() {
          selectedTrail = trail;
        });
      },
    ),

    RecordHikeScreen(key: recorder),

    const CommunityFeedScreen(),

    const MeScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final trail = selectedTrail;

    return Scaffold(
      body: IndexedStack(
        index: trail == null ? currentIndex : screens.length,

        children: [
          ...screens,

          if (trail != null)
            TrailDetailScreen(
              trail: trail,

              onBack: () => selectTab(1),

              onStart: () {
                selectTab(2);
                recorder.currentState?.startTrail(trail.name);
              },
            ),
        ],
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green,
        onTap: selectTab,

        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),

          BottomNavigationBarItem(icon: Icon(Icons.terrain), label: 'Trails'),

          BottomNavigationBarItem(
            icon: Icon(Icons.play_circle),
            label: 'Record',
          ),

          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Feed'),

          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Me'),
        ],
      ),
    );
  }
}

class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: true),
      body: Center(child: Text('$title screen coming soon')),
    );
  }
}

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Me'), centerTitle: true),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person, color: Colors.green),
            title: const Text('Profile & Safety'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileSafetyScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.emoji_events, color: Colors.green),
            title: const Text('Trophies'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TrophiesScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.map, color: Colors.green),
            title: const Text('Offline Maps'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OfflineMapsScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.auto_awesome, color: Colors.green),
            title: const Text('AI Trail Ranking'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TrailRankingScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
