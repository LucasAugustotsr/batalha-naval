import 'package:batalha_naval/jogo/pontuacao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Cada vitória online vale três pontos', () {
    expect(calcularPontos(vitorias: 2, vitoriasCpu: 0), 6);
  });

  test('Vitória contra a CPU soma um ponto com a mesma precisão online', () {
    expect(calcularPontos(vitorias: 2, vitoriasCpu: 1), 7);
    expect(calcularPrecisao(tiros: 8, acertos: 3), 0.375);
  });

  test('A precisão é zero sem tiros', () {
    expect(calcularPrecisao(tiros: 0, acertos: 0), 0);
  });

  test('Ranking ordena por pontos, precisão e apelido nessa ordem', () {
    final jogadores = [
      (pontos: 2, precisao: 1.0, apelido: 'Dora'),
      (pontos: 3, precisao: 0.6, apelido: 'Caio'),
      (pontos: 3, precisao: 0.4, apelido: 'Alice'),
      (pontos: 3, precisao: 0.6, apelido: 'bia'),
    ]..sort(compararRanking);

    expect(jogadores.map((jogador) => jogador.apelido), [
      'bia',
      'Caio',
      'Alice',
      'Dora',
    ]);
  });

  test('Resultado online com a marca já true não grava', () {
    expect(deveGravarResultadoOnline(true), isFalse);
    expect(deveGravarResultadoOnline(false), isTrue);
    expect(deveGravarResultadoOnline(null), isTrue);
  });
}
