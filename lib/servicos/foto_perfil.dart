import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

String prepararFotoPerfil(Uint8List bytes) {
  final imagem = img.decodeImage(bytes);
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
    return base64Decode(fotoB64);
  } on FormatException {
    return null;
  }
}
