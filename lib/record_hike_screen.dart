import 'dart:async';

import 'package:flutter/material.dart';

import 'hike_completed_screen.dart';

class RecordHikeScreen extends StatefulWidget {
  const RecordHikeScreen({super.key});

  @override
  State<RecordHikeScreen> createState() => RecordHikeScreenState();
}

class RecordHikeScreenState extends State<RecordHikeScreen> {
  Timer? timer;
  int seconds = 0;
  double miles = 0;
  bool isRecording = false;
  String? trailName;

  void startTrail(String name) {
    if (isRecording || seconds > 0 || trailName != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Finish your current hike first.')),
      );
      return;
    }

    trailName = name;
    startOrPause();
  }

  void startOrPause() {
    if (isRecording) {
      timer?.cancel();
    } else {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() {
          seconds++;
          miles += 0.001;
        });
      });
    }
    setState(() => isRecording = !isRecording);
  }

  void finish() {
    timer?.cancel();

    final result = HikeCompletedScreen(
      miles: miles,
      seconds: seconds,
      trailName: trailName ?? '',
    );

    Navigator.push(context, MaterialPageRoute(builder: (_) => result));

    setState(() {
      isRecording = false;
      seconds = 0;
      miles = 0;
      trailName = null;
    });
  }

  void sos() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('SOS'),
        content: const Text('Send your location to your emergency contact?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Location sent')));
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  String formatTime(int s) {
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    return '$h:${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Hike'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text('Battery OK')),
            ),
            const SizedBox(height: 12),
            Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green.shade50,
                border: Border.all(color: Colors.green, width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    trailName ?? 'Live map and path',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isRecording ? 'Recording' : 'Paused',
                    style: TextStyle(
                      color: isRecording ? Colors.red : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text('Distance: ${miles.toStringAsFixed(2)} mi'),
                Text('Time: ${formatTime(seconds)}'),
              ],
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(140, 50),
                      ),
                      onPressed: startOrPause,
                      child: Text(isRecording ? 'Pause' : 'Start'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(140, 50),
                      ),
                      onPressed: seconds > 0 ? finish : null,
                      child: const Text('Finish'),
                    ),
                  ],
                ),
                SizedBox(
                  width: 90,
                  height: 90,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: const CircleBorder(),
                    ),
                    onPressed: sos,
                    child: const Text('SOS'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
