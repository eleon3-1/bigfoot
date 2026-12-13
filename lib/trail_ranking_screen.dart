import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_ai/firebase_ai.dart';

class TrailRankingScreen extends StatefulWidget {
  const TrailRankingScreen({super.key});

  @override
  State<TrailRankingScreen> createState() => _TrailRankingScreenState();
}

class _TrailRankingScreenState extends State<TrailRankingScreen> {
  // test data, same trails as discover
  final trails = const [
    {
      'name': 'Walk-Up Trail',
      'miles': 2.0,
      'difficulty': 'Hard',
      'terrain': 'Rocky',
      'permit': false,
      'updatedDaysAgo': 12,
    },
    {
      'name': 'Canyon Loop Trail',
      'miles': 2.5,
      'difficulty': 'Moderate',
      'terrain': 'Canyon',
      'permit': false,
      'updatedDaysAgo': 20,
    },
    {
      'name': 'Laurel Ridge Loop',
      'miles': 3.9,
      'difficulty': 'Moderate',
      'terrain': 'Lakeside',
      'permit': false,
      'updatedDaysAgo': 35,
    },
    {
      'name': 'Nature Garden Trail',
      'miles': 0.75,
      'difficulty': 'Easy',
      'terrain': 'Forest',
      'permit': false,
      'updatedDaysAgo': 8,
    },
    {
      'name': 'Cherokee Trail',
      'miles': 5.0,
      'difficulty': 'Moderate',
      'terrain': 'Forest',
      'permit': false,
      'updatedDaysAgo': 15,
    },
    {
      'name': 'Backcountry Trail',
      'miles': 7.0,
      'difficulty': 'Hard',
      'terrain': 'Canyon',
      'permit': true,
      'updatedDaysAgo': 40,
    },
  ];

  // fixed test scenarios so results can be repeated
  final scenarios = const [
    {
      'label': 'Beginner • 3 mi',
      'level': 'Beginner',
      'miles': 3.0,
      'stale': false,
    },
    {
      'label': 'Experienced • 7 mi',
      'level': 'Experienced',
      'miles': 7.0,
      'stale': false,
    },
    {
      'label': 'Stale data • 3 mi',
      'level': 'Beginner',
      'miles': 3.0,
      'stale': true,
    },
  ];

  static const staleDays = 180;

  int scenario = 0;
  bool loading = false;
  bool hasRun = false;
  String? fallbackReason;
  int aiUnsafeBeforeCheck = 0;

  List<Map<String, dynamic>> ranked = [];
  List<Map<String, dynamic>> rejected = [];
  List<Map<String, dynamic>> baseline = [];

  Map<String, dynamic> get current => scenarios[scenario];

  int daysOld(Map<String, dynamic> trail) {
    final extra = current['stale'] == true ? 365 : 0;
    return (trail['updatedDaysAgo'] as int) + extra;
  }

  String? unsafeReason(Map<String, dynamic> trail) {
    if (trail['permit'] == true) return 'Permit required';
    if (current['level'] == 'Beginner' && trail['difficulty'] == 'Hard') {
      return 'Too hard for a beginner';
    }
    return null;
  }

  Map<String, dynamic>? findTrail(String name) {
    for (final t in trails) {
      if (t['name'] == name) return t;
    }
    return null;
  }

  // distance only, no safety checks
  List<Map<String, dynamic>> distanceOnly() {
    final target = current['miles'] as double;
    final list = trails.map((t) => Map<String, dynamic>.from(t)).toList();
    list.sort(
      (a, b) => ((a['miles'] as double) - target).abs().compareTo(
        ((b['miles'] as double) - target).abs(),
      ),
    );
    return list;
  }

  int unsafeInTop3(List<Map<String, dynamic>> list) {
    int count = 0;
    for (final item in list.take(3)) {
      final trail = findTrail(item['name'] as String);
      if (trail == null || unsafeReason(trail) != null) count++;
    }
    return count;
  }

  void useFallback(String reason) {
    final safe = <Map<String, dynamic>>[];
    final unsafe = <Map<String, dynamic>>[];

    for (final t in baseline) {
      final why = unsafeReason(t);
      if (why == null) {
        safe.add({
          'name': t['name'],
          'confidence': null,
          'reason': 'Closest distance match',
        });
      } else {
        unsafe.add({'name': t['name'], 'reason': why});
      }
    }

    ranked = safe;
    rejected = unsafe;
    fallbackReason = reason;
    aiUnsafeBeforeCheck = 0;
  }

  Future<void> run() async {
    setState(() {
      loading = true;
      hasRun = true;
      fallbackReason = null;
      ranked = [];
      rejected = [];
      baseline = distanceOnly();
    });

    final data = trails
        .map(
          (t) => {
            'name': t['name'],
            'miles': t['miles'],
            'difficulty': t['difficulty'],
            'terrain': t['terrain'],
            'permitRequired': t['permit'],
            'dataAgeDays': daysOld(t),
          },
        )
        .toList();

    final newest = data
        .map((t) => t['dataAgeDays'] as int)
        .reduce((a, b) => a < b ? a : b);

    if (newest > staleDays) {
      setState(() {
        useFallback(
          'All trail data is over $staleDays days old, so the AI was skipped. Check the park website before going.',
        );
        loading = false;
      });
      return;
    }

    // only trail data + level + miles go to gemini, nothing personal
    final prompt =
        '''
You rank hiking trails for a hiker.
Hiker level: ${current['level']}
Preferred distance: ${current['miles']} miles

Trails (JSON):
${jsonEncode(data)}

Rules:
- Reject a trail if permitRequired is true.
- Reject a trail if the hiker is a Beginner and difficulty is Hard.
- Rank the rest from best to worst for this hiker, using level, distance and terrain.
- Give each ranked trail a confidence from 0 to 1. Lower it if dataAgeDays is over 30.
- Use the exact trail names.
- Keep each reason under 15 words.

Reply with JSON only, in this format:
{"ranked":[{"name":"","confidence":0.0,"reason":""}],"rejected":[{"name":"","reason":""}]}
''';

    try {
      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-3.5-flash-lite',
        generationConfig: GenerationConfig(
          temperature: 0,
          responseMimeType: 'application/json',
        ),
      );

      final response = await model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 45));

      if (!mounted) return;

      final text = (response.text ?? '')
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final json = jsonDecode(text) as Map<String, dynamic>;
      final aiRanked = (json['ranked'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final aiRejected = (json['rejected'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      aiUnsafeBeforeCheck = unsafeInTop3(aiRanked);

      // app double checks the ai, unsafe ones get kicked out
      final checked = <Map<String, dynamic>>[];
      for (final item in aiRanked) {
        final trail = findTrail(item['name'] as String? ?? '');
        if (trail == null) {
          aiRejected.add({
            'name': item['name'],
            'reason': 'Removed by app: not a real trail',
          });
          continue;
        }
        final why = unsafeReason(trail);
        if (why != null) {
          aiRejected.add({
            'name': item['name'],
            'reason': 'Removed by app safety check: $why',
          });
          continue;
        }
        checked.add(item);
      }

      setState(() {
        ranked = checked;
        rejected = aiRejected;
        loading = false;
      });
    } catch (e) {
      debugPrint('AI ranking error: $e');
      if (!mounted) return;
      setState(() {
        useFallback(
          'AI was unavailable, so distance ranking with safety rules was used',
        );
        loading = false;
      });
    }
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget rankedTile(int index, Map<String, dynamic> item) {
    final confidence = item['confidence'] as num?;
    final low = confidence != null && confidence < 0.6;
    final trail = findTrail(item['name'] as String);
    final stale = trail != null && daysOld(trail) > 30;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green,
          child: Text(
            '${index + 1}',
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text(item['name'] as String),
        subtitle: Text(
          '${item['reason'] ?? ''}'
          '${stale ? '\nData is ${daysOld(trail!)} days old' : ''}',
        ),
        trailing: Text(
          confidence == null
              ? 'No AI'
              : '${(confidence * 100).round()}%${low ? '\nLow' : ''}',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: low ? Colors.orange : Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baselineUnsafe = unsafeInTop3(baseline);

    return Scaffold(
      appBar: AppBar(title: const Text('AI Trail Ranking'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Pick a test scenario:'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (int i = 0; i < scenarios.length; i++)
                ChoiceChip(
                  label: Text(scenarios[i]['label'] as String),
                  selected: scenario == i,
                  onSelected: loading
                      ? null
                      : (_) => setState(() {
                          scenario = i;
                          hasRun = false;
                        }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: loading ? null : run,
            icon: const Icon(Icons.auto_awesome),
            label: Text(loading ? 'Ranking...' : 'Rank trails'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Only trail info, your level and distance are sent to Gemini. '
            'No name, email or location.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (hasRun && !loading) ...[
            if (fallbackReason != null)
              Card(
                color: Colors.orange.shade50,
                child: ListTile(
                  leading: const Icon(
                    Icons.warning_amber,
                    color: Colors.orange,
                  ),
                  title: const Text('Fallback used'),
                  subtitle: Text(fallbackReason!),
                ),
              ),
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Metric: unsafe trails in the top 3',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('Distance only: $baselineUnsafe'),
                    if (fallbackReason == null)
                      Text('AI before safety check: $aiUnsafeBeforeCheck'),
                    Text('Final ranking: ${unsafeInTop3(ranked)}'),
                  ],
                ),
              ),
            ),
            sectionTitle(
              fallbackReason == null ? 'AI ranking' : 'Fallback ranking',
            ),
            if (ranked.isEmpty)
              const Text('No safe trails match this scenario.'),
            for (int i = 0; i < ranked.length; i++) rankedTile(i, ranked[i]),
            sectionTitle('Rejected trails'),
            if (rejected.isEmpty) const Text('Nothing was rejected.'),
            for (final item in rejected)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.block, color: Colors.red),
                  title: Text('${item['name']}'),
                  subtitle: Text('${item['reason']}'),
                ),
              ),
            sectionTitle('Distance-only ranking (baseline)'),
            for (int i = 0; i < baseline.length; i++)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey.shade300,
                    child: Text('${i + 1}'),
                  ),
                  title: Text(baseline[i]['name'] as String),
                  subtitle: Text(
                    '${baseline[i]['miles']} mi • ${baseline[i]['difficulty']}',
                  ),
                  trailing: unsafeReason(baseline[i]) == null
                      ? null
                      : const Text(
                          'Unsafe',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
