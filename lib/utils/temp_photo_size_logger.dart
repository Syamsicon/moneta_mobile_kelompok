import 'dart:io';

import 'package:flutter/widgets.dart';

/// Temporary debug utility to inspect taken photo file size and pixel dimensions.
/// Safe to remove once photo size measurements are finished.
class TempPhotoSizeLogger {
  const TempPhotoSizeLogger._();

  static Future<void> logPhotoSize(
    String path, {
    String source = 'camera',
  }) async {
    try {
      final file = File(path);
      if (!await file.exists()) {
        debugPrint(
          '[TempPhotoSizeLogger] source=$source | file not found | path=$path',
        );
        return;
      }

      final bytes = await file.readAsBytes();
      final byteLength = bytes.lengthInBytes;
      final kb = byteLength / 1024;
      final mb = byteLength / (1024 * 1024);

      String resolution = 'unknown';
      try {
        final image = await decodeImageFromList(bytes);
        try {
          resolution = '${image.width}x${image.height}px';
        } finally {
          image.dispose();
        }
      } catch (_) {
        resolution = 'decode_failed';
      }

      debugPrint(
        '[TempPhotoSizeLogger] source=$source | '
        'size=${kb.toStringAsFixed(1)} KB '
        '(${mb.toStringAsFixed(2)} MB, $byteLength B) | '
        'resolution=$resolution | path=$path',
      );
    } catch (e) {
      debugPrint(
        '[TempPhotoSizeLogger] source=$source | failed to read photo size: $e',
      );
    }
  }
}
