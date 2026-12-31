import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moneta/utils/photo_compressor.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moneta_photo_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<File> writeDummyFile(String name, int sizeBytes) async {
    final file = File('${tempDir.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(List<int>.filled(sizeBytes, 0xFF));
    return file;
  }

  test('returns sourcePath immediately when photo is already <= 500 KB', () async {
    final file = await writeDummyFile('small.jpg', PhotoCompressor.maxPhotoBytes);
    int compressCalls = 0;

    final result = await PhotoCompressor.compressToMaxSize(
      file.path,
      tempDirectory: tempDir,
      compressor: ({
        required sourcePath,
        required targetPath,
        required minWidth,
        required minHeight,
        required quality,
      }) async {
        compressCalls++;
        return null;
      },
    );

    expect(result, file.path);
    expect(compressCalls, 0);
  });

  test('steps down quality and cleans up discarded candidates until <= 500 KB', () async {
    final source = await writeDummyFile('large.jpg', 900 * 1024);
    final seenParams = <(int, int, int)>[];
    final createdPaths = <String>[];

    final result = await PhotoCompressor.compressToMaxSize(
      source.path,
      tempDirectory: tempDir,
      compressor: ({
        required sourcePath,
        required targetPath,
        required minWidth,
        required minHeight,
        required quality,
      }) async {
        expect(sourcePath, source.path);
        seenParams.add((minWidth, minHeight, quality));
        createdPaths.add(targetPath);

        // First two attempts still exceed 500 KB; third fits at 420 KB.
        final outSize = seenParams.length < 3 ? 600 * 1024 : 420 * 1024;
        final outFile = File(targetPath);
        await outFile.writeAsBytes(List<int>.filled(outSize, 0xAA));
        return outFile;
      },
    );

    expect(result, isNotNull);
    expect(result, createdPaths.last);
    expect(await File(result!).length(), lessThanOrEqualTo(PhotoCompressor.maxPhotoBytes));
    expect(seenParams, [
      (1080, 1440, 65),
      (1080, 1440, 55),
      (1080, 1440, 45),
    ]);

    // Earlier oversized temp files must be cleaned up.
    expect(await File(createdPaths[0]).exists(), isFalse);
    expect(await File(createdPaths[1]).exists(), isFalse);
    expect(await File(createdPaths[2]).exists(), isTrue);
  });

  test('falls back to dimension downscaling when quality reduction alone is not enough', () async {
    final source = await writeDummyFile('huge.png', 2 * 1024 * 1024);
    int? winningWidth;
    int? winningQuality;

    final result = await PhotoCompressor.compressToMaxSize(
      source.path,
      tempDirectory: tempDir,
      compressor: ({
        required sourcePath,
        required targetPath,
        required minWidth,
        required minHeight,
        required quality,
      }) async {
        final outFile = File(targetPath);
        // Only pass once width drops to <= 800 and quality <= 40.
        final fits = minWidth <= 800 && quality <= 40;
        if (fits) {
          winningWidth = minWidth;
          winningQuality = quality;
        }
        await outFile.writeAsBytes(
          List<int>.filled(fits ? 480 * 1024 : 700 * 1024, 0xBB),
        );
        return outFile;
      },
    );

    expect(result, isNotNull);
    expect(winningWidth, 800);
    expect(winningQuality, 40);
    expect(await File(result!).length(), lessThanOrEqualTo(PhotoCompressor.maxPhotoBytes));
  });

  test('returns null and leaves no temp files when image cannot be compressed <= 500 KB', () async {
    final source = await writeDummyFile('uncompressible.jpg', 1024 * 1024);
    final createdPaths = <String>[];

    final result = await PhotoCompressor.compressToMaxSize(
      source.path,
      tempDirectory: tempDir,
      compressor: ({
        required sourcePath,
        required targetPath,
        required minWidth,
        required minHeight,
        required quality,
      }) async {
        createdPaths.add(targetPath);
        final outFile = File(targetPath);
        await outFile.writeAsBytes(List<int>.filled(600 * 1024, 0xCC));
        return outFile;
      },
    );

    expect(result, isNull);
    expect(createdPaths, isNotEmpty);
    for (final path in createdPaths) {
      expect(await File(path).exists(), isFalse);
    }
  });

  test('returns null when source file does not exist', () async {
    final result = await PhotoCompressor.compressToMaxSize(
      '${tempDir.path}${Platform.pathSeparator}missing.jpg',
      tempDirectory: tempDir,
    );
    expect(result, isNull);
  });
}
