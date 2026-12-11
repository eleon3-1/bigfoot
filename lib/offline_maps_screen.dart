import 'package:flutter/material.dart';

class OfflineMapsScreen extends StatefulWidget {
  const OfflineMapsScreen({super.key});

  @override
  State<OfflineMapsScreen> createState() => _OfflineMapsScreenState();
}

class _OfflineMapsScreenState extends State<OfflineMapsScreen> {
  // Sample packs until real downloads are added
  final packs = [
    {'name': 'Stone Mountain', 'mb': 84, 'date': 'Nov 2'},
    {'name': 'Lake Lanier', 'mb': 120, 'date': 'Nov 20'},
  ];

  @override
  Widget build(BuildContext context) {
    int usedMb = 0;
    for (final p in packs) {
      usedMb += p['mb'] as int;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Offline Maps'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Storage used: $usedMb MB of 500 MB'),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: usedMb / 500, color: Colors.green),
            const SizedBox(height: 24),
            const Text(
              'Downloaded Trails',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: packs.isEmpty
                  ? const Center(child: Text('No maps downloaded yet'))
                  : ListView.builder(
                      itemCount: packs.length,
                      itemBuilder: (context, index) {
                        final pack = packs[index];
                        return Card(
                          child: ListTile(
                            title: Text(pack['name'] as String),
                            subtitle: Text(
                              '${pack['mb']} MB • ${pack['date']}',
                            ),
                            trailing: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                              onPressed: () =>
                                  setState(() => packs.removeAt(index)),
                              child: const Text('Delete'),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Center(
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(250, 55)),
                onPressed: () {
                  if (usedMb + 50 > 500) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Not enough storage')),
                    );
                    return;
                  }
                  setState(() {
                    packs.add({
                      'name': 'New Trail Pack',
                      'mb': 50,
                      'date': 'Today',
                    });
                  });
                },
                child: const Text('Download a new pack'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
