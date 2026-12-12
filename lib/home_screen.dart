import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'trophies_screen.dart';
import 'offline_maps_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> selectTab;

  const HomeScreen({
    super.key,
    required this.selectTab,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Sign in to see your hikes.'),
      );
    }

    final hikes = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('hikes')
        .orderBy('completedAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        centerTitle: true,
      ),

      body: StreamBuilder(
        stream: hikes.snapshots(),

        builder: (context, snapshot) {
          final rows = snapshot.data?.docs
              .map((doc) => doc.data())
              .toList();

          return dashboard(
            context,
            rows,
            snapshot.hasError,
          );
        },
      ),
    );
  }

  Widget dashboard(
    BuildContext context,
    List<Map<String, dynamic>>? rows,
    bool failed,
  ) {
    final hikes = rows ?? [];

    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final end = DateTime(now.year, now.month + 1);

    double miles = 0;
    double earlierMiles = 0;
    int count = 0;
    bool firstMonth = true;


    for (final hike in hikes) {
      final date =
          (hike['completedAt'] as Timestamp?)?.toDate();

      if (date == null || !date.isBefore(end)) {
        continue;
      }

      final distance =
          (hike['miles'] as num?)?.toDouble() ?? 0;

      if (date.isBefore(start)) {
        earlierMiles += distance;
        firstMonth = false;
      } else {
        miles += distance;
        count++;
      }
    }


    int badges = count > 0 && firstMonth ? 1 : 0;

    for (final goal in [10, 50, 100]) {
      if (earlierMiles < goal &&
          earlierMiles + miles >= goal) {
        badges++;
      }
    }


    void open(Widget screen) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => screen),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),

        child: ListView(
          padding: const EdgeInsets.all(20),

          children: [


            Card(
              color: Colors.green.shade50,
              margin: EdgeInsets.zero,

              child: Padding(
                padding: const EdgeInsets.all(20),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'This month',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 16),

                    if (failed)
                      const Text(
                        'Could not load your hiking history.',
                      )
                    else if (rows == null)
                      const LinearProgressIndicator()
                    else
                      Row(
                        children: [
                          stat(distanceText(miles), 'Miles'),
                          stat('$count', 'Hikes'),
                          stat('$badges', 'Badges'),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

       
            FilledButton.icon(
              onPressed: () => selectTab(2),

              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
              ),

              icon: const Icon(Icons.hiking),

              label: const Text(
                'Start Hike',
                style: TextStyle(fontSize: 18),
              ),
            ),

            const SizedBox(height: 16),

   
            Row(
              children: [
                shortcut(
                  'Discover',
                  Icons.terrain,
                  () => selectTab(1),
                ),

                shortcut(
                  'Trophies',
                  Icons.emoji_events_outlined,
                  () => open(const TrophiesScreen()),
                ),

                shortcut(
                  'Offline Maps',
                  Icons.map_outlined,
                  () => open(const OfflineMapsScreen()),
                ),
              ],
            ),

            const SizedBox(height: 28),


            const Text(
              'Recent Hikes',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            if (rows != null && !failed && hikes.isEmpty)
              const Text(
                'Your saved hikes will appear here.',
              ),

            for (final hike in hikes.take(5))
              recentHike(context, hike),
          ],
        ),
      ),
    );
  }


  String distanceText(num miles) {
    return miles.toStringAsFixed(
      miles > 0 && miles < 0.01 ? 3 : 2,
    );
  }


  Widget stat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          Text(label),
        ],
      ),
    );
  }


  Widget shortcut(
    String label,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: TextButton(
        onPressed: onTap,

        child: Column(
          children: [
            Icon(icon, size: 28),

            const SizedBox(height: 6),

            Text(
              label,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  
  Widget recentHike(
    BuildContext context,
    Map<String, dynamic> hike,
  ) {
    final date =
        (hike['completedAt'] as Timestamp?)?.toDate();

    final title =
        (hike['trailName'] as String?)?.trim() ?? '';

    final distance =
        distanceText(hike['miles'] as num? ?? 0);

    final seconds = hike['seconds'] as int? ?? 0;

    final day = date == null
        ? 'Saving...'
        : MaterialLocalizations.of(context)
            .formatMediumDate(date);

    return Card(
      child: ListTile(
        leading: const Icon(
          Icons.terrain,
          color: Colors.green,
        ),

        title: Text(
          title.isEmpty ? 'Recorded hike' : title,
        ),

        subtitle: Text(
          '$day • ${seconds ~/ 60}m ${seconds % 60}s',
        ),

        trailing: Text('$distance mi'),
      ),
    );
  }
}