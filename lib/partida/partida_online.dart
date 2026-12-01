import 'dart:async';

import '../jogo/coordenada.dart';
import '../jogo/frota.dart';
import '../jogo/serializacao.dart';
import '../jogo/tabuleiro.dart';
import '../servicos/servico_salas.dart';
import 'partida.dart';
import 'regras_sala.dart';

class PartidaOnline extends Partida {
  PartidaOnline({required this.codigo, required this._servico}) {
    _observarSala();
  }

  final String codigo;
  final ServicoSalas _servico;
  StreamSubscription<Sala>? _observacao;
  bool _encerrada = false;
  bool _observacaoFalhou = false;
  bool _carregandoFrota = false;
  bool _desistindo = false;
  Frota? _frota;
  Tabuleiro? _tabuleiro;
  Sala? _sala;
  String? _erro;
  Coordenada? _tiroEnviado;
  TiroPendente? _tiroEmResolucao;
  Map<Coordenada, EstadoCasa> _gradeAdversaria = const {};

  StatusSala? get status => _sala?.status;
  bool get rapida => _sala?.rapida ?? false;
  bool get pronto => _sala?.pronto(meuUid) ?? false;
  String? get erro => _erro;

  @override
  String get meuUid => _servico.uid;

  @override
  Tabuleiro? get meuTabuleiro => _tabuleiro;

  @override
  EstadoCasa estadoAdversarioDe(Coordenada casa) =>
      _gradeAdversaria[casa] ?? EstadoCasa.vazia;

  @override
  String? get vez => _sala?.vez;

  @override
  bool get aguardandoResultado =>
      _tiroEnviado != null || _sala?.pendente?.de == meuUid;

  @override
  ResultadoTiro? get ultimoResultado {
    // A vez passa para quem recebeu o último tiro resolvido.
    final sala = _sala;
    if (sala == null) return null;
    final tiros = sala.tirosRecebidos(sala.vez);
    return tiros.isEmpty ? null : Sala.lerResultado(tiros.last);
  }

  @override
  bool get terminou => status == StatusSala.encerrada;

  @override
  String? get vencedor => _sala?.vencedor;

  @override
  String? get desistiu => _sala?.desistiu;

  @override
  EstatisticasTiros get meusTiros => _estatisticas(_sala?.adversario(meuUid));

  @override
  EstatisticasTiros get tirosAdversario => _estatisticas(meuUid);

  EstatisticasTiros _estatisticas(String? alvo) {
    final tiros = alvo == null ? null : _sala?.tirosRecebidos(alvo);
    return (
      tiros: tiros?.length ?? 0,
      acertos:
          tiros
              ?.where((tiro) => tiro['resultado'] != EstadoTiro.agua.name)
              .length ??
          0,
    );
  }

  @override
  Future<void> atirar(Coordenada casa) async {
    if (_encerrada ||
        status != StatusSala.jogando ||
        !minhaVez ||
        aguardandoResultado ||
        estadoAdversarioDe(casa) != EstadoCasa.vazia) {
      return;
    }
    _tiroEnviado = casa;
    notifyListeners();
    var aceito = false;
    try {
      aceito = await _servico.atirar(codigo, casa);
    } finally {
      if (!aceito && !_encerrada && _tiroEnviado == casa) {
        _tiroEnviado = null;
        notifyListeners();
      }
    }
  }

  @override
  Future<void> desistir() async {
    if (_encerrada || _desistindo || terminou) return;
    _desistindo = true;
    try {
      await _servico.desistir(codigo);
    } finally {
      _desistindo = false;
    }
  }

  Future<void> tentarDeNovo() async {
    _erro = null;
    if (_observacaoFalhou) {
      _observacaoFalhou = false;
      await _observacao?.cancel();
      if (_encerrada) return;
      _observarSala();
    } else {
      _tiroEmResolucao = null;
      _processarSala();
    }
    notifyListeners();
  }

  void _observarSala() {
    _observacao = _servico
        .observarSala(codigo)
        .listen(
          _atualizarSala,
          onError: (Object erro, StackTrace stack) {
            if (_encerrada) return;
            if (erro is! FalhaPartida) Error.throwWithStackTrace(erro, stack);
            _observacaoFalhou = true;
            _mostrarErro(erro);
          },
        );
  }

  void _atualizarSala(Sala sala) {
    if (_encerrada) return;
    if (sala.status != _sala?.status) {
      _servico.registrarFase(codigo, sala.status);
    }
    _sala = sala;
    final adversario = sala.adversario(meuUid);
    if (adversario != null) {
      final tiros = sala.tirosRecebidos(adversario);
      final casas = tirosFromMap(tiros);
      _gradeAdversaria = {
        for (var i = 0; i < tiros.length; i++)
          casas[i]: switch (Sala.lerResultado(tiros[i]).estado) {
            EstadoTiro.agua => EstadoCasa.agua,
            EstadoTiro.acerto => EstadoCasa.acerto,
            EstadoTiro.afundou => EstadoCasa.afundado,
          },
      };
    }
    if (_tiroEnviado case final casa?) {
      if (!minhaVez ||
          terminou ||
          sala.pendente?.coordenada == casa ||
          estadoAdversarioDe(casa) != EstadoCasa.vazia) {
        _tiroEnviado = null;
      }
    }
    if (_tiroEmResolucao != sala.pendente &&
        !_observacaoFalhou &&
        !_carregandoFrota &&
        _frota != null) {
      _erro = null;
    }
    _processarSala();
    notifyListeners();
  }

  void _processarSala() {
    final sala = _sala;
    if (sala == null || sala.status != StatusSala.jogando || _erro != null) {
      return;
    }
    final frota = _frota;
    if (frota == null) {
      if (!_carregandoFrota) unawaited(_carregarFrota());
      return;
    }

    final anteriores = tirosFromMap(sala.tirosRecebidos(meuUid));
    _tabuleiro = Tabuleiro(
      frota,
      composicao: sala.composicao,
      tirosRecebidos: anteriores,
    );
    final pendente = sala.pendente;
    if (pendente != null &&
        pendente.de != meuUid &&
        pendente != _tiroEmResolucao) {
      _tiroEmResolucao = pendente;
      unawaited(_resolverTiro(sala, frota, anteriores, pendente));
    }
  }

  Future<void> _carregarFrota() async {
    _carregandoFrota = true;
    try {
      final frota = await _servico.carregarMinhaFrota(codigo);
      if (_encerrada) return;
      _frota = frota;
      _processarSala();
      notifyListeners();
    } on FalhaPartida catch (falha) {
      _mostrarErro(falha);
    } finally {
      _carregandoFrota = false;
    }
  }

  Future<void> _resolverTiro(
    Sala sala,
    Frota frota,
    List<Coordenada> anteriores,
    TiroPendente pendente,
  ) async {
    // A grade visível só muda quando o resultado confirmado chega da sala.
    final tabuleiro = Tabuleiro(
      frota,
      composicao: sala.composicao,
      tirosRecebidos: anteriores,
    );
    final resultado = tabuleiro.receberTiro(pendente.coordenada);
    try {
      await _servico.resolverTiroPendente(
        codigo,
        pendente,
        resultado,
        fim: tabuleiro.todosAfundados,
      );
    } on FalhaPartida catch (falha) {
      if (_sala?.pendente == pendente) _mostrarErro(falha);
    }
  }

  void _mostrarErro(FalhaPartida falha) {
    if (_encerrada) return;
    _erro = falha.mensagem;
    notifyListeners();
  }

  @override
  void dispose() {
    _encerrada = true;
    unawaited(_observacao?.cancel());
    super.dispose();
  }
}
