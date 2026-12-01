import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../jogo/coordenada.dart';
import '../jogo/frota.dart';
import '../jogo/serializacao.dart';
import '../jogo/tabuleiro.dart';
import '../partida/partida.dart';
import '../partida/regras_sala.dart';
import 'servico_crashlytics.dart';

class ServicoSalas {
  ServicoSalas({
    required this.uid,
    FirebaseFirestore? firestore,
    this._crashlytics = const ServicoCrashlytics(),
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  static const _alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const tamanhoCodigo = 6;
  static final _formatoCodigo = RegExp(
    '^[$_alfabeto]{$tamanhoCodigo}'
    r'$',
  );

  static bool codigoValido(String codigo) => _formatoCodigo.hasMatch(codigo);

  final String uid;
  final FirebaseFirestore _firestore;
  final ServicoCrashlytics _crashlytics;
  final _random = Random.secure();

  DocumentReference<DadosSala> _sala(String codigo) =>
      _firestore.collection('salas').doc(codigo);

  DocumentReference<DadosSala> _minhaFrota(String codigo) =>
      _sala(codigo).collection('frotas').doc(uid);

  Future<String> criarSala({required bool rapida}) =>
      _executar('criar_sala', () async {
        FirebaseException? leituraNegada;
        for (var tentativa = 0; tentativa < 8; tentativa++) {
          final codigo = List.generate(
            tamanhoCodigo,
            (_) => _alfabeto[_random.nextInt(_alfabeto.length)],
          ).join();
          final sala = _sala(codigo);
          final criada = await _firestore.runTransaction((transacao) async {
            try {
              if ((await transacao.get(sala)).exists) return false;
            } on FirebaseException catch (erro) {
              // Um código em uso por sala fechada também é uma colisão.
              if (erro.code != 'permission-denied') rethrow;
              leituraNegada = erro;
              return false;
            }
            transacao.set(sala, {
              ...RegrasSala.criar(uid, rapida: rapida),
              'criadaEm': FieldValue.serverTimestamp(),
              'atualizadaEm': FieldValue.serverTimestamp(),
            });
            return true;
          });
          if (criada) {
            _evento(codigo, StatusSala.aguardando, 'sala criada');
            return codigo;
          }
        }
        if (leituraNegada != null) throw leituraNegada!;
        throw const FalhaPartida(
          'Não foi possível gerar um código. Tente de novo.',
        );
      });

  Future<void> entrarSala(String codigo) => _executar('entrar_sala', () async {
    final fase = await _alterarSala(
      codigo,
      (dados) => RegrasSala.entrar(dados, uid),
      aoEntrar: true,
    );
    if (fase != null) _evento(codigo, fase, 'entrou');
  });

  Future<void> enviarFrota(String codigo, Frota frota) =>
      _executar('enviar_frota', () async {
        final fase = await _alterarSala(
          codigo,
          (dados) => RegrasSala.marcarPronto(dados, uid),
          antesDeGravar: (transacao, sala) {
            Tabuleiro(frota, composicao: sala.composicao);
            transacao.set(_minhaFrota(codigo), frotaToMap(frota));
          },
        );
        if (fase != null) _evento(codigo, fase, 'pronto');
      });

  Future<Frota> carregarMinhaFrota(String codigo) =>
      _executar('carregar_frota', () async {
        final dados = (await _minhaFrota(codigo).get()).data();
        if (dados == null) {
          throw const FalhaPartida(
            'Sua frota não foi encontrada. Tente carregar de novo.',
          );
        }
        return frotaFromMap(dados);
      });

  Future<bool> atirar(String codigo, Coordenada casa) =>
      _executar('atirar', () async {
        final StatusSala? fase;
        try {
          fase = await _alterarSala(
            codigo,
            (dados) => RegrasSala.registrarTiro(dados, uid, casa),
          );
        } on RecusaSala catch (recusa) {
          switch (recusa) {
            case RecusaSala.foraDaVez:
            case RecusaSala.tiroPendente:
            case RecusaSala.tiroRepetido:
            case RecusaSala.faseInvalida:
            case RecusaSala.tiroInvalido:
              return false;
            default:
              throw FalhaPartida(recusa.mensagem);
          }
        }
        if (fase == null) return false;
        _evento(codigo, fase, 'tiro enviado');
        return true;
      });

  Future<void> resolverTiroPendente(
    String codigo,
    TiroPendente tiro,
    ResultadoTiro resultado, {
    required bool fim,
  }) => _executar('resolver_tiro', () async {
    final fase = await _alterarSala(
      codigo,
      (dados) =>
          RegrasSala.aplicarResultado(dados, uid, tiro, resultado, fim: fim),
    );
    if (fase != null) _evento(codigo, fase, 'tiro resolvido');
  });

  Future<void> desistir(String codigo) => _executar('desistir', () async {
    try {
      await _alterarSala(codigo, (dados) => RegrasSala.desistir(dados, uid));
    } on RecusaSala catch (recusa) {
      throw FalhaPartida(recusa.mensagem);
    }
  });

  Stream<Sala> observarSala(String codigo) async* {
    try {
      await for (final snapshot in _sala(
        codigo,
      ).snapshots(includeMetadataChanges: true)) {
        if (snapshot.metadata.hasPendingWrites) continue;
        final dados = snapshot.data();
        if (dados == null) {
          throw FalhaPartida(RecusaSala.inexistente.mensagem);
        }
        yield Sala(dados);
      }
    } on FirebaseException catch (erro, stack) {
      throw _falhaFirebase(erro, stack, 'observar_sala');
    }
  }

  void registrarFase(String codigo, StatusSala fase) =>
      _evento(codigo, fase, fase == StatusSala.encerrada ? 'fim' : null);

  Future<StatusSala?> _alterarSala(
    String codigo,
    DadosSala Function(DadosSala) transicao, {
    bool aoEntrar = false,
    void Function(Transaction, Sala)? antesDeGravar,
  }) async {
    final resultado = await _firestore.runTransaction<Object?>((
      transacao,
    ) async {
      final sala = _sala(codigo);
      final DadosSala? dados;
      try {
        dados = (await transacao.get(sala)).data();
      } on FirebaseException catch (erro) {
        if (aoEntrar && erro.code == 'permission-denied') {
          return RecusaSala.indisponivel;
        }
        rethrow;
      }
      if (dados == null) return RecusaSala.inexistente;
      final DadosSala proximos;
      try {
        proximos = transicao(dados);
      } on RecusaSala catch (recusa) {
        return recusa;
      }
      if (identical(proximos, dados)) return null;
      antesDeGravar?.call(transacao, Sala(dados));
      transacao.set(sala, {
        ...proximos,
        'atualizadaEm': FieldValue.serverTimestamp(),
      });
      return Sala(proximos).status;
    });
    if (resultado is RecusaSala) throw resultado;
    return resultado as StatusSala?;
  }

  Future<T> _executar<T>(String operacao, Future<T> Function() executar) async {
    try {
      return await executar();
    } on FirebaseException catch (erro, stack) {
      throw _falhaFirebase(erro, stack, operacao);
    }
  }

  FalhaPartida _falhaFirebase(
    FirebaseException erro,
    StackTrace stack,
    String operacao,
  ) {
    unawaited(
      _telemetria(() => _crashlytics.registrarNaoFatal(erro, stack, operacao)),
    );
    return FalhaPartida(
      erro.code == 'permission-denied'
          ? 'O acesso à sala foi negado. Confira o código e tente de novo.'
          : 'Não foi possível conectar à sala. Confira sua internet e tente de novo.',
    );
  }

  void _evento(String codigo, StatusSala fase, String? mensagem) {
    unawaited(
      _telemetria(() async {
        await _crashlytics.definirChave('modo', 'online');
        await _crashlytics.definirChave('sala', codigo);
        await _crashlytics.definirChave('fase', fase.name);
        if (mensagem != null) await _crashlytics.log(mensagem);
      }),
    );
  }

  Future<void> _telemetria(Future<void> Function() registrar) async {
    try {
      await registrar();
    } catch (_) {
      // A partida continua mesmo se o Crashlytics falhar.
    }
  }
}
