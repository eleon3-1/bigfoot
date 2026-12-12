import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TrophiesScreen extends StatefulWidget {
  const TrophiesScreen({super.key});

  @override
  State<TrophiesScreen> createState() => _TrophiesScreenState();
}

class _TrophiesScreenState extends State<TrophiesScreen> {
  final user = FirebaseAuth.instance.currentUser;
  int? selected;

  // checks hikes to see what badges you got
  List<Map<String, dynamic>> buildBadges(List<Map<String, dynamic>> hikes) {
    double totalMiles = 0;
    final trails = <String>{};
    bool earlyBird = false;
    bool nightOwl = false;
    bool longHike = false;

    for (final hike in hikes) {
      final miles = (hike['miles'] as num?)?.toDouble() ?? 0;
      final seconds = (hike['seconds'] as num?)?.toInt() ?? 0;
      final trail = (hike['trailName'] as String?)?.trim() ?? '';
      final done = (hike['completedAt'] as Timestamp?)?.toDate();

      totalMiles += miles;
      if (trail.isNotEmpty) trails.add(trail);
      if (seconds >= 3600) longHike = true;

      if (done != null) {
        final started = done.subtract(Duration(seconds: seconds));
        if (started.hour < 7) earlyBird = true;
        if (done.hour >= 20) nightOwl = true;
      }
    }

    return [
      {
        'name': 'First Hike',
        'reason': 'Save your first hike',
        'earned': hikes.isNotEmpty,
      },
      {
        'name': '10 Miles',
        'reason': 'Hike 10 miles total',
        'earned': totalMiles >= 10,
      },
      {
        'name': 'Early Bird',
        'reason': 'Start a hike before 7 AM',
        'earned': earlyBird,
      },
      {
        'name': 'Long Hike',
        'reason': 'Hike for 1 hour in one hike',
        'earned': longHike,
      },
      {
        'name': 'Marathon',
        'reason': 'Hike 26.2 miles total',
        'earned': totalMiles >= 26.2,
      },
      {
        'name': '50 Miles',
        'reason': 'Hike 50 miles total',
        'earned': totalMiles >= 50,
      },
      {
        'name': 'Explorer',
        'reason': 'Hike 5 different trails',
        'earned': trails.length >= 5,
      },
      {
        'name': 'Night Owl',
        'reason': 'Finish a hike after 8 PM',
        'earned': nightOwl,
      },
      {
        'name': '100 Miles',
        'reason': 'Hike 100 miles total',
        'earned': totalMiles >= 100,
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trophies Earned'), centerTitle: true),
        body: const Center(child: Text('Sign in to see your badges.')),
      );
    }

    final hikesRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('hikes');

    return Scaffold(
      appBar: AppBar(title: const Text('Trophies Earned'), centerTitle: true),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: hikesRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your badges'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final hikes = snapshot.data!.docs.map((doc) => doc.data()).toList();
          final badges = buildBadges(hikes);
          final earnedCount = badges.where((b) => b['earned'] == true).length;
          final badge = selected == null ? null : badges[selected!];

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  'You have earned $earnedCount badges out of ${badges.length}',
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: GridView.builder(
                    itemCount: badges.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                        ),
                    itemBuilder: (context, index) {
                      final item = badges[index];
                      final earned = item['earned'] == true;
                      final isSelected = selected == index;

                      // hover or hold to see how to earn it
                      return Tooltip(
                        message: 'How to earn: ${item['reason']}',
                        child: GestureDetector(
                          onTap: () => setState(() => selected = index),
                          child: Column(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.green.shade800
                                          : Colors.transparent,
                                      width: 3,
                                    ),
                                  ),
                                  child: CircleAvatar(
                                    radius: 34,
                                    backgroundColor: earned
                                        ? Colors.green
                                        : Colors.grey.shade300,
                                    child: Icon(
                                      earned ? Icons.emoji_events : Icons.lock,
                                      color: Colors.white,
                                      size: 30,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['name'] as String,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.green),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: badge == null
                      ? const Text('Tap a badge to see how to earn it')
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              badge['name'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              badge['earned'] == true ? 'Earned ✓' : 'Locked',
                              style: TextStyle(
                                color: badge['earned'] == true
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                            ),
                            Text('How to earn: ${badge['reason']}'),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
