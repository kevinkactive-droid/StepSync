import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../providers/walk_provider.dart';
import '../models/walk_session.dart';
import 'summary_screen.dart';
import 'history_screen.dart';
import 'welcome_screen.dart';
import 'profile_screen.dart';
import 'update_status_screen.dart';
import 'auth_screen.dart';

import '../providers/auth_provider.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen>
    with TickerProviderStateMixin {
  MapboxMap? _mapboxMap;
  PolylineAnnotationManager? _polylineManager;
  PolylineAnnotation? _routeAnnotation;
  bool _mapReady = false;

  String _selectedSport = 'Run';
  final List<Map<String, dynamic>> _sports = [
    {'name': 'Run', 'icon': Icons.directions_run},
    {'name': 'Ride', 'icon': Icons.directions_bike},
    {'name': 'Walking', 'icon': Icons.directions_walk},
  ];

  @override
  void initState() {
    super.initState();
  }

  void _onMapCreated(MapboxMap map) async {
    _mapboxMap = map;
    _polylineManager = await map.annotations.createPolylineAnnotationManager();
    setState(() => _mapReady = true);

    // Auto locate & Show location on map
    await map.location.updateSettings(LocationComponentSettings(
      enabled: true,
      pulsingEnabled: true,
      showAccuracyRing: true,
    ));
  }

  Future<void> _updateMapRoute(List<WalkPoint> route, WalkProvider walk) async {
    if (!_mapReady || _mapboxMap == null || route.isEmpty) return;
    final coords = route.map((p) => Position(p.longitude, p.latitude)).toList();
    if (_routeAnnotation != null && _polylineManager != null) {
      _routeAnnotation!.geometry = LineString(coordinates: coords);
      await _polylineManager!.update(_routeAnnotation!);
    } else if (_polylineManager != null) {
      _routeAnnotation = await _polylineManager!.create(
        PolylineAnnotationOptions(
          geometry: LineString(coordinates: coords),
          lineColor: 0xFFFF5722, // Orange route
          lineWidth: 5.0,
          lineOpacity: 0.9,
        ),
      );
    }

    if (walk.status == WalkStatus.active) {
      final last = route.last;
      _mapboxMap?.flyTo(
        CameraOptions(
          center: Point(coordinates: Position(last.longitude, last.latitude)),
          zoom: 16,
        ),
        MapAnimationOptions(duration: 500),
      );
    }
  }

  void _navigateToProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  void _navigateToUpdateStatus(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const UpdateStatusScreen()),
    );
  }

  Future<void> _showGoalDialog(BuildContext context) async {
    final walk = context.read<WalkProvider>();
    final controller = TextEditingController(
      text: walk.goalKm != null ? walk.goalKm!.toStringAsFixed(2) : '',
    );
    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2035),
          title: const Text('Set Goal (km)',
              style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'e.g. 5',
              hintStyle: TextStyle(color: Colors.white38),
              enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white38)),
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFE35205))),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              onPressed: () async {
                final value = double.tryParse(controller.text.trim());
                await walk.setGoalKm(value);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE35205)),
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<WalkProvider>(
      builder: (context, walk, _) {
        if (_mapReady &&
            walk.status == WalkStatus.active &&
            walk.currentSession?.route.isNotEmpty == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _updateMapRoute(walk.currentSession!.route, walk);
          });
        }
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              // Full Screen Map
              Positioned.fill(
                child: MapWidget(
                  key: const ValueKey('mapbox'),
                  styleUri: MapboxStyles.DARK,
                  onMapCreated: _onMapCreated,
                ),
              ),

              // Top Bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const HistoryScreen()),
                            );
                          },
                          child: const Text('History',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 16)),
                        ),
                        Text(
                          walk.status == WalkStatus.active
                              ? walk.currentSession!.activityType
                              : 'Ready',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.settings, color: Colors.white),
                          onSelected: (value) async {
                            if (value == 'home') {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const WelcomeScreen()),
                                (route) => false,
                              );
                            } else if (value == 'update_status') {
                              _navigateToUpdateStatus(context);
                            } else if (value == 'goal') {
                              _showGoalDialog(context);
                            } else if (value == 'logout') {
                              final auth = context.read<AuthProvider>();
                              final walk = context.read<WalkProvider>();
                              await auth.logout(walk);
                              if (context.mounted) {
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const AuthScreen()),
                                  (route) => false,
                                );
                              }
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'home',
                              child: Row(
                                children: [
                                  Icon(Icons.home,
                                      color: Colors.white, size: 20),
                                  SizedBox(width: 8),
                                  Text('Home',
                                      style: TextStyle(color: Colors.white)),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'update_status',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_document,
                                      color: Colors.white, size: 20),
                                  SizedBox(width: 8),
                                  Text('Update Status',
                                      style: TextStyle(color: Colors.white)),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'goal',
                              child: Row(
                                children: [
                                  Icon(Icons.flag_outlined,
                                      color: Colors.white, size: 20),
                                  SizedBox(width: 8),
                                  Text('Goal',
                                      style: TextStyle(color: Colors.white)),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'logout',
                              child: Row(
                                children: [
                                  Icon(Icons.logout,
                                      color: Colors.red, size: 20),
                                  SizedBox(width: 8),
                                  Text('Logout',
                                      style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Sheet Layout
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: walk.status == WalkStatus.idle
                    ? _buildSportSelection(walk)
                    : _buildActiveTracking(walk),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSportSelection(WalkProvider walk) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Choose a Sport',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Your Top Sports',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _sports.map((sport) {
                final isSelected = _selectedSport == sport['name'];
                return GestureDetector(
                  onTap: () => setState(() => _selectedSport = sport['name']),
                  child: Column(
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFE35205)
                              : Colors.white10,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(sport['icon'] as IconData,
                            color: Colors.white, size: 35),
                      ),
                      const SizedBox(height: 12),
                      Text(sport['name'] as String,
                          style: TextStyle(
                              color: isSelected
                                  ? const Color(0xFFE35205)
                                  : Colors.white60,
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final started =
                      await walk.startWalk(activityType: _selectedSport);
                  if (started && _mapboxMap != null) {
                    final pos = await walk.getCurrentPosition();
                    if (pos != null) {
                      _mapboxMap!.flyTo(
                        CameraOptions(
                          center: Point(
                              coordinates:
                                  Position(pos.longitude, pos.latitude)),
                          zoom: 16,
                        ),
                        MapAnimationOptions(duration: 1000),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE35205),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('START STEPSYNC',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTracking(WalkProvider walk) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatColumn(
                  label: 'Step Count', value: walk.currentSteps.toString()),
              _StatColumn(
                  label: 'Distance (KM)',
                  value: walk.currentDistanceKm.toStringAsFixed(2)),
            ],
          ),
          const SizedBox(height: 24),
          Consumer<WalkProvider>(
            builder: (context, walk, _) => Text(
              walk.formattedDuration,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 48,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (walk.status == WalkStatus.active)
                _CircleButton(
                    icon: Icons.pause,
                    color: Colors.orange,
                    onTap: walk.pauseWalk),
              if (walk.status == WalkStatus.paused)
                _CircleButton(
                    icon: Icons.play_arrow,
                    color: Colors.green,
                    onTap: walk.resumeWalk),
              const SizedBox(width: 40),
              _CircleButton(
                  icon: Icons.stop,
                  color: Colors.red,
                  onTap: () => _confirmStop(walk)),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmStop(WalkProvider walk) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title:
            const Text('Stop Session?', style: TextStyle(color: Colors.white)),
        content: const Text('Do you want to save your progress?',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white70),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE35205),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final session = await walk.stopWalk();
              if (session != null && mounted) {
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SummaryScreen(session: session)));
              }
            },
            child: const Text('Save & Stop',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label, value;
  const _StatColumn({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 14)),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _CircleButton(
      {required this.icon, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: const CircleBorder(),
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 70,
          height: 70,
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white, size: 35),
        ),
      ),
    );
  }
}
