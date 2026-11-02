import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:foto_exacta/core/compressor.dart';

Uint8List buildPhoto({int width = 760, int height = 550}) {
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      image.setPixelRgb(x, y, (x * 13 + y * 3) % 256,
          (x * 7 + y * 11) % 256, (x * 5 + y * 9) % 256);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  test('100 KB: produces JPEG under the requested ceiling', () {
    final source = buildPhoto();
    final result = compressPhoto(CompressionRequest(
      sourceBytes: source, maxKb: 100,
    ));
    expect(result, isNotNull);
    expect(result!.bytes.length, lessThanOrEqualTo(100 * 1024));
    expect(img.decodeJpg(result.bytes), isNotNull);
  });

  test('contain: keeps exact dimensions and fits under ceiling', () {
    final result = compressPhoto(CompressionRequest(
      sourceBytes: buildPhoto(), maxKb: 100,
      mode: ResizeMode.contain, width: 300, height: 400,
    ));
    expect(result, isNotNull);
    expect(result!.width, 300);
    expect(result.height, 400);
    expect(result.bytes.length, lessThanOrEqualTo(100 * 1024));
    final decoded = img.decodeJpg(result.bytes)!;
    expect(decoded.width, 300);
    expect(decoded.height, 400);
  });

  test('crop: keeps exact dimensions and fits under ceiling', () {
    final result = compressPhoto(CompressionRequest(
      sourceBytes: buildPhoto(), maxKb: 100,
      mode: ResizeMode.crop, width: 300, height: 400,
    ));
    expect(result, isNotNull);
    expect(result!.width, 300);
    expect(result.height, 400);
    expect(result.bytes.length, lessThanOrEqualTo(100 * 1024));
  });

  test('rejects invalid limits rather than exporting incorrect files', () {
    expect(() => compressPhoto(CompressionRequest(
      sourceBytes: buildPhoto(width: 80, height: 80), maxKb: 0,
    )), throwsFormatException);
    expect(() => compressPhoto(CompressionRequest(
      sourceBytes: buildPhoto(width: 80, height: 80),
      maxKb: 100, mode: ResizeMode.contain, width: 0, height: 50,
    )), throwsFormatException);
  });

  test('rejects invalid images', () {
    expect(() => inspectPhoto(Uint8List.fromList([1, 2, 3, 4])), throwsFormatException);
  });
}
