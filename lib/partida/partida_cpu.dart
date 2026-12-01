import 'dart:async';
import 'dart:math';

import '../jogo/coordenada.dart';
import '../jogo/frota.dart';
import '../jogo/jogador_cpu.dart';
import '../jogo/tabuleiro.dart';
import 'partida.dart';

class PartidaCpu extends Partida {
  PartidaCpu({required Frota frota, bool rapida = false, Random? random}) {
    final sorteio = random ?? Random();
    final composicao = rapida ? Frota.rapida : Frota.completa;
    meuTabuleiro = Tabuleiro(frota, composicao: composicao);
    _tabuleiroCpu = Tabuleiro(
      Frota.sortear(sorteio, tamanho: frota.tamanho, composicao: composicao),
      composicao: composicao,
    );
    _cpu = JogadorCpu(meuTabuleiro, random: sorteio);
  }

  static const _uidJogador = 'jogador';
  static const _uidCpu = 'cpu';
  static const _atrasoCpu = Duration(milliseconds: 700);

  @override
  String get meuUid => _uidJogador;

  @override
  late final Tabuleiro meuTabuleiro;
  late final Tabuleiro _tabuleiroCpu;
  late final JogadorCpu _cpu;
  Timer? _timerCpu;

  String? _vez = _uidJogador;
  String? _vencedor;
  String? _desistiu;
  ResultadoTiro? _ultimoResultado;
  EstatisticasTiros _meusTiros = (tiros: 0, acertos: 0);
  EstatisticasTiros _tirosAdversario = (tiros: 0, acertos: 0);

  @override
  String? get vez => _vez;

  @override
  bool get aguardandoResultado => false;

  @override
  ResultadoTiro? get ultimoResultado => _ultimoResultado;

  @override
  bool get terminou => _vencedor != null;

  @override
  String? get vencedor => _vencedor;

  @override
  String? get desistiu => _desistiu;

  @override
  EstatisticasTiros get meusTiros => _meusTiros;

  @override
  EstatisticasTiros get tirosAdversario => _tirosAdversario;

  @override
  EstadoCasa estadoAdversarioDe(Coordenada casa) {
    final estado = _tabuleiroCpu.estadoDe(casa);
    return estado == EstadoCasa.navio ? EstadoCasa.vazia : estado;
  }

  @override
  Future<void> atirar(Coordenada casa) async {
    if (!minhaVez ||
        !casa.dentroDe(tamanho) ||
        estadoAdversarioDe(casa) != EstadoCasa.vazia) {
      return;
    }

    final resultado = _tabuleiroCpu.receberTiro(casa);
    _ultimoResultado = resultado;
    _meusTiros = _contar(_meusTiros, resultado);
    if (_tabuleiroCpu.todosAfundados) {
      _encerrar(meuUid);
      return;
    }

    _vez = _uidCpu;
    _timerCpu = Timer(_atrasoCpu, _atirarCpu);
    notifyListeners();
  }

  void _atirarCpu() {
    _timerCpu = null;
    final (_, resultado) = _cpu.atirar();
    _ultimoResultado = resultado;
    _tirosAdversario = _contar(_tirosAdversario, resultado);
    if (meuTabuleiro.todosAfundados) {
      _encerrar(_uidCpu);
      return;
    }

    _vez = meuUid;
    notifyListeners();
  }

  EstatisticasTiros _contar(
    EstatisticasTiros placar,
    ResultadoTiro resultado,
  ) => (
    tiros: placar.tiros + 1,
    acertos: placar.acertos + (resultado.estado == EstadoTiro.agua ? 0 : 1),
  );

  void _encerrar(String uid) {
    _timerCpu?.cancel();
    _timerCpu = null;
    _vez = null;
    _vencedor = uid;
    notifyListeners();
  }

  @override
  Future<void> desistir() async {
    if (terminou) return;
    _desistiu = meuUid;
    _encerrar(_uidCpu);
  }

  @override
  void dispose() {
    _timerCpu?.cancel();
    super.dispose();
  }
}
