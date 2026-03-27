import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/walk_session.dart';
import '../providers/walk_provider.dart';
import 'photosync_gallery_screen.dart';

class ShareActivityScreen extends StatefulWidget {
  final WalkSession session;

  const ShareActivityScreen({super.key, required this.session});

  @override
  State<ShareActivityScreen> createState() => _ShareActivityScreenState();
}

class _ShareActivityScreenState extends State<ShareActivityScreen> {
  final GlobalKey _globalKey = GlobalKey();

  bool _isSharing = false;

  Future<ui.Image> _decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  Future<Uint8List> _captureOverlayPngBytes() async {
    await Future.delayed(const Duration(milliseconds: 100));
    final boundary =
        _globalKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<void> _cameraOverlayAndSave(BuildContext context) async {
    setState(() {
      _isSharing = true;
    });

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.camera);
      if (picked == null) return;

      await WidgetsBinding.instance.endOfFrame;
      final overlayBytes = await _captureOverlayPngBytes();

      final photoBytes = await File(picked.path).readAsBytes();
      final photoImage = await _decodeImage(photoBytes);
      final overlayImage = await _decodeImage(overlayBytes);

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final photoSize =
          Size(photoImage.width.toDouble(), photoImage.height.toDouble());
      canvas.drawImage(photoImage, Offset.zero, Paint());

      final targetWidth = photoSize.width * 0.9;
      final overlayScale = targetWidth / overlayImage.width;
      final targetHeight = overlayImage.height * overlayScale;
      final dx = (photoSize.width - targetWidth) / 2;
      final dy = photoSize.height * 0.06;

      final src = Rect.fromLTWH(
        0,
        0,
        overlayImage.width.toDouble(),
        overlayImage.height.toDouble(),
      );
      final dst = Rect.fromLTWH(dx, dy, targetWidth, targetHeight);
      canvas.drawImageRect(overlayImage, src, dst, Paint());

      final picture = recorder.endRecording();
      final composed = await picture.toImage(
        photoImage.width,
        photoImage.height,
      );
      final png = await composed.toByteData(format: ui.ImageByteFormat.png);
      final composedBytes = png!.buffer.asUint8List();

      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/photosync');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final name = 'photosync_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(composedBytes);

      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PhotoSyncGalleryScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera save failed')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  String _routeText() {
    final route = widget.session.route;
    if (route.length < 2) return 'Route: Not available';
    final start = route.first;
    final end = route.last;
    final origin =
        '${start.latitude.toStringAsFixed(6)},${start.longitude.toStringAsFixed(6)}';
    final dest =
        '${end.latitude.toStringAsFixed(6)},${end.longitude.toStringAsFixed(6)}';
    final link =
        'https://www.google.com/maps/dir/?api=1&origin=$origin&destination=$dest&travelmode=walking';
    return 'Route: $link';
  }

  String _statsText({required WalkProvider walk}) {
    final name = walk.userProfile?.name;
    final distance = widget.session.distanceKm.toStringAsFixed(2);
    final steps = widget.session.steps.toString();
    final time = widget.session.formattedDuration;
    final by = (name != null && name.isNotEmpty) ? '\nBy: $name' : '';
    final route = _routeText();
    return 'StepSync Activity\nDistance: $distance km\nSteps: $steps\nTime: $time\n$route$by';
  }

  Future<void> _shareImage() async {
    setState(() {
      _isSharing = true;
    });

    try {
      // Small delay to ensure the UI is fully painted before capturing
      await Future.delayed(const Duration(milliseconds: 100));

      RenderRepaintBoundary boundary = _globalKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      final directory = await getTemporaryDirectory();
      final imagePath =
          await File('${directory.path}/stepsync_activity.png').create();
      await imagePath.writeAsBytes(pngBytes);

      final walk = context.read<WalkProvider>();
      await Share.shareXFiles(
        [XFile(imagePath.path)],
        text: _statsText(walk: walk),
      );
    } catch (e) {
      debugPrint('Error sharing image: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  BoxDecoration _getBackgroundDecoration() {
    return const BoxDecoration(color: Colors.transparent);
  }

  @override
  Widget build(BuildContext context) {
    final walk = context.watch<WalkProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A), // Dark app background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Share Activity',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: RepaintBoundary(
                  key: _globalKey,
                  child: Container(
                    width: 320,
                    padding: const EdgeInsets.all(24.0),
                    decoration: _getBackgroundDecoration(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // App Branding
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.directions_walk,
                                color: Colors.white, size: 28),
                            const SizedBox(width: 8),
                            const Text(
                              'StepSync',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Activity Completed!',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 20),

                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.transparent),
                          ),
                          child: SizedBox(
                            height: 110,
                            width: double.infinity,
                            child: _RoutePreview(route: widget.session.route),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Stats Grid
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatItem('Distance',
                                '${widget.session.distanceKm.toStringAsFixed(2)} km'),
                            _buildStatItem('Steps', '${widget.session.steps}'),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatItem(
                                'Time', widget.session.formattedDuration),
                            _buildStatItem('Type', widget.session.activityType),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // User Info (optional touch)
                        if (walk.userProfile != null)
                          Text(
                            'Completed by ${walk.userProfile!.name}',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Customization & Actions
          Container(
            padding: const EdgeInsets.all(24.0),
            decoration: const BoxDecoration(
              color: Color(0xFF111827),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSharing ? null : _shareImage,
                    icon: _isSharing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.share),
                    label: Text(_isSharing
                        ? 'Preparing...'
                        : 'Share to Instagram / Facebook'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE35205),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isSharing
                        ? null
                        : () => _cameraOverlayAndSave(context),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('PhotoSync'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PhotoSyncGalleryScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('PhotoSync Gallery'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _RoutePreview extends StatelessWidget {
  final List<WalkPoint> route;

  const _RoutePreview({required this.route});

  @override
  Widget build(BuildContext context) {
    if (route.length < 2) {
      return Center(
        child: Text(
          'No route data',
          style: TextStyle(color: Colors.white.withOpacity(0.6)),
        ),
      );
    }

    return CustomPaint(
      painter: _RoutePainter(route),
      child: const SizedBox.expand(),
    );
  }
}

class _RoutePainter extends CustomPainter {
  final List<WalkPoint> route;

  _RoutePainter(this.route);

  @override
  void paint(Canvas canvas, Size size) {
    if (route.length < 2) return;

    const padding = 10.0;
    double minLat = route.first.latitude;
    double maxLat = route.first.latitude;
    double minLng = route.first.longitude;
    double maxLng = route.first.longitude;

    for (final p in route) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    final w = (size.width - padding * 2).clamp(1.0, double.infinity);
    final h = (size.height - padding * 2).clamp(1.0, double.infinity);

    Offset mapPoint(WalkPoint p) {
      final latSpan = (maxLat - minLat).abs();
      final lngSpan = (maxLng - minLng).abs();
      final safeLatSpan = latSpan == 0 ? 1e-9 : latSpan;
      final safeLngSpan = lngSpan == 0 ? 1e-9 : lngSpan;

      final scaleX = w / safeLngSpan;
      final scaleY = h / safeLatSpan;
      final scale = scaleX < scaleY ? scaleX : scaleY;

      final drawW = safeLngSpan * scale;
      final drawH = safeLatSpan * scale;

      final left = padding + (w - drawW) / 2;
      final top = padding + (h - drawH) / 2;

      final x = (p.longitude - minLng) * scale;
      final y = (maxLat - p.latitude) * scale;
      return Offset(left + x, top + y);
    }

    final scale = (size.shortestSide / 150).clamp(0.6, 1.2);
    final outlineWidth = 16.0 * scale;
    final lineWidth = 8.0 * scale;

    final outlinePaint = Paint()
      ..color = Colors.black.withOpacity(0.6)
      ..strokeWidth = outlineWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final linePaint = Paint()
      ..color = const Color(0xFFFF5722)
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(mapPoint(route.first).dx, mapPoint(route.first).dy);
    for (int i = 1; i < route.length; i++) {
      final pt = mapPoint(route[i]);
      path.lineTo(pt.dx, pt.dy);
    }

    canvas.drawPath(path, outlinePaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) {
    return oldDelegate.route != route;
  }
}
