import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../models/walk_session.dart';
import '../providers/walk_provider.dart';
import '../main.dart'; // Import for MainNavigation
import 'history_screen.dart'; // Added missing import
import 'share_activity_screen.dart';

class SummaryScreen extends StatefulWidget {
  final WalkSession session;
  const SummaryScreen({super.key, required this.session});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  MapboxMap? _mapboxMap;
  PolylineAnnotationManager? _polylineManager;
  bool _routeRendered = false;

  Future<void> _renderRouteIfPossible() async {
    if (_routeRendered) return;
    final map = _mapboxMap;
    final mgr = _polylineManager;
    if (map == null || mgr == null) return;

    final route = widget.session.route;
    if (route.isEmpty) return;

    final coords = route.map((p) => Position(p.longitude, p.latitude)).toList();

    // Add a black outline for better contrast (drawn FIRST so it is underneath)
    await mgr.create(
      PolylineAnnotationOptions(
        geometry: LineString(coordinates: coords),
        lineColor: Colors.black.value,
        lineWidth: 16.0,
        lineOpacity: 0.6,
        lineJoin: LineJoin.ROUND,
      ),
    );

    // Draw the route with a brighter neon orange line (drawn SECOND so it is on top)
    await mgr.create(
      PolylineAnnotationOptions(
        geometry: LineString(coordinates: coords),
        lineColor: const Color(0xFFFF5722).value, // Neon Orange fixed value
        lineWidth: 8.0,
        lineOpacity: 1.0,
        lineJoin: LineJoin.ROUND,
      ),
    );

    _routeRendered = true;

    // Calculate bounds to fit the route in view
    var minLat = 90.0, maxLat = -90.0, minLng = 180.0, maxLng = -180.0;
    for (final p in route) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    final centerLat = (minLat + maxLat) / 2;
    final centerLng = (minLng + maxLng) / 2;

    final span = (maxLat - minLat).abs() + (maxLng - minLng).abs();
    final zoom = span > 0.2
        ? 10.0
        : span > 0.1
            ? 11.0
            : span > 0.05
                ? 12.0
                : span > 0.02
                    ? 13.0
                    : span > 0.01
                        ? 14.0
                        : 15.5;

    await map.setCamera(CameraOptions(
      center: Point(coordinates: Position(centerLng, centerLat)),
      zoom: zoom,
    ));
  }

  void _onMapCreated(MapboxMap map) async {
    _mapboxMap = map;
    _polylineManager = await map.annotations.createPolylineAnnotationManager();

    // Enable gestures (zoom, scroll, etc)
    await map.gestures.updateSettings(GesturesSettings(
      pinchToZoomEnabled: true,
      scrollEnabled: true,
      doubleTapToZoomInEnabled: true,
      quickZoomEnabled: true,
    ));

    // Ensure style is loaded before rendering
    for (final delay in const [
      Duration(milliseconds: 500),
      Duration(milliseconds: 1000),
      Duration(milliseconds: 2000),
    ]) {
      await Future.delayed(delay);
      if (!mounted) return;
      await _renderRouteIfPossible();
      if (_routeRendered) break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Expanded(
                            child: Text(
                              'Session Summary',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Text(
                            widget.session.activityType,
                            style: const TextStyle(
                                color: Color(0xFFE35205),
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 260,
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white12, width: 2),
                      ),
                      child: Stack(
                        children: [
                          MapWidget(
                            key: const ValueKey('summary_map'),
                            styleUri: MapboxStyles.DARK,
                            onMapCreated: _onMapCreated,
                            gestureRecognizers: <Factory<
                                OneSequenceGestureRecognizer>>{
                              Factory<OneSequenceGestureRecognizer>(
                                () => EagerGestureRecognizer(),
                              ),
                            },
                          ),
                          Positioned(
                            right: 12,
                            bottom: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Text(
                                'Route: ${widget.session.route.length} pts',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _StatItem(
                                label: 'Total Steps',
                                value: widget.session.steps.toString(),
                                icon: Icons.directions_walk,
                                color: const Color(0xFF4CAF50),
                              ),
                              _StatItem(
                                label: 'Kilometers',
                                value: widget.session.distanceKm
                                    .toStringAsFixed(2),
                                icon: Icons.straighten,
                                color: const Color(0xFF2196F3),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _StatItem(
                                label: 'Duration',
                                value: widget.session.formattedDuration,
                                icon: Icons.timer,
                                color: const Color(0xFFFF9800),
                              ),
                              _StatItem(
                                label: 'Avg Pace',
                                value: widget.session.formattedPace,
                                icon: Icons.speed,
                                color: const Color(0xFFE91E63),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Consumer<WalkProvider>(
                            builder: (context, walk, _) {
                              final weight = walk.userProfile?.weightKg ?? 70.0;
                              final calories =
                                  widget.session.distanceKm * weight;
                              final fatBurned = (calories * 0.4) / 9;

                              return Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _StatItem(
                                    label: 'Calories (kcal)',
                                    value: calories.toStringAsFixed(1),
                                    icon: Icons.local_fire_department,
                                    color: const Color(0xFFFF5722),
                                  ),
                                  _StatItem(
                                    label: 'Fat Burned (g)',
                                    value: fatBurned.toStringAsFixed(1),
                                    icon: Icons.opacity,
                                    color: const Color(0xFFFFC107),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ShareActivityScreen(
                                      session: widget.session),
                                ),
                              );
                            },
                            icon: const Icon(Icons.share),
                            label: const Text(
                              'Share Activity',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE35205),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 8,
                            ),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () async {
                              // Ensure history is refreshed before navigating
                              final walk = context.read<WalkProvider>();
                              await walk.loadHistory();

                              if (!context.mounted) return;

                              // Push directly to HistoryScreen instead of MainNavigation
                              // to ensure it shows up immediately on top of the stack.
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const HistoryScreen(),
                                ),
                                (route) => false,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white38),
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              'DONE',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
