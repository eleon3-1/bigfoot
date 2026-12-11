import 'package:flutter/material.dart';

class TrophiesScreen extends StatefulWidget {
  const TrophiesScreen({super.key});

  @override
  State<TrophiesScreen> createState() => _TrophiesScreenState();
}

class _TrophiesScreenState extends State<TrophiesScreen> {
  // Sample badges until Firestore is connected
  final badges = [
    {'name': 'First Hike', 'earned': true, 'reason': 'Finish your first hike'},
    {'name': '10 Miles', 'earned': true, 'reason': 'Hike 10 miles total'},
    {
      'name': 'Early Bird',
      'earned': true,
      'reason': 'Start a hike before 7 AM',
    },
    {'name': 'Summit', 'earned': true, 'reason': 'Climb 1,000 ft in one hike'},
    {'name': 'Reviewer', 'earned': true, 'reason': 'Write your first review'},
    {'name': '50 Miles', 'earned': false, 'reason': 'Hike 50 miles total'},
    {'name': 'Explorer', 'earned': false, 'reason': 'Hike 5 different trails'},
    {
      'name': 'Night Owl',
      'earned': false,
      'reason': 'Finish a hike after 8 PM',
    },
    {'name': '100 Miles', 'earned': false, 'reason': 'Hike 100 miles total'},
  ];

  int selected = 0;

  @override
  Widget build(BuildContext context) {
    final earnedCount = badges.where((b) => b['earned'] == true).length;
    final badge = badges[selected];

    return Scaffold(
      appBar: AppBar(title: const Text('Trophies Earned'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('You have earned $earnedCount badges out of ${badges.length}'),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                itemCount: badges.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                ),
                itemBuilder: (context, index) {
                  final earned = badges[index]['earned'] == true;
                  return GestureDetector(
                    onTap: () => setState(() => selected = index),
                    child: CircleAvatar(
                      backgroundColor: earned
                          ? Colors.green
                          : Colors.grey.shade300,
                      child: Icon(
                        earned ? Icons.emoji_events : Icons.lock,
                        color: Colors.white,
                        size: 32,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badge['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(badge['earned'] == true ? 'Earned' : 'Locked'),
                  Text('How to earn: ${badge['reason']}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
