import 'package:cloud_firestore/cloud_firestore.dart';

import '../jogo/pontuacao.dart';

class PerfilJogador {
  const PerfilJogador({
    required this.apelido,
    String? uf,
    String? cidade,
    String? fotoB64,
    this.consentiuFoto = false,
    this.consentiuLocal = false,
  }) : uf = consentiuLocal ? uf : null,
       cidade = consentiuLocal ? cidade : null,
       fotoB64 = consentiuFoto ? fotoB64 : null;

  factory PerfilJogador._dosDados(Map<String, dynamic> dados) => PerfilJogador(
    apelido: dados['apelido'] as String? ?? '',
    uf: dados['uf'] as String?,
    cidade: dados['cidade'] as String?,
    fotoB64: dados['fotoB64'] as String?,
    consentiuFoto: dados['consentiuFoto'] == true,
    consentiuLocal: dados['consentiuLocal'] == true,
  );

  static const ufs = [
    'AC',
    'AL',
    'AP',
    'AM',
    'BA',
    'CE',
    'DF',
    'ES',
    'GO',
    'MA',
    'MT',
    'MS',
    'MG',
    'PA',
    'PB',
    'PR',
    'PE',
    'PI',
    'RJ',
    'RN',
    'RS',
    'RO',
    'RR',
    'SC',
    'SP',
    'SE',
    'TO',
  ];

  final String apelido;
  final String? uf;
  final String? cidade;
  final String? fotoB64;
  final bool consentiuFoto;
  final bool consentiuLocal;

  Map<String, Object?> _paraDados() => {
    'apelido': apelido,
    'uf': uf,
    'cidade': cidade,
    'fotoB64': fotoB64,
    'consentiuFoto': consentiuFoto,
    'consentiuLocal': consentiuLocal,
    'atualizadoEm': FieldValue.serverTimestamp(),
  };
}

class JogadorRanking {
  JogadorRanking._dosDados(Map<String, dynamic> dados)
    : perfil = PerfilJogador._dosDados(dados),
      vitorias = _inteiro(dados, 'vitorias'),
      derrotas = _inteiro(dados, 'derrotas'),
      vitoriasCpu = _inteiro(dados, 'vitoriasCpu'),
      derrotasCpu = _inteiro(dados, 'derrotasCpu'),
      pontos = _inteiro(dados, 'pontos'),
      precisao = (dados['precisao'] as num?)?.toDouble() ?? 0;

  final PerfilJogador perfil;
  final int vitorias;
  final int derrotas;
  final int vitoriasCpu;
  final int derrotasCpu;
  final int pontos;
  final double precisao;

  PosicaoRanking get _posicao =>
      (pontos: pontos, precisao: precisao, apelido: perfil.apelido);
}

int _inteiro(Map<String, dynamic> dados, String campo) =>
    (dados[campo] as num?)?.toInt() ?? 0;

class ServicoJogadores {
  const ServicoJogadores({required this.uid, FirebaseFirestore? firestore})
    : _firestoreInjetado = firestore;

  final String uid;
  final FirebaseFirestore? _firestoreInjetado;

  FirebaseFirestore get _firestore =>
      _firestoreInjetado ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _jogadores =>
      _firestore.collection('jogadores');

  Future<PerfilJogador?> carregarPerfil() async {
    final dados = (await _jogadores.doc(uid).get()).data();
    return dados == null ? null : PerfilJogador._dosDados(dados);
  }

  Future<void> salvarPerfil(PerfilJogador perfil) {
    final jogador = _jogadores.doc(uid);
    return _firestore.runTransaction((transacao) async {
      final existente = await transacao.get(jogador);
      transacao.set(jogador, {
        ...perfil._paraDados(),
        if (!existente.exists) ...{
          'vitorias': 0,
          'derrotas': 0,
          'tiros': 0,
          'acertos': 0,
          'vitoriasCpu': 0,
          'derrotasCpu': 0,
          'pontos': 0,
          'precisao': 0,
        },
      }, SetOptions(merge: true));
    });
  }

  Future<void> registrarResultadoOnline(
    String codigoSala,
    bool venceu,
    int tiros,
    int acertos,
  ) {
    final sala = _firestore.collection('salas').doc(codigoSala);
    final jogador = _jogadores.doc(uid);
    return _firestore.runTransaction((transacao) async {
      final dadosSala = (await transacao.get(sala)).data();
      final dadosJogador = (await transacao.get(jogador)).data();
      final marcas = dadosSala?['resultadoGravado'] as Map?;
      final membros = dadosSala?['jogadores'] as List?;
      if (dadosSala?['status'] != 'encerrada' ||
          membros?.contains(uid) != true ||
          !deveGravarResultadoOnline(marcas?[uid] as bool?)) {
        return;
      }
      if (dadosJogador == null) throw StateError('Perfil obrigatório.');

      final vitorias = _inteiro(dadosJogador, 'vitorias') + (venceu ? 1 : 0);
      final derrotas = _inteiro(dadosJogador, 'derrotas') + (venceu ? 0 : 1);
      final totalTiros = _inteiro(dadosJogador, 'tiros') + tiros;
      final totalAcertos = _inteiro(dadosJogador, 'acertos') + acertos;
      transacao.update(jogador, {
        'vitorias': vitorias,
        'derrotas': derrotas,
        'tiros': totalTiros,
        'acertos': totalAcertos,
        'pontos': calcularPontos(
          vitorias: vitorias,
          vitoriasCpu: _inteiro(dadosJogador, 'vitoriasCpu'),
        ),
        'precisao': calcularPrecisao(tiros: totalTiros, acertos: totalAcertos),
        'atualizadoEm': FieldValue.serverTimestamp(),
      });
      transacao.update(sala, {
        'resultadoGravado.$uid': true,
        'atualizadaEm': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> registrarResultadoCpu(bool venceu) {
    final jogador = _jogadores.doc(uid);
    return _firestore.runTransaction((transacao) async {
      final dados = (await transacao.get(jogador)).data();
      if (dados == null) throw StateError('Perfil obrigatório.');

      final vitoriasCpu = _inteiro(dados, 'vitoriasCpu') + (venceu ? 1 : 0);
      final derrotasCpu = _inteiro(dados, 'derrotasCpu') + (venceu ? 0 : 1);
      transacao.update(jogador, {
        'vitoriasCpu': vitoriasCpu,
        'derrotasCpu': derrotasCpu,
        'pontos': calcularPontos(
          vitorias: _inteiro(dados, 'vitorias'),
          vitoriasCpu: vitoriasCpu,
        ),
        'atualizadoEm': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<List<JogadorRanking>> consultarRanking({
    String? uf,
    String? cidade,
  }) async {
    final base = uf == null
        ? _jogadores
        : _jogadores.where('uf', isEqualTo: uf);
    final consulta = await base
        .orderBy('pontos', descending: true)
        .orderBy('precisao', descending: true)
        .limit(50)
        .get();
    final cidadeFiltro = cidade?.trim().toLowerCase();
    return consulta.docs
        .map((doc) => JogadorRanking._dosDados(doc.data()))
        .where((jogador) {
          if (cidadeFiltro == null || cidadeFiltro.isEmpty) return true;
          return jogador.perfil.cidade?.trim().toLowerCase() == cidadeFiltro;
        })
        .toList()
      ..sort((a, b) => compararRanking(a._posicao, b._posicao));
  }
}
