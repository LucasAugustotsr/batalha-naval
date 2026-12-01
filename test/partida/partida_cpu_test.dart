import 'dart:math';

import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/partida/partida_cpu.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

const _intervalo = Duration(milliseconds: 700);

Iterable<Coordenada> _casas() sync* {
  for (var linha = 0; linha < 8; linha++) {
    for (var coluna = 0; coluna < 8; coluna++) {
      yield Coordenada(linha, coluna);
    }
  }
}

void main() {
  for (final rapida in [false, true]) {
    test('Partida ${rapida ? 'rápida' : 'normal'} termina com vencedor', () {
      fakeAsync((tempo) {
        final partida = PartidaCpu(
          frota: Frota.frotaDemonstracao(rapida),
          rapida: rapida,
          random: Random(12),
        );
        final casas = _casas().toList();
        expect(
          casas.map(partida.estadoAdversarioDe),
          everyElement(EstadoCasa.vazia),
        );
        for (final casa in casas) {
          expect(partida.minhaVez, isTrue);
          partida.atirar(casa);
          tempo.elapse(_intervalo);
          expect(
            casas.map(partida.estadoAdversarioDe),
            isNot(contains(EstadoCasa.navio)),
          );
          if (partida.terminou) break;
        }
        expect(partida.terminou, isTrue);
        expect(partida.vencedor, isIn(['jogador', 'cpu']));
        expect(partida.vez, isNull);
        expect(partida.desistiu, isNull);
        partida.dispose();
      });
    });
  }

  test('Ignora toque fora da vez e tiro repetido na vez do jogador', () {
    fakeAsync((tempo) {
      final partida = PartidaCpu(
        frota: Frota.frotaDemonstracao(false),
        random: Random(12),
      );
      final [primeira, segunda, ...] = _casas().toList();
      partida.atirar(primeira);
      partida.atirar(segunda);
      expect(partida.vez, 'cpu');
      expect(partida.meusTiros.tiros, 1);
      expect(partida.estadoAdversarioDe(segunda), EstadoCasa.vazia);
      tempo.elapse(const Duration(milliseconds: 699));
      expect(partida.tirosAdversario.tiros, 0);
      tempo.elapse(const Duration(milliseconds: 1));
      expect(partida.tirosAdversario.tiros, 1);
      expect(partida.minhaVez, isTrue);
      partida.atirar(primeira);
      expect(partida.meusTiros.tiros, 1);
      expect(partida.minhaVez, isTrue);
      partida.dispose();
    });
  });

  test('Desistir durante o turno da CPU encerra e cancela o tiro', () {
    fakeAsync((tempo) {
      final partida = PartidaCpu(frota: Frota.frotaDemonstracao(false));
      partida.atirar(const Coordenada(0, 0));
      partida.desistir();
      tempo.elapse(_intervalo);
      expect(partida.terminou, isTrue);
      expect(partida.vencedor, 'cpu');
      expect(partida.desistiu, 'jogador');
      expect(partida.tirosAdversario.tiros, 0);
      partida.dispose();
    });
  });

  test('Dispose cancela o tiro pendente', () {
    fakeAsync((tempo) {
      final partida = PartidaCpu(frota: Frota.frotaDemonstracao(false));
      partida.atirar(const Coordenada(0, 0));
      expect(tempo.nonPeriodicTimerCount, 1);
      partida.dispose();
      expect(tempo.nonPeriodicTimerCount, 0);
      tempo.elapse(_intervalo);
    });
  });
}
