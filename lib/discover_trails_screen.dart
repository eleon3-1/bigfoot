import 'package:flutter/material.dart';

class Trail {
  final String name;
  final String park;
  final num miles;
  final String difficulty;
  final String terrain;
  final IconData icon;
  final String description;

  const Trail(
    this.name,
    this.park,
    this.miles,
    this.difficulty,
    this.terrain,
    this.icon,
    this.description,
  );

  String get info => '$miles mi • $difficulty • $terrain';
}

class DiscoverTrailsScreen extends StatefulWidget {
  final ValueChanged<int> selectTab;

  const DiscoverTrailsScreen({
    super.key,
    required this.selectTab,
  });

  @override
  State<DiscoverTrailsScreen> createState() =>
      _DiscoverTrailsScreenState();
}

class _DiscoverTrailsScreenState
    extends State<DiscoverTrailsScreen> {

  final search = TextEditingController();

  String distance = 'All';
  String difficulty = 'All';
  String terrain = 'All';

  static const trails = [

    Trail(
      'Walk-Up Trail',
      'Stone Mountain Park',
      2,
      'Hard',
      'Rocky',
      Icons.terrain,
      'A one-mile granite climb to the summit. '
      'The distance includes the return walk.',
    ),

    Trail(
      'Canyon Loop Trail',
      'Providence Canyon',
      2.5,
      'Moderate',
      'Canyon',
      Icons.landscape_outlined,
      'An easy to moderate loop around nine '
      'canyons in Georgia’s Little Grand Canyon.',
    ),

    Trail(
      'Laurel Ridge Loop',
      'Lake Lanier',
      3.9,
      'Moderate',
      'Lakeside',
      Icons.waves,
      'Wooded ridges and views of Lake Lanier '
      'and the Chattahoochee River.',
    ),

    Trail(
      'Nature Garden Trail',
      'Stone Mountain Park',
      0.75,
      'Easy',
      'Forest',
      Icons.park,
      'A short loop through an oak and hickory '
      'forest with native plant signs.',
    ),

    Trail(
      'Cherokee Trail',
      'Stone Mountain Park',
      5,
      'Moderate',
      'Forest',
      Icons.forest,
      'A loop around the mountain with wooded '
      'paths, water views and a covered bridge.',
    ),

    Trail(
      'Backcountry Trail',
      'Providence Canyon',
      7,
      'Hard',
      'Canyon',
      Icons.hiking,
      'A rugged forest loop with steep sections '
      'and canyon overlooks. A permit is required.',
    ),
  ];

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void reset() {
    setState(() {
      search.clear();
      distance = 'All';
      difficulty = 'All';
      terrain = 'All';
    });
  }

  bool matches(Trail trail) {
    final query = search.text
        .trim()
        .toLowerCase()
        .replaceAll('-', ' ');

    final text =
        '${trail.name} ${trail.park} ${trail.description}'
            .toLowerCase()
            .replaceAll('-', ' ');

    final inRange = switch (distance) {
      'Under 3 mi' => trail.miles < 3,
      '3–5 mi' => trail.miles >= 3 && trail.miles <= 5,
      'Over 5 mi' => trail.miles > 5,
      _ => true,
    };

    return text.contains(query) &&
        inRange &&
        (difficulty == 'All' ||
            trail.difficulty == difficulty) &&
        (terrain == 'All' ||
            trail.terrain == terrain);
  }

  Widget filter(
    String label,
    String value,
    List<String> choices,
    ValueChanged<String> update,
  ) {
    final active = value != 'All';

    return PopupMenuButton<String>(
      tooltip: 'Filter by $label',

      initialValue: value,

      onSelected: (choice) {
        setState(() {
          update(choice);
        });
      },

      itemBuilder: (_) => [
        for (final choice in ['All', ...choices])
          PopupMenuItem(
            value: choice,
            child: Text(choice),
          ),
      ],

      child: Chip(
        backgroundColor:
            active ? Colors.green.shade100 : null,

        label: Row(
          mainAxisSize: MainAxisSize.min,

          children: [
            Text(active ? value : label),

            const Icon(
              Icons.arrow_drop_down,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  void showTrail(Trail trail) {
    FocusScope.of(context).unfocus();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,

      builder: (sheet) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          24, 0, 24, 28,
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            Text(
              trail.name,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall,
            ),

            Text(trail.park),

            const SizedBox(height: 16),

            Text(
              trail.info,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Text(trail.description),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: () {
                Navigator.pop(sheet);
                widget.selectTab(2);
              },

              icon: const Icon(Icons.hiking),

              label: const Text('Open Record'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = trails.where(matches).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Trails'),
        centerTitle: true,
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 560,
          ),

          child: ListView(
            padding: const EdgeInsets.all(16),

            keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,

            children: [

    
              TextField(
                controller: search,

                onChanged: (_) {
                  setState(() {});
                },

                textInputAction: TextInputAction.search,

                decoration: InputDecoration(
                  hintText: 'Search trails or parks',

                  prefixIcon: const Icon(Icons.search),

                  border: const OutlineInputBorder(),

                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',

                          icon: const Icon(Icons.close),

                          onPressed: () {
                            setState(() {
                              search.clear();
                            });
                          },
                        ),
                ),
              ),

              const SizedBox(height: 12),

    
              Wrap(
                spacing: 8,

                children: [
                  filter(
                    'Distance',
                    distance,
                    [
                      'Under 3 mi',
                      '3–5 mi',
                      'Over 5 mi',
                    ],
                    (value) => distance = value,
                  ),

                  filter(
                    'Difficulty',
                    difficulty,
                    [
                      'Easy',
                      'Moderate',
                      'Hard',
                    ],
                    (value) => difficulty = value,
                  ),

                  filter(
                    'Terrain',
                    terrain,
                    [
                      'Rocky',
                      'Canyon',
                      'Lakeside',
                      'Forest',
                    ],
                    (value) => terrain = value,
                  ),
                ],
              ),

              Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,

                children: [
                  Text(
                    '${results.length} '
                    '${results.length == 1 ? "trail" : "trails"}',
                  ),

                  TextButton(
                    onPressed: reset,
                    child: const Text('Clear all'),
                  ),
                ],
              ),

              if (results.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 32,
                  ),

                  child: Text(
                    'No trails found. Try another '
                    'search or clear the filters.',
                    textAlign: TextAlign.center,
                  ),
                ),

              for (final trail in results)
                Card(
                  margin: const EdgeInsets.only(
                    bottom: 12,
                  ),

                  child: ListTile(
                    onTap: () => showTrail(trail),

                    leading: CircleAvatar(
                      backgroundColor:
                          Colors.green.shade100,

                      child: Icon(
                        trail.icon,
                        color: Colors.green.shade900,
                      ),
                    ),

                    title: Text(trail.name),

                    subtitle: Text(
                      '${trail.park}\n${trail.info}',
                    ),

                    isThreeLine: true,

                    trailing: const Icon(
                      Icons.chevron_right,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}