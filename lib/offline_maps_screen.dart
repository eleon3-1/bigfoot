import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OfflineMapsScreen extends StatefulWidget {
  const OfflineMapsScreen({super.key});

  @override
  State<OfflineMapsScreen> createState() => _OfflineMapsScreenState();
}

class _OfflineMapsScreenState extends State<OfflineMapsScreen> {
  final user = FirebaseAuth.instance.currentUser;

  // same trails as discover screen
  final trails = const [
    {'name': 'Walk-Up Trail', 'park': 'Stone Mountain Park', 'mb': 40},
    {'name': 'Canyon Loop Trail', 'park': 'Providence Canyon', 'mb': 45},
    {'name': 'Laurel Ridge Loop', 'park': 'Lake Lanier', 'mb': 60},
    {'name': 'Nature Garden Trail', 'park': 'Stone Mountain Park', 'mb': 20},
    {'name': 'Cherokee Trail', 'park': 'Stone Mountain Park', 'mb': 75},
    {'name': 'Backcountry Trail', 'park': 'Providence Canyon', 'mb': 95},
  ];

  CollectionReference<Map<String, dynamic>> get packsRef => FirebaseFirestore
      .instance
      .collection('users')
      .doc(user!.uid)
      .collection('packs');

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void download(Map<String, Object> trail, int usedMb) {
    final mb = trail['mb'] as int;

    if (usedMb + mb > 500) {
      showMessage('Not enough storage');
      return;
    }

    packsRef.doc(trail['name'] as String).set({
      'name': trail['name'],
      'park': trail['park'],
      'mb': mb,
      'downloadedAt': FieldValue.serverTimestamp(),
    });

    showMessage('${trail['name']} downloaded');
  }

  void pickTrail(int usedMb, Set<String> downloaded) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        children: [
          const ListTile(
            title: Text(
              'Pick a trail to download',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          for (final trail in trails)
            ListTile(
              enabled: !downloaded.contains(trail['name']),
              leading: Icon(
                downloaded.contains(trail['name'])
                    ? Icons.check_circle
                    : Icons.download,
                color: Colors.green,
              ),
              title: Text(trail['name'] as String),
              subtitle: Text('${trail['park']} • ${trail['mb']} MB'),
              onTap: () {
                Navigator.pop(sheetContext);
                download(trail, usedMb);
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Offline Maps'), centerTitle: true),
        body: const Center(child: Text('Sign in to see your maps.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Offline Maps'), centerTitle: true),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: packsRef.orderBy('downloadedAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your maps'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          int usedMb = 0;
          final downloaded = <String>{};

          for (final doc in docs) {
            usedMb += (doc.data()['mb'] as num?)?.toInt() ?? 0;
            downloaded.add(doc.data()['name'] as String? ?? '');
          }

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Storage used: $usedMb MB of 500 MB'),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: usedMb / 500,
                  color: Colors.green,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Downloaded Trails',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: docs.isEmpty
                      ? const Center(child: Text('No maps downloaded yet'))
                      : ListView.builder(
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final pack = docs[index].data();
                            final date = (pack['downloadedAt'] as Timestamp?)
                                ?.toDate();
                            final dateText = date == null
                                ? 'Saving...'
                                : MaterialLocalizations.of(context)
                                      .formatMediumDate(date);
                            final outdated =
                                date != null &&
                                DateTime.now().difference(date).inDays > 30;

                            return Card(
                              child: ListTile(
                                title: Text(pack['name'] as String? ?? ''),
                                subtitle: Text(
                                  '${pack['park']}\n'
                                  '${pack['mb']} MB • $dateText'
                                  '${outdated ? ' • Outdated' : ''}',
                                ),
                                isThreeLine: true,
                                trailing: TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.red,
                                  ),
                                  onPressed: () {
                                    docs[index].reference.delete();
                                    showMessage('Pack deleted');
                                  },
                                  child: const Text('Delete'),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Center(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(250, 55),
                    ),
                    onPressed: () => pickTrail(usedMb, downloaded),
                    child: const Text('Download a new pack'),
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
