import 'dart:math';

import 'coordenada.dart';
import 'navio.dart';

class Frota {
  Frota(Iterable<Navio> navios, {this.tamanho = tamanhoPadrao})
    : navios = List.unmodifiable(navios);

  static const tamanhoPadrao = 8;
  static const completa = [
    TipoNavio.encouracado,
    TipoNavio.cruzador,
    TipoNavio.submarino,
    TipoNavio.destroier,
  ];
  static const rapida = [TipoNavio.cruzador, TipoNavio.destroier];

  final int tamanho;
  final List<Navio> navios;

  bool cabeNavio(Navio navio) {
    final ocupadas = navios.expand((colocado) => colocado.casas).toSet();
    return navio.casas.every(
      (casa) => casa.dentroDe(tamanho) && !ocupadas.contains(casa),
    );
  }

  static Frota sortear(
    Random random, {
    int tamanho = tamanhoPadrao,
    List<TipoNavio> composicao = completa,
    Frota? diferenteDe,
  }) {
    if (tamanho <= 0 || composicao.any((tipo) => tipo.tamanho > tamanho)) {
      throw StateError('A composição não cabe no tabuleiro.');
    }

    final posicoesAnteriores =
        diferenteDe != null && diferenteDe.tamanho == tamanho
        ? {
            for (final navio in diferenteDe.navios)
              (navio.tipo, navio.origem, navio.horizontal),
          }
        : null;
    const limiteTentativas = 1000;
    for (var tentativa = 0; tentativa < limiteTentativas; tentativa++) {
      final navios = <Navio>[];
      final ocupadas = <Coordenada>{};
      for (final tipo in composicao) {
        final horizontal = random.nextBool();
        final origens = tamanho - tipo.tamanho + 1;
        final origem = Coordenada(
          random.nextInt(horizontal ? tamanho : origens),
          random.nextInt(horizontal ? origens : tamanho),
        );
        final navio = Navio(tipo, origem, horizontal);
        final casas = navio.casas;
        if (casas.any(ocupadas.contains)) break;
        ocupadas.addAll(casas);
        navios.add(navio);
      }
      if (navios.length != composicao.length) continue;
      if (posicoesAnteriores == null ||
          navios.length != posicoesAnteriores.length ||
          navios.any(
            (navio) => !posicoesAnteriores.contains((
              navio.tipo,
              navio.origem,
              navio.horizontal,
            )),
          )) {
        return Frota(navios, tamanho: tamanho);
      }
    }
    throw StateError(
      'Não foi possível sortear uma frota válida em $limiteTentativas tentativas.',
    );
  }

  static Frota frotaDemonstracao(bool rapida) => Frota([
    if (!rapida) const Navio(TipoNavio.encouracado, Coordenada(0, 0), true),
    const Navio(TipoNavio.cruzador, Coordenada(2, 0), true),
    if (!rapida) const Navio(TipoNavio.submarino, Coordenada(4, 0), true),
    const Navio(TipoNavio.destroier, Coordenada(6, 0), true),
  ]);
}
