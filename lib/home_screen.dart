import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'trophies_screen.dart';
import 'offline_maps_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> selectTab;

  const HomeScreen({super.key, required this.selectTab});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text('Sign in to see your hikes.'));
    }

    final hikes = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('hikes')
        .orderBy('completedAt', descending: true);

    return Scaffold(
      appBar: AppBar(title: const Text('Home'), centerTitle: true),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: hikes.snapshots(),

        builder: (context, snapshot) {
          return dashboard(context, snapshot.data?.docs, snapshot.hasError);
        },
      ),
    );
  }

  Widget dashboard(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>>? docs,
    bool failed,
  ) {
    final hikeDocs = docs ?? [];
    final hikes = hikeDocs.map((doc) => doc.data()).toList();

    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final end = DateTime(now.year, now.month + 1);

    double miles = 0;
    double earlierMiles = 0;
    int count = 0;
    bool firstMonth = true;

    for (final hike in hikes) {
      final date = (hike['completedAt'] as Timestamp?)?.toDate();

      if (date == null || !date.isBefore(end)) {
        continue;
      }

      final distance = (hike['miles'] as num?)?.toDouble() ?? 0;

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
      if (earlierMiles < goal && earlierMiles + miles >= goal) {
        badges++;
      }
    }

    void open(Widget screen) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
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
                      const Text('Could not load your hiking history.')
                    else if (docs == null)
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

              label: const Text('Start Hike', style: TextStyle(fontSize: 18)),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                shortcut('Discover', Icons.terrain, () => selectTab(1)),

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
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            if (docs != null && !failed && hikeDocs.isEmpty)
              const Text('Your saved hikes will appear here.'),

            for (final doc in hikeDocs.take(5)) recentHike(context, doc),
          ],
        ),
      ),
    );
  }

  String distanceText(num miles) {
    return miles.toStringAsFixed(miles > 0 && miles < 0.01 ? 3 : 2);
  }

  Widget stat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            child: Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),

          Text(label),
        ],
      ),
    );
  }

  Widget shortcut(String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: TextButton(
        onPressed: onTap,

        child: Column(
          children: [
            Icon(icon, size: 28),

            const SizedBox(height: 6),

            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  void showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void shareHike(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final hike = doc.data();
    final name = FirebaseAuth.instance.currentUser?.email ?? 'You';
    final trailName = (hike['trailName'] as String?)?.trim() ?? '';
    final trail = trailName.isEmpty ? 'a hike' : trailName;
    final miles = (hike['miles'] as num?)?.toDouble() ?? 0;
    final seconds = (hike['seconds'] as num?)?.toInt() ?? 0;

    FirebaseFirestore.instance.collection('posts').add({
      'title': '$name finished $trail',
      'info': '${miles.toStringAsFixed(2)} miles • ${seconds ~/ 60} min',
      'note': hike['note'] ?? '',
      'type': 'hike',
      'reportCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });

    doc.reference.update({'shared': true});

    showMessage(context, 'Shared to feed');
  }

  void deleteHike(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete hike?'),
        content: const Text('This hike will be removed for good.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(dialogContext);
              doc.reference.delete();
              showMessage(context, 'Hike deleted');
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget recentHike(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final hike = doc.data();

    final date = (hike['completedAt'] as Timestamp?)?.toDate();

    final title = (hike['trailName'] as String?)?.trim() ?? '';

    final distance = distanceText(hike['miles'] as num? ?? 0);

    final seconds = (hike['seconds'] as num?)?.toInt() ?? 0;

    final shared = hike['shared'] == true;

    final day = date == null
        ? 'Saving...'
        : MaterialLocalizations.of(context).formatMediumDate(date);

    return Card(
      child: ListTile(
        leading: const Icon(Icons.terrain, color: Colors.green),

        title: Text(title.isEmpty ? 'Recorded hike' : title),

        subtitle: Text(
          '$day • ${seconds ~/ 60}m ${seconds % 60}s\n$distance mi',
        ),

        isThreeLine: true,

        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: shared ? 'Already shared' : 'Share',
              onPressed: shared ? null : () => shareHike(context, doc),
              icon: Icon(
                shared ? Icons.check_circle : Icons.share,
                color: Colors.green,
              ),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: () => deleteHike(context, doc),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }
}
