import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

String prepararFotoPerfil(Uint8List bytes) {
  if (bytes.length > 15 * 1024 * 1024) {
    throw const FormatException('Foto grande demais.');
  }

  final decoder = img.findDecoderForData(bytes);
  if (decoder == null ||
      (decoder is! img.JpegDecoder &&
          decoder is! img.PngDecoder &&
          decoder is! img.WebPDecoder)) {
    throw const FormatException(
      'Formato não suportado. Use JPEG, PNG ou WebP.',
    );
  }

  final info = decoder.startDecode(bytes);
  if (info == null || info.width < 1 || info.height < 1) {
    throw const FormatException('Imagem inválida.');
  }
  if (info.width > 4096 ||
      info.height > 4096 ||
      info.width * info.height > 16000000) {
    throw const FormatException('Foto grande demais.');
  }

  final imagem = decoder.decodeFrame(0);
  if (imagem == null) throw const FormatException('Imagem inválida.');

  final original = img.bakeOrientation(imagem);
  final lado = min(original.width, original.height);
  final quadrada = img.copyCrop(
    original,
    x: (original.width - lado) ~/ 2,
    y: (original.height - lado) ~/ 2,
    width: lado,
    height: lado,
  );
  final reduzida = img.copyResize(
    quadrada,
    width: 128,
    height: 128,
    interpolation: img.Interpolation.average,
  );
  reduzida.exif = img.ExifData();
  for (var qualidade = 70; qualidade > 0; qualidade -= 5) {
    final jpeg = img.encodeJpg(reduzida, quality: qualidade);
    if (jpeg.length < 40 * 1024) return base64Encode(jpeg);
  }
  throw const FormatException('A foto excede o limite de 40 KB.');
}

Uint8List? decodificarFotoPerfil(String? fotoB64) {
  if (fotoB64 == null || fotoB64.isEmpty) return null;
  try {
    final bytes = base64Decode(fotoB64);
    if (bytes.length < 3 ||
        bytes[0] != 0xff ||
        bytes[1] != 0xd8 ||
        bytes[2] != 0xff) {
      return null;
    }

    final info = img.JpegDecoder().startDecode(bytes);
    if (info == null ||
        info.width < 1 ||
        info.height < 1 ||
        info.width > 256 ||
        info.height > 256) {
      return null;
    }
    return bytes;
  } catch (_) {
    return null;
  }
}
