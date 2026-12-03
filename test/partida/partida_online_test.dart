import 'dart:async';

import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/partida/partida_online.dart';
import 'package:batalha_naval/partida/regras_sala.dart';
import 'package:batalha_naval/servicos/servico_crashlytics.dart';
import 'package:batalha_naval/servicos/servico_salas.dart';
import 'package:flutter_test/flutter_test.dart';

class _CrashlyticsFalso extends ServicoCrashlytics {
  final motivos = <String>[];

  @override
  Future<void> registrarNaoFatal(
    Object erro,
    StackTrace stack,
    String motivo,
  ) async {
    motivos.add(motivo);
  }
}

class _SalasFalso implements ServicoSalas {
  final escutas = <StreamController<Sala>>[];
  final frota = Frota.frotaDemonstracao(true);
  int resolucoes = 0;

  @override
  String get uid => 'defensor';

  @override
  Stream<Sala> observarSala(String codigo) {
    final escuta = StreamController<Sala>();
    escutas.add(escuta);
    return escuta.stream;
  }

  @override
  void registrarFase(String codigo, StatusSala fase) {}

  @override
  Future<Frota> carregarMinhaFrota(String codigo) async => frota;

  @override
  Future<void> resolverTiroPendente(
    String codigo,
    TiroPendente tiro,
    ResultadoTiro resultado, {
    required bool fim,
  }) async {
    resolucoes++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  Future<void> fechar() async {
    for (final escuta in escutas) {
      await escuta.close();
    }
  }
}

Sala _salaJogando({
  Coordenada? pendente,
  Map<String, dynamic> historico = const {},
}) => Sala({
  ...RegrasSala.criar('atacante', rapida: true),
  'status': 'jogando',
  'jogadores': ['atacante', 'defensor'],
  'tirosRecebidos': historico,
  if (pendente != null)
    'tiroPendente': {
      'de': 'atacante',
      'linha': pendente.linha,
      'coluna': pendente.coluna,
    },
});

Future<void> _entregarEventos() => Future<void>.delayed(Duration.zero);

void main() {
  late _SalasFalso salas;
  late _CrashlyticsFalso crashlytics;
  late PartidaOnline partida;

  setUp(() {
    salas = _SalasFalso();
    crashlytics = _CrashlyticsFalso();
    partida = PartidaOnline(
      codigo: 'ABC234',
      servico: salas,
      crashlytics: crashlytics,
    );
  });

  tearDown(() async {
    partida.dispose();
    await salas.fechar();
  });

  test('tiro inválido do motor mostra erro e encerra a espera', () async {
    final sala = _salaJogando(pendente: const Coordenada(8, 0));
    salas.escutas.single.add(sala);
    await _entregarEventos();

    expect(partida.erro, 'Não foi possível resolver o tiro.');
    expect(partida.aguardandoResultado, isFalse);
    expect(salas.resolucoes, 0);

    salas.escutas.single.add(sala);
    await _entregarEventos();
    expect(partida.erro, 'Não foi possível resolver o tiro.');
    expect(salas.resolucoes, 0);
    expect(crashlytics.motivos, ['resolver_tiro']);

    // Só o botão tenta novamente, mesmo com um snapshot atualizado.
    salas.escutas.single.add(_salaJogando(pendente: const Coordenada(0, 0)));
    await _entregarEventos();
    expect(salas.resolucoes, 0);
    await partida.tentarDeNovo();
    expect(salas.resolucoes, 1);
    expect(crashlytics.motivos, ['resolver_tiro']);
  });

  test(
    'erro inesperado no stream vira erro e o botão reabre a escuta',
    () async {
      salas.escutas.single.addError(StateError('Falha de escuta'));
      await _entregarEventos();

      expect(partida.erro, 'Não foi possível acompanhar a sala.');
      expect(salas.escutas, hasLength(1));
      salas.escutas.single.addError(StateError('Mesma falha de escuta'));
      await _entregarEventos();
      expect(crashlytics.motivos, ['observar_sala']);

      await partida.tentarDeNovo();
      expect(salas.escutas, hasLength(2));
      expect(salas.escutas.first.hasListener, isFalse);

      salas.escutas.last.add(_salaJogando());
      await _entregarEventos();
      expect(partida.erro, isNull);
      expect(partida.meuTabuleiro, isNotNull);
      expect(crashlytics.motivos, ['observar_sala']);
    },
  );

  test('coordenada malformada no histórico usa o erro de escuta', () async {
    salas.escutas.single.add(
      _salaJogando(
        historico: {
          'defensor': [
            {'linha': 'inválida', 'coluna': 0, 'resultado': 'agua'},
          ],
        },
      ),
    );
    await _entregarEventos();

    expect(partida.erro, 'Não foi possível acompanhar a sala.');
    expect(crashlytics.motivos, ['observar_sala']);
    await partida.tentarDeNovo();
    expect(salas.escutas, hasLength(2));
  });

  test(
    'resultado inválido na grade do defensor aparece como erro de escuta',
    () async {
      salas.escutas.single.add(
        _salaJogando(
          historico: {
            'defensor': [
              {'linha': 0, 'coluna': 0, 'resultado': 'inválido'},
            ],
          },
        ),
      );
      await _entregarEventos();

      expect(partida.erro, 'Não foi possível acompanhar a sala.');
      expect(crashlytics.motivos, ['observar_sala']);
    },
  );
}
