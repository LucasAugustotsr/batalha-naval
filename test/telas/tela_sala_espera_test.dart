import 'dart:async';

import 'package:batalha_naval/partida/regras_sala.dart';
import 'package:batalha_naval/servicos/servico_crashlytics.dart';
import 'package:batalha_naval/servicos/servico_jogadores.dart';
import 'package:batalha_naval/servicos/servico_salas.dart';
import 'package:batalha_naval/telas/tela_sala_espera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _SalasFalso implements ServicoSalas {
  final observacao = StreamController<Sala>();

  @override
  String get uid => 'jogador';

  @override
  Stream<Sala> observarSala(String codigo) => observacao.stream;

  @override
  void registrarFase(String codigo, StatusSala fase) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Copiar código grava o código da sala e confirma na tela', (
    tester,
  ) async {
    final servico = _SalasFalso();
    addTearDown(servico.observacao.close);
    final canal = tester.binding.defaultBinaryMessenger;
    String? copiado;
    canal.setMockMethodCallHandler(SystemChannels.platform, (chamada) async {
      if (chamada.method == 'Clipboard.setData') {
        copiado = (chamada.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => canal.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TelaSalaEspera(
          codigo: 'ABC234',
          servico: servico,
          jogadores: const ServicoJogadores(uid: 'jogador'),
          crashlytics: const ServicoCrashlytics(),
        ),
      ),
    );
    servico.observacao.add(Sala(RegrasSala.criar('jogador', rapida: true)));
    await tester.pumpAndSettle();

    final copiar = find.text('Copiar código');
    expect(
      tester.getTopLeft(copiar).dy,
      greaterThan(tester.getBottomLeft(find.byType(SelectableText)).dy),
    );
    await tester.tap(copiar);
    await tester.pumpAndSettle();

    expect(copiado, 'ABC234');
    expect(find.text('Código copiado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
