import 'dart:math';

import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/navio.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Navio cabe na frota parcial se estiver dentro e sem sobreposição', () {
    final frota = Frota([
      const Navio(TipoNavio.destroier, Coordenada(1, 1), true),
    ], tamanho: 4);
    expect(
      frota.cabeNavio(const Navio(TipoNavio.cruzador, Coordenada(0, 0), true)),
      isTrue,
    );
    expect(
      frota.cabeNavio(const Navio(TipoNavio.cruzador, Coordenada(0, 1), false)),
      isFalse,
    );
    expect(
      frota.cabeNavio(const Navio(TipoNavio.cruzador, Coordenada(3, 2), true)),
      isFalse,
    );
  });

  test('Coordenadas usam a linha como letra e comparam por valor', () {
    final coordenada = Coordenada(1, 1);
    expect(coordenada.rotulo, 'B2');
    expect({coordenada, const Coordenada(1, 1)}, hasLength(1));
    expect(coordenada, isNot(const Coordenada(0, 1)));
  });

  for (final (modo, composicao, casas) in [
    ('completa', Frota.completa, 12),
    ('rápida', Frota.rapida, 5),
  ]) {
    test('O sorteio da frota $modo é válido em 1.000 sementes', () {
      for (var semente = 0; semente < 1000; semente++) {
        final frota = Frota.sortear(Random(semente), composicao: composicao);
        final tabuleiro = Tabuleiro(frota, composicao: composicao);
        expect(
          tabuleiro.frota.navios.map((navio) => navio.tipo),
          unorderedEquals(composicao),
          reason: 'Semente $semente',
        );
        expect(
          frota.navios.expand((navio) => navio.casas).toSet(),
          hasLength(casas),
          reason: 'Semente $semente',
        );
      }
    });
  }

  test('A mesma semente produz as mesmas posições e orientações', () {
    final primeira = Frota.sortear(Random(42));
    final segunda = Frota.sortear(Random(42));
    expect(
      segunda.navios.map(
        (navio) => (navio.tipo, navio.origem, navio.horizontal),
      ),
      primeira.navios.map(
        (navio) => (navio.tipo, navio.origem, navio.horizontal),
      ),
    );
  });

  test('Um novo sorteio pode excluir a posição já exibida', () {
    final anterior = Frota.sortear(Random(42), composicao: Frota.rapida);
    final nova = Frota.sortear(
      Random(42),
      composicao: Frota.rapida,
      diferenteDe: anterior,
    );
    expect(
      nova.navios.map((navio) => (navio.origem, navio.horizontal)).toList(),
      isNot(
        anterior.navios
            .map((navio) => (navio.origem, navio.horizontal))
            .toList(),
      ),
    );
  });

  test('O sorteio impossível esgota as tentativas', () {
    expect(
      () => Frota.sortear(
        Random(42),
        tamanho: 2,
        composicao: List.filled(3, TipoNavio.destroier),
      ),
      throwsStateError,
    );
  });

  test('As frotas de demonstração ocupam as casas previstas', () {
    List<List<String>> rotulos(Frota frota) => [
      for (final navio in frota.navios)
        [for (final casa in navio.casas) casa.rotulo],
    ];

    expect(rotulos(Tabuleiro(Frota.frotaDemonstracao(false)).frota), [
      ['A1', 'A2', 'A3', 'A4'],
      ['C1', 'C2', 'C3'],
      ['E1', 'E2', 'E3'],
      ['G1', 'G2'],
    ]);
    expect(
      rotulos(
        Tabuleiro(
          Frota.frotaDemonstracao(true),
          composicao: Frota.rapida,
        ).frota,
      ),
      [
        ['C1', 'C2', 'C3'],
        ['G1', 'G2'],
      ],
    );
  });

  test('A validação considera tamanho, sobreposição e composição', () {
    const cruzador = Navio(TipoNavio.cruzador, Coordenada(4, 0), false);
    const destroier = Navio(TipoNavio.destroier, Coordenada(0, 0), true);
    expect(
      Tabuleiro(
        Frota([cruzador, destroier]),
        composicao: Frota.rapida,
      ).frota.tamanho,
      8,
    );
    expect(
      () => Tabuleiro(
        Frota([cruzador, destroier], tamanho: 6),
        composicao: Frota.rapida,
      ),
      throwsArgumentError,
    );
    expect(
      () => Tabuleiro(
        Frota([
          destroier,
          const Navio(TipoNavio.cruzador, Coordenada(0, 1), false),
        ]),
        composicao: Frota.rapida,
      ),
      throwsArgumentError,
    );
    expect(() => Tabuleiro(Frota.frotaDemonstracao(true)), throwsArgumentError);
  });

  test('Os tiros dão água, acerto e afundamento até a frota acabar', () {
    final tabuleiro = Tabuleiro(
      Frota.frotaDemonstracao(true),
      composicao: Frota.rapida,
    );
    expect(
      tabuleiro.receberTiro(const Coordenada(0, 0)).estado,
      EstadoTiro.agua,
    );
    expect(
      tabuleiro.receberTiro(const Coordenada(2, 0)).estado,
      EstadoTiro.acerto,
    );
    expect(
      tabuleiro.receberTiro(const Coordenada(2, 1)).estado,
      EstadoTiro.acerto,
    );
    final resultado = tabuleiro.receberTiro(const Coordenada(2, 2));
    expect(resultado.estado, EstadoTiro.afundou);
    expect(resultado.tipoNavio, TipoNavio.cruzador);
    expect(tabuleiro.todosAfundados, isFalse);

    tabuleiro.receberTiro(const Coordenada(6, 0));
    tabuleiro.receberTiro(const Coordenada(6, 1));
    expect(tabuleiro.todosAfundados, isTrue);
  });

  test(
    'estadoDe distingue os cinco estados e atualiza todo navio afundado',
    () {
      final tabuleiro = Tabuleiro(
        Frota.frotaDemonstracao(true),
        composicao: Frota.rapida,
      );
      const mar = Coordenada(0, 0);
      const cruzador = [Coordenada(2, 0), Coordenada(2, 1), Coordenada(2, 2)];

      expect(tabuleiro.estadoDe(mar), EstadoCasa.vazia);
      expect(tabuleiro.estadoDe(cruzador.first), EstadoCasa.navio);
      tabuleiro.receberTiro(mar);
      tabuleiro.receberTiro(cruzador.first);
      expect(tabuleiro.estadoDe(mar), EstadoCasa.agua);
      expect(tabuleiro.estadoDe(cruzador.first), EstadoCasa.acerto);
      expect(tabuleiro.estadoDe(cruzador.last), EstadoCasa.navio);

      for (final casa in cruzador.skip(1)) {
        tabuleiro.receberTiro(casa);
      }
      expect(
        cruzador.map(tabuleiro.estadoDe),
        everyElement(EstadoCasa.afundado),
      );
      expect(tabuleiro.estadoDe(const Coordenada(6, 0)), EstadoCasa.navio);
    },
  );

  test('Tiros repetidos e fora do tabuleiro dão erros distintos', () {
    final tabuleiro = Tabuleiro(Frota.frotaDemonstracao(false));
    const casa = Coordenada(0, 0);
    tabuleiro.receberTiro(casa);
    expect(() => tabuleiro.receberTiro(casa), throwsA(isA<TiroRepetido>()));
    for (final fora in [const Coordenada(-1, 0), const Coordenada(0, 8)]) {
      expect(() => tabuleiro.receberTiro(fora), throwsArgumentError);
    }
    expect(tabuleiro.tirosRecebidos, {casa});
  });
}
