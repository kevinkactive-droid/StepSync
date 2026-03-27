import 'dart:typed_data';
import 'package:flutter/services.dart';

class GallerySaverService {
  static const MethodChannel _channel = MethodChannel('stepsync/gallery');

  static Future<bool> savePngToGallery({
    required Uint8List bytes,
    required String name,
  }) async {
    final result = await _channel.invokeMethod<bool>('saveImage', {
      'bytes': bytes,
      'name': name,
    });
    return result ?? false;
  }
}

