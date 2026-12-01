import 'coordenada.dart';
import 'frota.dart';
import 'navio.dart';

enum EstadoTiro { agua, acerto, afundou }

enum EstadoCasa { vazia, navio, agua, acerto, afundado }

class ResultadoTiro {
  const ResultadoTiro.agua() : this._(EstadoTiro.agua);
  const ResultadoTiro.acerto() : this._(EstadoTiro.acerto);
  const ResultadoTiro.afundou(TipoNavio tipo)
    : this._(EstadoTiro.afundou, tipo);

  const ResultadoTiro._(this.estado, [this.tipoNavio]);

  final EstadoTiro estado;
  final TipoNavio? tipoNavio;
}

class TiroRepetido implements Exception {
  const TiroRepetido(this.coordenada);

  final Coordenada coordenada;

  @override
  String toString() => 'Já houve um tiro em ${coordenada.rotulo}.';
}

class Tabuleiro {
  Tabuleiro(
    this.frota, {
    List<TipoNavio> composicao = Frota.completa,
    Iterable<Coordenada> tirosRecebidos = const [],
  }) {
    if (frota.tamanho <= 0) {
      throw ArgumentError.value(frota.tamanho, 'tamanho', 'Deve ser positivo.');
    }
    final tiposRestantes = [...composicao];
    for (final navio in frota.navios) {
      if (!tiposRestantes.remove(navio.tipo)) {
        throw ArgumentError('A frota não corresponde à composição da partida.');
      }
      for (final casa in navio.casas) {
        if (!casa.dentroDe(frota.tamanho)) {
          throw ArgumentError('Há um navio fora do tabuleiro.');
        }
        if (_naviosPorCasa.containsKey(casa)) {
          throw ArgumentError('Há navios sobrepostos em ${casa.rotulo}.');
        }
        _naviosPorCasa[casa] = navio;
      }
    }
    if (tiposRestantes.isNotEmpty) {
      throw ArgumentError('A frota não corresponde à composição da partida.');
    }
    for (final tiro in tirosRecebidos) {
      receberTiro(tiro);
    }
  }

  final Frota frota;
  final _naviosPorCasa = <Coordenada, Navio>{};
  final _tirosRecebidos = <Coordenada>{};

  Set<Coordenada> get tirosRecebidos => Set.unmodifiable(_tirosRecebidos);

  Navio? navioEm(Coordenada casa) => _naviosPorCasa[casa];

  EstadoCasa estadoDe(Coordenada casa) {
    final navio = navioEm(casa);
    final atingida = _tirosRecebidos.contains(casa);
    if (navio == null) return atingida ? EstadoCasa.agua : EstadoCasa.vazia;
    if (!atingida) return EstadoCasa.navio;
    return _estaAfundado(navio) ? EstadoCasa.afundado : EstadoCasa.acerto;
  }

  ResultadoTiro receberTiro(Coordenada coordenada) {
    if (!coordenada.dentroDe(frota.tamanho)) {
      throw ArgumentError.value(
        coordenada,
        'coordenada',
        'Tiro fora do tabuleiro.',
      );
    }
    if (!_tirosRecebidos.add(coordenada)) throw TiroRepetido(coordenada);

    final navio = navioEm(coordenada);
    if (navio == null) return const ResultadoTiro.agua();
    if (_estaAfundado(navio)) {
      return ResultadoTiro.afundou(navio.tipo);
    }
    return const ResultadoTiro.acerto();
  }

  bool _estaAfundado(Navio navio) =>
      navio.casas.every(_tirosRecebidos.contains);

  bool get todosAfundados =>
      _naviosPorCasa.keys.every(_tirosRecebidos.contains);
}
