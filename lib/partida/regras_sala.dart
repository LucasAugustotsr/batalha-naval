import '../jogo/coordenada.dart';
import '../jogo/frota.dart';
import '../jogo/navio.dart';
import '../jogo/serializacao.dart';
import '../jogo/tabuleiro.dart';

typedef DadosSala = Map<String, dynamic>;
typedef TiroPendente = ({String de, Coordenada coordenada});

enum StatusSala { aguardando, posicionando, jogando, encerrada }

enum RecusaSala implements Exception {
  inexistente('Nenhuma sala encontrada com esse código.'),
  cheia('Esta sala está cheia.'),
  jaComecou('Esta partida já começou.'),
  indisponivel('Esta sala está cheia ou a partida já começou.'),
  foraDaSala('Você não faz parte desta sala.'),
  faseInvalida('A sala mudou de fase.'),
  foraDaVez('Ainda é a vez do adversário.'),
  tiroPendente('Aguarde o resultado do tiro.'),
  tiroRepetido('Já houve um tiro nessa casa.'),
  tiroInvalido('Escolha uma casa do tabuleiro.');

  const RecusaSala(this.mensagem);

  final String mensagem;
}

class Sala {
  const Sala(this._dados);

  final DadosSala _dados;

  List<String> get jogadores => List<String>.from(_dados['jogadores'] as List);
  StatusSala get status => StatusSala.values.byName(_dados['status'] as String);
  bool get rapida => _dados['rapida'] as bool;
  List<TipoNavio> get composicao => rapida ? Frota.rapida : Frota.completa;
  String get vez => _dados['vez'] as String;
  String? get vencedor => _dados['vencedor'] as String?;
  String? get desistiu => _dados['desistiu'] as String?;

  Map<String, dynamic> get _tiros =>
      _dados['tirosRecebidos'] as Map<String, dynamic>;

  bool pronto(String uid) => (_dados['prontos'] as Map)[uid] == true;

  String? adversario(String uid) {
    for (final jogador in jogadores) {
      if (jogador != uid) return jogador;
    }
    return null;
  }

  TiroPendente? get pendente {
    final dados = _dados['tiroPendente'] as Map?;
    if (dados == null) return null;
    return (
      de: dados['de'] as String,
      coordenada: tirosFromMap([dados]).single,
    );
  }

  List<Map<String, dynamic>> tirosRecebidos(String uid) =>
      List<Map<String, dynamic>>.from((_tiros[uid] as List?) ?? const []);

  static ResultadoTiro lerResultado(Map<String, dynamic> tiro) =>
      switch (EstadoTiro.values.byName(tiro['resultado'] as String)) {
        EstadoTiro.agua => const ResultadoTiro.agua(),
        EstadoTiro.acerto => const ResultadoTiro.acerto(),
        EstadoTiro.afundou => ResultadoTiro.afundou(
          TipoNavio.values.byName(tiro['navio'] as String),
        ),
      };
}

abstract final class RegrasSala {
  static DadosSala criar(String uid, {required bool rapida}) => {
    'status': StatusSala.aguardando.name,
    'jogadores': [uid],
    'apelidos': {uid: 'Jogador 1'},
    'rapida': rapida,
    'prontos': <String, bool>{},
    'vez': uid,
    'tiroPendente': null,
    'tirosRecebidos': <String, List<Object>>{},
    'vencedor': null,
    'desistiu': null,
    'resultadoGravado': <String, bool>{},
  };

  static DadosSala entrar(DadosSala dados, String uid) {
    final sala = Sala(dados);
    final jogadores = sala.jogadores;
    if (jogadores.contains(uid)) return dados;
    if (jogadores.length >= 2) throw RecusaSala.cheia;
    if (sala.status != StatusSala.aguardando) throw RecusaSala.jaComecou;
    return {
      ...dados,
      'jogadores': [...jogadores, uid],
      'apelidos': {...dados['apelidos'] as Map, uid: 'Jogador 2'},
      'status': StatusSala.posicionando.name,
    };
  }

  static DadosSala marcarPronto(DadosSala dados, String uid) {
    final sala = Sala(dados);
    _validarMembro(sala, uid);
    if (sala.pronto(uid)) return dados;
    if (sala.status != StatusSala.posicionando) throw RecusaSala.faseInvalida;
    return {
      ...dados,
      'prontos': {...dados['prontos'] as Map, uid: true},
      if (sala.jogadores.every(
        (jogador) => jogador == uid || sala.pronto(jogador),
      ))
        'status': StatusSala.jogando.name,
    };
  }

  static DadosSala registrarTiro(DadosSala dados, String uid, Coordenada casa) {
    final sala = Sala(dados);
    _validarMembro(sala, uid);
    if (sala.status != StatusSala.jogando) throw RecusaSala.faseInvalida;
    if (sala.vez != uid) throw RecusaSala.foraDaVez;
    if (sala.pendente != null) throw RecusaSala.tiroPendente;
    if (!casa.dentroDe(Frota.tamanhoPadrao)) throw RecusaSala.tiroInvalido;
    final anteriores = sala.tirosRecebidos(sala.adversario(uid)!);
    if (tirosFromMap(anteriores).contains(casa)) throw RecusaSala.tiroRepetido;
    return {
      ...dados,
      'tiroPendente': {
        'de': uid,
        ...tirosToMap([casa]).single,
      },
    };
  }

  static DadosSala aplicarResultado(
    DadosSala dados,
    String defensor,
    TiroPendente tiro,
    ResultadoTiro resultado, {
    required bool fim,
  }) {
    final sala = Sala(dados);
    _validarMembro(sala, defensor);
    if (sala.status != StatusSala.jogando ||
        sala.pendente != tiro ||
        sala.vez != tiro.de ||
        sala.adversario(defensor) != tiro.de) {
      return dados;
    }
    final novoTiro = {
      ...tirosToMap([tiro.coordenada]).single,
      'resultado': resultado.estado.name,
      if (resultado.tipoNavio case final tipo?) 'navio': tipo.name,
    };
    return {
      ...dados,
      'tirosRecebidos': {
        ...sala._tiros,
        defensor: [...sala.tirosRecebidos(defensor), novoTiro],
      },
      'tiroPendente': null,
      'vez': defensor,
      if (fim) ...{'status': StatusSala.encerrada.name, 'vencedor': tiro.de},
    };
  }

  static DadosSala desistir(DadosSala dados, String uid) {
    final sala = Sala(dados);
    _validarMembro(sala, uid);
    if (sala.status == StatusSala.encerrada) return dados;
    if (sala.status != StatusSala.jogando) throw RecusaSala.faseInvalida;
    return {
      ...dados,
      'status': StatusSala.encerrada.name,
      'vencedor': sala.adversario(uid),
      'desistiu': uid,
      'tiroPendente': null,
    };
  }

  static void _validarMembro(Sala sala, String uid) {
    if (!sala.jogadores.contains(uid)) throw RecusaSala.foraDaSala;
  }
}
