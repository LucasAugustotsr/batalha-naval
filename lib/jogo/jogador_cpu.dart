import 'dart:math';

import 'coordenada.dart';
import 'tabuleiro.dart';

class JogadorCpu {
  JogadorCpu(this._alvo, {Random? random})
    : _random = random ?? Random(),
      _restantes = {
        for (var linha = 0; linha < _alvo.frota.tamanho; linha++)
          for (var coluna = 0; coluna < _alvo.frota.tamanho; coluna++)
            Coordenada(linha, coluna),
      };

  static const _direcoes = [(1, 0), (-1, 0), (0, 1), (0, -1)];

  final Tabuleiro _alvo;
  final Random _random;
  final Set<Coordenada> _restantes;
  final _acertosEmAberto = <Coordenada>{};

  (Coordenada, ResultadoTiro) atirar() {
    final casa = _escolherCasa();
    final resultado = _alvo.receberTiro(casa);
    _restantes.remove(casa);
    switch (resultado.estado) {
      case EstadoTiro.agua:
        break;
      case EstadoTiro.acerto:
        _acertosEmAberto.add(casa);
      case EstadoTiro.afundou:
        _acertosEmAberto.removeWhere(
          (acerto) => _alvo.estadoDe(acerto) == EstadoCasa.afundado,
        );
    }
    return (casa, resultado);
  }

  Coordenada _escolherCasa() {
    final vizinhos = <Coordenada>{};
    final pontas = <Coordenada>{};
    for (final acerto in _acertosEmAberto) {
      for (final (linha, coluna) in _direcoes) {
        final vizinho = Coordenada(
          acerto.linha + linha,
          acerto.coluna + coluna,
        );
        if (!_restantes.contains(vizinho)) continue;
        vizinhos.add(vizinho);
        final oposto = Coordenada(acerto.linha - linha, acerto.coluna - coluna);
        if (_acertosEmAberto.contains(oposto)) pontas.add(vizinho);
      }
    }
    if (pontas.isNotEmpty) return _sortear(pontas);
    if (vizinhos.isNotEmpty) return _sortear(vizinhos);

    final xadrez = _restantes.where(
      (casa) => (casa.linha + casa.coluna).isEven,
    );
    return _sortear(xadrez.isNotEmpty ? xadrez : _restantes);
  }

  Coordenada _sortear(Iterable<Coordenada> casas) {
    final opcoes = casas.toList();
    return opcoes[_random.nextInt(opcoes.length)];
  }
}
