import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Formato final de la versión 0.2: JPEG. Una foto PNG con transparencia
/// queda sobre fondo blanco (no es una operación de eliminación de fondo).
enum ResizeMode { natural, contain, crop }

class CompressionRequest {
  const CompressionRequest({
    required this.sourceBytes,
    required this.maxKb,
    this.mode = ResizeMode.natural,
    this.width = 300,
    this.height = 400,
  });

  final Uint8List sourceBytes;
  final int maxKb;
  final ResizeMode mode;
  final int width;
  final int height;
}

class CompressionResult {
  const CompressionResult({
    required this.bytes,
    required this.width,
    required this.height,
    required this.quality,
    required this.originalWidth,
    required this.originalHeight,
    required this.originalBytes,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final int quality;
  final int originalWidth;
  final int originalHeight;
  final int originalBytes;

  double get savedPercent =>
      originalBytes <= 0 ? 0 : 100 * (1 - bytes.length / originalBytes);
}

class PhotoDetails {
  const PhotoDetails(this.width, this.height);
  final int width;
  final int height;
}

PhotoDetails inspectPhoto(Uint8List sourceBytes) {
  final decoded = img.decodeImage(sourceBytes);
  if (decoded == null) {
    throw const FormatException(
      'No se pudo leer esta imagen. Prueba con JPG, PNG o WebP.',
    );
  }
  final oriented = img.bakeOrientation(decoded);
  if (oriented.width * oriented.height > 45000000) {
    throw const FormatException(
      'Imagen demasiado grande (máximo 45 megapíxeles).',
    );
  }
  return PhotoDetails(oriented.width, oriented.height);
}

img.Image _whiteCanvas(int width, int height) {
  final output = img.Image(width: width, height: height);
  img.fill(output, color: img.ColorRgb8(255, 255, 255));
  return output;
}

img.Image _renderToWhite(
  img.Image source,
  int width,
  int height,
  ResizeMode mode,
) {
  final output = _whiteCanvas(width, height);

  if (mode == ResizeMode.crop) {
    final desiredAspect = width / height;
    final sourceAspect = source.width / source.height;
    var cropWidth = source.width;
    var cropHeight = source.height;
    if (sourceAspect > desiredAspect) {
      cropWidth = math.max(1, (source.height * desiredAspect).round());
    } else {
      cropHeight = math.max(1, (source.width / desiredAspect).round());
    }
    final crop = img.copyCrop(
      source,
      x: (source.width - cropWidth) ~/ 2,
      y: (source.height - cropHeight) ~/ 2,
      width: cropWidth,
      height: cropHeight,
    );
    final fitted = img.copyResize(
      crop,
      width: width,
      height: height,
      interpolation: img.Interpolation.average,
    );
    img.compositeImage(output, fitted, dstX: 0, dstY: 0);
    return output;
  }

  if (mode == ResizeMode.contain) {
    final ratio = math.min(width / source.width, height / source.height);
    final fittedW = math.max(1, (source.width * ratio).round());
    final fittedH = math.max(1, (source.height * ratio).round());
    final fitted = img.copyResize(
      source,
      width: fittedW,
      height: fittedH,
      interpolation: img.Interpolation.average,
    );
    img.compositeImage(
      output,
      fitted,
      dstX: (width - fittedW) ~/ 2,
      dstY: (height - fittedH) ~/ 2,
    );
    return output;
  }

  final fitted = img.copyResize(
    source,
    width: width,
    height: height,
    interpolation: img.Interpolation.average,
  );
  img.compositeImage(output, fitted, dstX: 0, dstY: 0);
  return output;
}

/// Función pura para usar desde compute(): no requiere Flutter ni red.
/// Busca la mayor calidad JPEG <= maxKb. En modo natural reduce también
/// dimensiones cuando la calidad JPEG por sí sola no basta.
/// En modos contain/crop NO cambia dimensiones solicitadas: si es imposible,
/// retorna null en vez de generar un archivo incorrecto.
CompressionResult? compressPhoto(CompressionRequest request) {
  if (request.maxKb < 5 || request.maxKb > 5000) {
    throw const FormatException('El límite debe estar entre 5 y 5000 KB.');
  }
  if (request.sourceBytes.length > 24 * 1024 * 1024) {
    throw const FormatException('Archivo demasiado grande (máximo 24 MB).');
  }
  final decoded = img.decodeImage(request.sourceBytes);
  if (decoded == null) {
    throw const FormatException('Este formato de imagen no es compatible.');
  }
  final source = img.bakeOrientation(decoded);
  if (source.width * source.height > 45000000) {
    throw const FormatException(
      'La fotografía supera 45 megapíxeles. Selecciona una más pequeña.',
    );
  }

  final exact = request.mode != ResizeMode.natural;
  if (exact &&
      (request.width < 20 || request.height < 20 ||
       request.width > 5000 || request.height > 5000 ||
       request.width * request.height > 12000000)) {
    throw const FormatException(
      'Dimensiones inválidas: usa 20–5000 px, máximo 12 MP.',
    );
  }

  var width = exact ? request.width : source.width;
  var height = exact ? request.height : source.height;
  if (!exact) {
    final scale = math.min(1.0, 2600 / math.max(width, height));
    width = math.max(1, (width * scale).round());
    height = math.max(1, (height * scale).round());
  }

  final byteCeiling = request.maxKb * 1024;
  for (var step = 0; step < (exact ? 1 : 13); step++) {
    final canvas = _renderToWhite(source, width, height, request.mode);
    var low = 8;
    var high = 95;
    Uint8List? best;
    var bestQuality = 0;
    while (low <= high) {
      final q = (low + high) ~/ 2;
      final data = img.encodeJpg(canvas, quality: q);
      if (data.length <= byteCeiling) {
        best = data;
        bestQuality = q;
        low = q + 1;
      } else {
        high = q - 1;
      }
    }
    if (best != null) {
      return CompressionResult(
        bytes: best,
        width: width,
        height: height,
        quality: bestQuality,
        originalWidth: source.width,
        originalHeight: source.height,
        originalBytes: request.sourceBytes.length,
      );
    }
    if (exact) return null;
    width = math.max(1, (width * .8).round());
    height = math.max(1, (height * .8).round());
    if (width < 28 || height < 28) break;
  }
  return null;
}
