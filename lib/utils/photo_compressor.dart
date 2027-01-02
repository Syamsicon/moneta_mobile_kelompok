import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';

typedef PhotoCompressDelegate = Future<File?> Function({
  required String sourcePath,
  required String targetPath,
  required int minWidth,
  required int minHeight,
  required int quality,
});

class _CompressionStage {
  final int minWidth;
  final int minHeight;
  final List<int> qualities;

  const _CompressionStage({
    required this.minWidth,
    required this.minHeight,
    required this.qualities,
  });
}

class PhotoCompressor {
  const PhotoCompressor._();

  /// Strict maximum file size for transaction proof photos: 500 KB (512,000 bytes).
  static const int maxPhotoBytes = 500 * 1024;

  static const List<_CompressionStage> _stages = [
    // Stage 1: preserve full 1080x1440 resolution first so receipt text stays sharp.
    _CompressionStage(
      minWidth: 1080,
      minHeight: 1440,
      qualities: [65, 55, 45, 35],
    ),
    // Stage 2: progressively downscale dimensions if still above 500 KB.
    _CompressionStage(
      minWidth: 960,
      minHeight: 1280,
      qualities: [60, 45, 30],
    ),
    _CompressionStage(
      minWidth: 800,
      minHeight: 1067,
      qualities: [55, 40, 25],
    ),
    _CompressionStage(
      minWidth: 640,
      minHeight: 853,
      qualities: [50, 35, 25],
    ),
    _CompressionStage(
      minWidth: 480,
      minHeight: 640,
      qualities: [45, 30, 20],
    ),
  ];

  /// Ensures the photo at [sourcePath] is strictly <= [maxBytes].
  ///
  /// Returns:
  /// - [sourcePath] immediately if the file is already <= [maxBytes].
  /// - A compressed JPEG temp file path guaranteed to be <= [maxBytes].
  /// - `null` if the file is missing or cannot be compressed within [maxBytes].
  static Future<String?> compressToMaxSize(
    String sourcePath, {
    int maxBytes = maxPhotoBytes,
    PhotoCompressDelegate? compressor,
    Directory? tempDirectory,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) return null;

    final originalLength = await sourceFile.length();
    if (originalLength <= 0) return null;
    if (originalLength <= maxBytes) return sourcePath;

    final compressFn = compressor ?? _defaultCompress;
    final workDir = tempDirectory ?? Directory.systemTemp;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    int attempt = 0;

    for (final stage in _stages) {
      for (final quality in stage.qualities) {
        attempt++;
        final targetPath =
            '${workDir.path}${Platform.pathSeparator}'
            'moneta_bukti_${stamp}_$attempt.jpg';

        File? candidate;
        try {
          candidate = await compressFn(
            sourcePath: sourcePath,
            targetPath: targetPath,
            minWidth: stage.minWidth,
            minHeight: stage.minHeight,
            quality: quality,
          );
        } catch (_) {
          await _safeDelete(File(targetPath), sourcePath: sourcePath);
          continue;
        }

        if (candidate == null || !await candidate.exists()) {
          await _safeDelete(File(targetPath), sourcePath: sourcePath);
          continue;
        }

        final candidateLength = await candidate.length();
        if (candidateLength > 0 && candidateLength <= maxBytes) {
          return candidate.path;
        }

        await _safeDelete(candidate, sourcePath: sourcePath);
      }
    }

    return null;
  }

  static Future<File?> _defaultCompress({
    required String sourcePath,
    required String targetPath,
    required int minWidth,
    required int minHeight,
    required int quality,
  }) async {
    final result = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      targetPath,
      minWidth: minWidth,
      minHeight: minHeight,
      quality: quality,
      format: CompressFormat.jpeg,
      autoCorrectionAngle: true,
      keepExif: false,
    );
    if (result == null) return null;
    return File(result.path);
  }

  static Future<void> _safeDelete(
    File file, {
    required String sourcePath,
  }) async {
    if (file.path == sourcePath) return;
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup of discarded temporary candidates.
    }
  }
}
