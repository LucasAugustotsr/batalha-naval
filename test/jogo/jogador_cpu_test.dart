import 'dart:math';

import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/jogador_cpu.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Caça e alvo afunda 200 frotas sem repetir e supera o acaso', () {
    const partidas = 200;
    var tirosCpu = 0;
    var tirosAleatorios = 0;

    for (var semente = 0; semente < partidas; semente++) {
      final frota = Frota.sortear(Random(semente));
      final alvoCpu = Tabuleiro(frota);
      final cpu = JogadorCpu(alvoCpu, random: Random(semente + partidas));
      final disparos = <Coordenada>{};

      for (var tiro = 0; tiro < 64 && !alvoCpu.todosAfundados; tiro++) {
        final (casa, _) = cpu.atirar();
        expect(casa.dentroDe(8), isTrue);
        expect(disparos.add(casa), isTrue, reason: 'Semente $semente');
      }
      expect(alvoCpu.todosAfundados, isTrue, reason: 'Semente $semente');
      expect(disparos.length, lessThanOrEqualTo(64));
      tirosCpu += disparos.length;

      final alvoAleatorio = Tabuleiro(frota);
      final casas = [
        for (var linha = 0; linha < 8; linha++)
          for (var coluna = 0; coluna < 8; coluna++) Coordenada(linha, coluna),
      ]..shuffle(Random(semente + partidas));
      for (final casa in casas) {
        alvoAleatorio.receberTiro(casa);
        tirosAleatorios++;
        if (alvoAleatorio.todosAfundados) break;
      }
    }

    final mediaCpu = tirosCpu / partidas;
    final mediaAleatoria = tirosAleatorios / partidas;
    // ignore: avoid_print
    print(
      'Média de tiros em $partidas frotas: caça e alvo = '
      '${mediaCpu.toStringAsFixed(2)}, aleatório = '
      '${mediaAleatoria.toStringAsFixed(2)}',
    );
    expect(mediaCpu, lessThan(mediaAleatoria));
  });

  test('Caça em xadrez e tenta um vizinho após o primeiro acerto', () {
    final alvo = Tabuleiro(Frota.frotaDemonstracao(false));
    final cpu = JogadorCpu(alvo, random: Random(7));
    late Coordenada acerto;
    do {
      (acerto, _) = cpu.atirar();
      expect((acerto.linha + acerto.coluna).isEven, isTrue);
    } while (alvo.estadoDe(acerto) != EstadoCasa.acerto);

    final (vizinho, _) = cpu.atirar();
    expect(
      (vizinho.linha - acerto.linha).abs() +
          (vizinho.coluna - acerto.coluna).abs(),
      1,
    );
  });
}
