import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/gallery_saver_service.dart';

class PhotoSyncGalleryScreen extends StatefulWidget {
  const PhotoSyncGalleryScreen({super.key});

  @override
  State<PhotoSyncGalleryScreen> createState() => _PhotoSyncGalleryScreenState();
}

class _PhotoSyncGalleryScreenState extends State<PhotoSyncGalleryScreen> {
  bool _loading = true;
  List<FileSystemEntity> _files = const [];

  Future<Directory> _photosyncDir() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory('${root.path}/photosync');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
    });

    final dir = await _photosyncDir();
    final items = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.png'))
        .toList();

    items.sort((a, b) {
      final am = a.statSync().modified;
      final bm = b.statSync().modified;
      return bm.compareTo(am);
    });

    setState(() {
      _files = items;
      _loading = false;
    });
  }

  Future<void> _ensureGalleryPermissions() async {
    if (!Platform.isAndroid) return;
    final photos = await Permission.photos.request();
    if (photos.isGranted) return;
    await Permission.storage.request();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'PhotoSync',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFE35205)),
            )
          : _files.isEmpty
              ? Center(
                  child: Text(
                    'No PhotoSync images yet.',
                    style: TextStyle(color: Colors.white.withOpacity(0.7)),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: _files.length,
                  itemBuilder: (context, index) {
                    final file = _files[index] as File;
                    return GestureDetector(
                      onTap: () async {
                        final changed = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                _PhotoSyncViewerScreen(file: file),
                          ),
                        );
                        if (changed == true) {
                          await _load();
                        }
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          color: Colors.white10,
                          child: Image.file(
                            file,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Center(
                                child: Icon(Icons.broken_image,
                                    color: Colors.white.withOpacity(0.5)),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _PhotoSyncViewerScreen extends StatefulWidget {
  final File file;

  const _PhotoSyncViewerScreen({required this.file});

  @override
  State<_PhotoSyncViewerScreen> createState() => _PhotoSyncViewerScreenState();
}

class _PhotoSyncViewerScreenState extends State<_PhotoSyncViewerScreen> {
  bool _busy = false;

  Future<void> _ensureGalleryPermissions() async {
    if (!Platform.isAndroid) return;
    final photos = await Permission.photos.request();
    if (photos.isGranted) return;
    await Permission.storage.request();
  }

  Future<void> _saveToDeviceGallery() async {
    setState(() {
      _busy = true;
    });
    try {
      final bytes = await widget.file.readAsBytes();
      await _ensureGalleryPermissions();
      final name =
          'photosync_${DateTime.now().millisecondsSinceEpoch}';
      final ok = await GallerySaverService.savePngToGallery(
        bytes: Uint8List.fromList(bytes),
        name: name,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok
              ? 'Saved to device gallery'
              : 'Could not save. Check Photos/Storage permission.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
    });
    try {
      if (await widget.file.exists()) {
        await widget.file.delete();
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _busy ? null : _delete,
            icon: const Icon(Icons.delete, color: Colors.red),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image.file(widget.file),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.08), width: 1),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _busy ? null : _saveToDeviceGallery,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.download),
                label: const Text('Save to Phone Gallery'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE35205),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

