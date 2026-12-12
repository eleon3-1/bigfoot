import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_data.dart';

class HikeCompletedScreen extends StatefulWidget {
  final double miles;
  final int seconds;
  final String trailName;

  const HikeCompletedScreen({
    super.key,
    required this.miles,
    required this.seconds,
    this.trailName = '',
  });

  @override
  State<HikeCompletedScreen> createState() => _HikeCompletedScreenState();
}

class _HikeCompletedScreenState extends State<HikeCompletedScreen> {
  final noteController = TextEditingController();
  bool saved = false;

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // Saves the hike to Firestore: users/{uid}/hikes
  void saveHike() {
    if (saved) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showMessage('Sign in to save your hike');
      return;
    }

    saved = true;

    FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('hikes')
        .add({
          'trailName': widget.trailName,
          'miles': widget.miles,
          'seconds': widget.seconds,
          'note': noteController.text.trim(),
          'completedAt': FieldValue.serverTimestamp(),
        });

    if (!earnedBadges.contains('First Hike')) {
      earnedBadges.add('First Hike');
    }

    showMessage('Hike saved');
    Navigator.pop(context);
  }

  // Posts to the feed, then saves the hike
  void shareHike() {
    if (saved) return;

    final name = FirebaseAuth.instance.currentUser?.email ?? 'You';
    final minutes = widget.seconds ~/ 60;
    final trail = widget.trailName.isEmpty ? 'a hike' : widget.trailName;

    FirebaseFirestore.instance.collection('posts').add({
      'title': '$name finished $trail',
      'info': '${widget.miles.toStringAsFixed(2)} miles • $minutes min',
      'note': noteController.text.trim(),
      'type': 'hike',
      'reportCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });

    saveHike();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = widget.seconds ~/ 60;
    final firstBadge = !earnedBadges.contains('First Hike');

    return Scaffold(
      appBar: AppBar(title: const Text('Hike Completed'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Good job!',
              style: TextStyle(fontSize: 24, color: Colors.green),
            ),
            if (widget.trailName.isNotEmpty)
              Text(widget.trailName, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            Container(
              height: 150,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                border: Border.all(color: Colors.green),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('Route traveled'),
            ),
            const SizedBox(height: 16),
            Text(
              'Distance completed: ${widget.miles.toStringAsFixed(2)} miles',
            ),
            Text('Moving time: $minutes min'),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(250, 50)),
              onPressed: () => showMessage('Add photo coming soon'),
              icon: const Icon(Icons.photo_camera),
              label: const Text('Add a Photo'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Write a note',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (firstBadge)
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.emoji_events, color: Colors.green),
                  SizedBox(width: 8),
                  Text(
                    'Save to unlock: First Hike badge!',
                    style: TextStyle(color: Colors.green),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                FilledButton(onPressed: saveHike, child: const Text('Save')),
                OutlinedButton(
                  onPressed: shareHike,
                  child: const Text('Share'),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: () {
                    showMessage('Hike deleted');
                    Navigator.pop(context);
                  },
                  child: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
