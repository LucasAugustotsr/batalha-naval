import 'dart:math';

import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/serializacao.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/telas/tela_posicionamento.dart';
import 'package:batalha_naval/telas/widgets/grade_tabuleiro.dart';
import 'package:batalha_naval/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Sortear muda a frota e Pronto devolve a frota rápida exibida', (
    tester,
  ) async {
    Frota? frotaRecebida;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaPosicionamento(
          rapida: true,
          random: Random(42),
          onPronto: (frota) => frotaRecebida = frota,
        ),
      ),
    );

    await tester.tap(find.text('Pronto'));
    final anterior = frotaToMap(frotaRecebida!);
    frotaRecebida = null;
    await tester.tap(find.text('Sortear frota'));
    await tester.pump();

    await tester.tap(find.text('Pronto'));
    expect(frotaToMap(frotaRecebida!), isNot(anterior));
    expect(
      Tabuleiro(frotaRecebida!, composicao: Frota.rapida).frota.navios,
      hasLength(2),
    );
    for (final casa in frotaRecebida!.navios.expand((navio) => navio.casas)) {
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == '${casa.rotulo}, Navio',
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('O posicionamento cabe em uma tela de 360 × 740', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: TelaPosicionamento(onPronto: (_) {})),
    );

    final grade = find.byType(GradeTabuleiro);
    expect(tester.getTopLeft(grade).dx, greaterThanOrEqualTo(0));
    expect(tester.getTopRight(grade).dx, lessThanOrEqualTo(360));
    expect(find.text('A'), findsOneWidget);
    expect(find.text('H'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    final pronto = find.widgetWithText(FilledButton, 'Pronto');
    expect(
      tester.getRect(pronto).top,
      greaterThan(tester.getRect(grade).bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Deitado, a grade fica ao lado do Pronto acima da barra', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    Frota? frotaRecebida;

    await tester.pumpWidget(
      MaterialApp(
        theme: temaNaval,
        home: TelaPosicionamento(onPronto: (frota) => frotaRecebida = frota),
      ),
    );

    final grade = tester.getRect(find.byType(GradeTabuleiro));
    final pronto = find.widgetWithText(FilledButton, 'Pronto');
    final botao = tester.getRect(pronto);
    expect(grade.width, closeTo(grade.height, 0.01));
    expect(grade.right, lessThan(botao.left));
    expect(botao.bottom, lessThanOrEqualTo(752));
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(pronto);
    expect(frotaRecebida, isNotNull);
  });

  testWidgets('Em debug, o botão carrega a frota rápida de demonstração', (
    tester,
  ) async {
    Frota? frotaRecebida;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaPosicionamento(
          rapida: true,
          onPronto: (frota) => frotaRecebida = frota,
        ),
      ),
    );

    await tester.tap(find.text('Frota de demonstração'));
    await tester.pump();
    await tester.tap(find.text('Pronto'));
    expect(
      frotaToMap(frotaRecebida!),
      frotaToMap(Frota.frotaDemonstracao(true)),
    );
  });

  testWidgets('A grade do jogador distingue navio, água, acerto e afundado', (
    tester,
  ) async {
    const acerto = Coordenada(0, 0);
    const agua = Coordenada(1, 0);
    final tabuleiro = Tabuleiro(
      Frota.frotaDemonstracao(false),
      tirosRecebidos: [
        acerto,
        agua,
        const Coordenada(6, 0),
        const Coordenada(6, 1),
      ],
    );
    Coordenada? casaTocada;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: GradeTabuleiro.doTabuleiro(
              tabuleiro,
              onToque: (casa) => casaTocada = casa,
            ),
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('A2, Navio'), findsOneWidget);
    expect(find.bySemanticsLabel('B1, Água'), findsOneWidget);
    final afundado = find.bySemanticsLabel('G1, Afundado');
    expect(afundado, findsOneWidget);
    final alvo = find.bySemanticsLabel('A1, Acerto');
    expect(alvo, findsOneWidget);
    Color corDaCasa(Finder casa) => tester
        .widget<Material>(
          find.descendant(of: casa, matching: find.byType(Material)),
        )
        .color!;
    expect(
      corDaCasa(afundado).computeLuminance(),
      lessThan(corDaCasa(alvo).computeLuminance()),
    );
    await tester.tap(alvo);
    expect(casaTocada, acerto);
  });
}
