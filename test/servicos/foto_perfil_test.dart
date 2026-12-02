import 'dart:convert';

import 'package:batalha_naval/servicos/foto_perfil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('Foto de 1000×700 é cortada no centro e vira JPEG de 128×128', () {
    final original = img.Image(width: 1000, height: 700);
    img.fill(original, color: img.ColorRgb8(255, 0, 0));
    img.fillRect(
      original,
      x1: 150,
      y1: 0,
      x2: 849,
      y2: 699,
      color: img.ColorRgb8(0, 0, 255),
    );

    final bytes = base64Decode(prepararFotoPerfil(img.encodePng(original)));
    final foto = img.decodeJpg(bytes)!;
    expect((foto.width, foto.height), (128, 128));
    expect(bytes.length, lessThan(40 * 1024));
    expect(foto.getPixel(0, 64).b, greaterThan(200));
    expect(foto.getPixel(127, 64).b, greaterThan(200));
  });

  test('A foto publicada não leva coordenadas do EXIF', () {
    final original = img.Image(width: 128, height: 128);
    original.exif.gpsIfd.setGpsLocation(latitude: -1.5, longitude: -48.5);
    final entrada = img.encodeJpg(original);
    expect(img.decodeJpg(entrada)!.exif.gpsIfd.gpsLatitudeRef, 'S');

    final saida = img.decodeJpg(base64Decode(prepararFotoPerfil(entrada)))!;
    expect(saida.exif.isEmpty, isTrue);
  });
}
