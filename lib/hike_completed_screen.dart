import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
  final user = FirebaseAuth.instance.currentUser;
  bool saved = false;
  bool isFirstHike = false;

  @override
  void initState() {
    super.initState();
    checkFirstHike();
  }

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  // Checks Firestore: if you have no saved hikes yet, this is your first one
  Future<void> checkFirstHike() async {
    if (user == null) return;

    try {
      final hikes = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('hikes')
          .limit(1)
          .get();

      if (mounted) {
        setState(() => isFirstHike = hikes.docs.isEmpty);
      }
    } catch (e) {
      debugPrint('Check first hike error: $e');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // Saves the hike to Firestore: users/{uid}/hikes
  void saveHike() {
    if (saved) return;

    if (user == null) {
      showMessage('Sign in to save your hike');
      return;
    }

    saved = true;
    final messenger = ScaffoldMessenger.of(context);

    FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('hikes')
        .add({
          'trailName': widget.trailName,
          'miles': widget.miles,
          'seconds': widget.seconds,
          'note': noteController.text.trim(),
          'completedAt': FieldValue.serverTimestamp(),
        })
        .then((_) {
          debugPrint('Hike saved to Firestore');
        })
        .catchError((e) {
          debugPrint('Save hike error: $e');
          messenger.showSnackBar(
            SnackBar(content: Text('Could not save hike: $e')),
          );
        });

    showMessage(
      isFirstHike ? 'Hike saved! First Hike badge earned' : 'Hike saved',
    );
    Navigator.pop(context);
  }

  // Posts to the feed, then saves the hike
  void shareHike() {
    if (saved) return;

    final name = user?.email ?? 'You';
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
            if (isFirstHike)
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
