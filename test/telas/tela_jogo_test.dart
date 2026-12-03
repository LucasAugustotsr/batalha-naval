import 'dart:math';

import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/partida/partida.dart';
import 'package:batalha_naval/telas/tela_jogo.dart';
import 'package:batalha_naval/telas/widgets/grade_tabuleiro.dart';
import 'package:batalha_naval/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _PartidaFalsa extends Partida {
  @override
  String get meuUid => 'eu';

  @override
  String vez = 'outro';

  @override
  bool aguardandoResultado = false;

  @override
  ResultadoTiro? ultimoResultado;

  @override
  final meuTabuleiro = Tabuleiro(Frota.frotaDemonstracao(false));

  @override
  bool get terminou => false;

  @override
  String? get vencedor => null;

  @override
  String? get desistiu => null;

  @override
  EstatisticasTiros get meusTiros => (tiros: 0, acertos: 0);

  @override
  EstatisticasTiros get tirosAdversario => (tiros: 0, acertos: 0);

  final disparos = <Coordenada>[];

  @override
  EstadoCasa estadoAdversarioDe(Coordenada casa) => EstadoCasa.vazia;

  @override
  Future<void> atirar(Coordenada casa) async {
    disparos.add(casa);
    aguardandoResultado = true;
    notifyListeners();
  }

  @override
  Future<void> desistir() async {}

  void mudarVez(String uid) {
    vez = uid;
    aguardandoResultado = false;
    notifyListeners();
  }
}

void main() {
  testWidgets('A grade só aceita toque na minha vez sem resultado pendente', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final partida = _PartidaFalsa();
    addTearDown(partida.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: temaNaval,
        home: TelaJogo(partida: partida),
      ),
    );

    final alvo = find
        .byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.label == 'A1, Sem tiro',
        )
        .first;
    expect(find.text('Vez do adversário'), findsOneWidget);
    await tester.tap(alvo);
    expect(partida.disparos, isEmpty);

    partida.mudarVez('eu');
    await tester.pump();
    expect(find.text('Sua vez'), findsOneWidget);
    await tester.tap(alvo);
    await tester.tap(alvo);
    await tester.pump();
    expect(find.text('Aguardando resultado…'), findsOneWidget);
    expect(partida.disparos, [const Coordenada(0, 0)]);

    partida.ultimoResultado = const ResultadoTiro.agua();
    partida.mudarVez('outro');
    await tester.pump();
    expect(find.text('Vez do adversário'), findsOneWidget);
    expect(find.text('Água'), findsOneWidget);
    final grades = find.byType(GradeTabuleiro);
    expect(
      tester.getTopLeft(grades.first).dy,
      lessThan(tester.getTopLeft(grades.last).dy),
    );
    expect(find.byType(Scrollable), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Deitado, as duas grades cabem acima da barra sem rolar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final partida = _PartidaFalsa()
      ..vez = 'eu'
      ..ultimoResultado = const ResultadoTiro.agua();
    addTearDown(partida.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: temaNaval,
        home: TelaJogo(partida: partida),
      ),
    );

    final grades = find.byType(GradeTabuleiro);
    expect(grades, findsNWidgets(2));
    final adversario = tester.getRect(grades.first);
    final minhaFrota = tester.getRect(grades.last);
    expect(adversario.right, lessThan(minhaFrota.left));
    expect(adversario.width, greaterThan(minhaFrota.width));
    expect(adversario.bottom, lessThanOrEqualTo(752));
    expect(minhaFrota.bottom, lessThanOrEqualTo(752));
    expect(find.text('Sua vez'), findsOneWidget);
    expect(find.text('Água'), findsOneWidget);
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);

    double contraste(Color primeiro, Color segundo) {
      final a = primeiro.computeLuminance();
      final b = segundo.computeLuminance();
      return (max(a, b) + 0.05) / (min(a, b) + 0.05);
    }

    final faixa = tester.widget<Text>(find.text('Sua vez'));
    final fundoDaFaixa = tester.widget<ColoredBox>(
      find
          .ancestor(of: find.text('Sua vez'), matching: find.byType(ColoredBox))
          .first,
    );
    expect(
      contraste(faixa.style!.color!, fundoDaFaixa.color),
      greaterThanOrEqualTo(4.5),
    );
    for (final rotulo in ['A', 'H', '1', '8']) {
      final texto = tester.widget<Text>(
        find.descendant(of: grades.first, matching: find.text(rotulo)),
      );
      expect(
        contraste(texto.style!.color!, temaNaval.scaffoldBackgroundColor),
        greaterThanOrEqualTo(4.5),
      );
    }

    final alvo = find.descendant(
      of: grades.first,
      matching: find.bySemanticsLabel('A1, Sem tiro'),
    );
    await tester.tap(alvo);
    expect(partida.disparos, [const Coordenada(0, 0)]);
  });
}
