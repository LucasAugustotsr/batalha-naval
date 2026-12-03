import 'dart:async';

import '../jogo/coordenada.dart';
import '../jogo/frota.dart';
import '../jogo/serializacao.dart';
import '../jogo/tabuleiro.dart';
import '../servicos/servico_crashlytics.dart';
import '../servicos/servico_salas.dart';
import 'partida.dart';
import 'regras_sala.dart';

class PartidaOnline extends Partida {
  PartidaOnline({
    required this.codigo,
    required this._servico,
    this._crashlytics = const ServicoCrashlytics(),
  }) {
    _observarSala();
  }

  final String codigo;
  final ServicoSalas _servico;
  final ServicoCrashlytics _crashlytics;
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
  List<Coordenada> _tirosRecebidos = const [];
  ResultadoTiro? _ultimoResultado;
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
      _erro == null && (_tiroEnviado != null || _sala?.pendente?.de == meuUid);

  @override
  ResultadoTiro? get ultimoResultado => _ultimoResultado;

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
        _erro != null ||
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
    if (_encerrada || _erro == null) return;
    _erro = null;
    if (_observacaoFalhou) {
      await _observacao?.cancel();
      if (_encerrada) return;
      _observacaoFalhou = false;
      _tiroEmResolucao = null;
      _observarSala();
    } else {
      _tiroEmResolucao = null;
      _processarSala();
    }
    notifyListeners();
  }

  void _observarSala() {
    try {
      _observacao = _servico
          .observarSala(codigo)
          .listen(_atualizarSala, onError: _falharObservacao);
    } catch (erro, stack) {
      _falharObservacao(erro, stack);
    }
  }

  void _atualizarSala(Sala sala) {
    if (_encerrada || _observacaoFalhou) return;
    try {
      final status = sala.status;
      final pendente = sala.pendente;
      final adversario = sala.adversario(meuUid);
      final recebidos = sala.tirosRecebidos(meuUid);
      final enviados = adversario == null
          ? const <DadosSala>[]
          : sala.tirosRecebidos(adversario);
      final tirosRecebidos = tirosFromMap(recebidos);
      final casasAdversarias = tirosFromMap(enviados);
      final resultadosRecebidos = recebidos.map(Sala.lerResultado).toList();
      final resultadosEnviados = enviados.map(Sala.lerResultado).toList();
      final gradeAdversaria = {
        for (var i = 0; i < enviados.length; i++)
          casasAdversarias[i]: switch (resultadosEnviados[i].estado) {
            EstadoTiro.agua => EstadoCasa.agua,
            EstadoTiro.acerto => EstadoCasa.acerto,
            EstadoTiro.afundou => EstadoCasa.afundado,
          },
      };
      // A vez passa para quem recebeu o último tiro resolvido.
      final resultadosDaVez = sala.vez == meuUid
          ? resultadosRecebidos
          : resultadosEnviados;

      if (status != _sala?.status) _servico.registrarFase(codigo, status);
      _sala = sala;
      _tirosRecebidos = tirosRecebidos;
      _gradeAdversaria = gradeAdversaria;
      _ultimoResultado = resultadosDaVez.lastOrNull;
      if (_tiroEnviado case final casa?) {
        if (!minhaVez ||
            terminou ||
            pendente?.coordenada == casa ||
            estadoAdversarioDe(casa) != EstadoCasa.vazia) {
          _tiroEnviado = null;
        }
      }
    } catch (erro, stack) {
      _falharObservacao(erro, stack);
      return;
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

    try {
      _tabuleiro = Tabuleiro(
        frota,
        composicao: sala.composicao,
        tirosRecebidos: _tirosRecebidos,
      );
    } catch (erro, stack) {
      _falharObservacao(erro, stack);
      return;
    }
    final pendente = sala.pendente;
    if (pendente != null &&
        pendente.de != meuUid &&
        pendente != _tiroEmResolucao) {
      _tiroEmResolucao = pendente;
      unawaited(_resolverTiro(sala, frota, _tirosRecebidos, pendente));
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
      _mostrarErro(falha.mensagem);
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
    try {
      // A grade visível só muda quando o resultado confirmado chega da sala.
      final tabuleiro = Tabuleiro(
        frota,
        composicao: sala.composicao,
        tirosRecebidos: anteriores,
      );
      final resultado = tabuleiro.receberTiro(pendente.coordenada);
      await _servico.resolverTiroPendente(
        codigo,
        pendente,
        resultado,
        fim: tabuleiro.todosAfundados,
      );
    } on FalhaPartida catch (falha) {
      // O serviço já registra as falhas do Firebase.
      if (!_observacaoFalhou && _sala?.pendente == pendente) {
        _mostrarErro(falha.mensagem);
      }
    } catch (erro, stack) {
      if (erro == RecusaSala.foraDaVez ||
          erro == RecusaSala.tiroPendente ||
          erro == RecusaSala.tiroRepetido ||
          erro == RecusaSala.faseInvalida) {
        return;
      }
      if (_encerrada) return;
      _registrarFalha(erro, stack, 'resolver_tiro');
      if (!_observacaoFalhou && _sala?.pendente == pendente) {
        _mostrarErro('Não foi possível resolver o tiro.');
      }
    }
  }

  void _falharObservacao(Object erro, StackTrace stack) {
    if (_encerrada || _observacaoFalhou) return;
    _observacaoFalhou = true;
    // O serviço já registra as falhas do Firebase. Sala inexistente é local.
    if (erro is! FalhaPartida ||
        erro.mensagem == RecusaSala.inexistente.mensagem) {
      _registrarFalha(erro, stack, 'observar_sala');
    }
    _mostrarErro(
      erro is FalhaPartida
          ? erro.mensagem
          : 'Não foi possível acompanhar a sala.',
    );
  }

  void _registrarFalha(Object erro, StackTrace stack, String motivo) {
    // A mensagem original pode conter dados lidos da sala.
    unawaited(
      _crashlytics
          .registrarNaoFatal(erro.runtimeType.toString(), stack, motivo)
          .catchError((Object _) {}),
    );
  }

  void _mostrarErro(String mensagem) {
    if (_encerrada) return;
    _erro = mensagem;
    notifyListeners();
  }

  @override
  void dispose() {
    _encerrada = true;
    unawaited(_observacao?.cancel());
    super.dispose();
  }
}
