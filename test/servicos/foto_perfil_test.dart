import 'dart:convert';
import 'dart:typed_data';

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

  test('Foto publicada em PNG é recusada mesmo com 1×1', () {
    final png = img.encodePng(img.Image(width: 1, height: 1));
    expect(decodificarFotoPerfil(base64Encode(png)), isNull);
  });

  test('Foto publicada em JPEG com mais de 256 pixels de lado é recusada', () {
    final jpeg = img.encodeJpg(img.Image(width: 300, height: 300));
    expect(decodificarFotoPerfil(base64Encode(jpeg)), isNull);
  });

  test('Foto publicada com base64 inválido ou JPEG truncado é recusada', () {
    expect(decodificarFotoPerfil('não é base64!'), isNull);
    expect(decodificarFotoPerfil('/9j/'), isNull);
  });

  test('Foto preparada pelo app volta como bytes JPEG', () {
    final png = img.encodePng(img.Image(width: 8, height: 4));
    final fotoB64 = prepararFotoPerfil(png);
    expect(decodificarFotoPerfil(fotoB64), base64Decode(fotoB64));
  });

  test('Arquivo acima de 15 MB é recusado antes de abrir a imagem', () {
    final bytes = Uint8List(15 * 1024 * 1024 + 1)
      ..setAll(0, [0xff, 0xd8, 0xff]);
    expect(
      () => prepararFotoPerfil(bytes),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'mensagem',
          'Foto grande demais.',
        ),
      ),
    );
  });

  test('GIF da galeria é recusado com orientação sobre os formatos', () {
    final gif = img.encodeGif(img.Image(width: 1, height: 1));
    expect(
      () => prepararFotoPerfil(gif),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'mensagem',
          'Formato não suportado. Use JPEG, PNG ou WebP.',
        ),
      ),
    );
  });

  test('PNG com lado de 4097 pixels é recusado', () {
    final png = img.encodePng(img.Image(width: 4097, height: 1));
    expect(
      () => prepararFotoPerfil(png),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'mensagem',
          'Foto grande demais.',
        ),
      ),
    );
  });
}
