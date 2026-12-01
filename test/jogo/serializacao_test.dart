import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/serializacao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('As duas frotas fazem ida e volta em mapas com nomes de enum', () {
    for (final rapida in [false, true]) {
      final mapa = frotaToMap(Frota.frotaDemonstracao(rapida));
      expect(frotaToMap(frotaFromMap(mapa)), mapa);
      expect(mapa['tamanho'], 8);
      expect(mapa['navios'], hasLength(rapida ? 2 : 4));
      expect(
        mapa['navios'],
        anyElement(
          equals({
            'tipo': 'cruzador',
            'linha': 2,
            'coluna': 0,
            'horizontal': true,
          }),
        ),
      );
    }
  });

  test('Os tiros fazem ida e volta como lista de mapas', () {
    const tiros = [Coordenada(0, 3), Coordenada(6, 0)];
    final mapa = tirosToMap(tiros);
    expect(mapa, [
      {'linha': 0, 'coluna': 3},
      {'linha': 6, 'coluna': 0},
    ]);
    expect(tirosFromMap(mapa), tiros);
  });

  test('Mapas inválidos de frota e de tiros lançam FormatException', () {
    final navios =
        frotaToMap(Frota.frotaDemonstracao(true))['navios']
            as List<Map<String, Object>>;
    final navio = navios.first;
    for (final mapa in <Map<String, Object?>>[
      {'navios': navios},
      {'tamanho': '8', 'navios': navios},
      {'tamanho': 8, 'navios': {}},
      {
        'tamanho': 8,
        'navios': [0],
      },
      {
        'tamanho': 8,
        'navios': [
          {...navio, 'tipo': 'fragata'},
        ],
      },
      {
        'tamanho': 8,
        'navios': [
          {...navio, 'tipo': 1},
        ],
      },
      {
        'tamanho': 8,
        'navios': [
          {...navio}..remove('horizontal'),
        ],
      },
    ]) {
      expect(() => frotaFromMap(mapa), throwsFormatException);
    }
    expect(
      () => tirosFromMap([
        {'linha': 0},
      ]),
      throwsFormatException,
    );
    expect(
      () => tirosFromMap([
        {'linha': 0, 'coluna': 3.0},
      ]),
      throwsFormatException,
    );
  });
}
