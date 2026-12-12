import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'discover_trails_screen.dart';

class TrailDetailScreen extends StatefulWidget {
  final Trail trail;
  final VoidCallback onBack;
  final VoidCallback onStart;

  const TrailDetailScreen({
    super.key,
    required this.trail,
    required this.onBack,
    required this.onStart,
  });

  @override
  State<TrailDetailScreen> createState() =>
      _TrailDetailScreenState();
}

class _TrailDetailScreenState extends State<TrailDetailScreen> {
  bool mapFailed = false;

  static const details = {
    'Walk-Up Trail': (
      LatLng(33.813, -84.159),
      '1–2 hr round trip',
    ),

    'Canyon Loop Trail': (
      LatLng(32.068647, -84.914480),
      '2 hr',
    ),

    'Laurel Ridge Loop': (
      LatLng(34.158579, -84.073478),
      '2 hr',
    ),

    'Nature Garden Trail': (
      LatLng(33.806717, -84.157634),
      '20 min',
    ),

    'Cherokee Trail': (
      LatLng(33.809892, -84.144905),
      '2.5–3.5 hr',
    ),

    'Backcountry Trail': (
      LatLng(32.062386, -84.918300),
      '6+ hr',
    ),
  };


  Widget mapPreview(LatLng point) {
    if (mapFailed) {
      return Center(
        child: TextButton.icon(
          onPressed: () {
            setState(() => mapFailed = false);
          },
          icon: const Icon(Icons.refresh),
          label: const Text('Map unavailable. Retry'),
        ),
      );
    }

    return FlutterMap(
      options: MapOptions(
        initialCenter: point,
        initialZoom: 14,
        maxZoom: 19,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),

      children: [
        TileLayer(
          urlTemplate:
              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.bigfoot',
          panBuffer: 0,
          evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
          errorTileCallback: (_, _, _) {
            if (mounted && !mapFailed) {
              setState(() => mapFailed = true);
            }
          },
        ),

        MarkerLayer(
          markers: [
            Marker(
              point: point,
              alignment: Alignment.topCenter,
              width: 44,
              height: 44,
              child: const Icon(
                Icons.location_pin,
                color: Colors.red,
                size: 44,
              ),
            ),
          ],
        ),

        SimpleAttributionLayer.singleLink(
          text: '© OpenStreetMap contributors',
          onTap: () => launchUrl(
            Uri.parse('https://www.openstreetmap.org/copyright'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final trail = widget.trail;
    final detail = details[trail.name];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },

      child: Scaffold(
        appBar: AppBar(
          title: const Text('Trail Detail'),
          centerTitle: true,
          leading: BackButton(
            onPressed: widget.onBack,
          ),
        ),

        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),

            child: ListView(
              padding: const EdgeInsets.all(20),

              children: [
             
                if (detail != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 220,
                      child: mapPreview(detail.$1),
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Approximate trail area • No route guidance',
                  ),
                ],

                const SizedBox(height: 24),

           
                Text(
                  trail.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),

          
                Text(trail.park),

                const SizedBox(height: 16),

 
                Text(
                  trail.info,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

      
                if (detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Estimated time: ${detail.$2}',
                    ),
                  ),

                const SizedBox(height: 16),

     
                Text(trail.description),

                const SizedBox(height: 24),

      
                FilledButton.icon(
                  onPressed: widget.onStart,
                  icon: const Icon(Icons.hiking),
                  label: const Text('Start Trail'),

                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}