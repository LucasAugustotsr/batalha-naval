import 'dart:math';

import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/partida/partida.dart';
import 'package:batalha_naval/telas/tela_jogo.dart';
import 'package:batalha_naval/telas/widgets/grade_tabuleiro.dart';
import 'package:batalha_naval/tema.dart';
import 'package:flutter/services.dart';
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
  EstatisticasTiros meusTiros = (tiros: 0, acertos: 0);

  @override
  EstatisticasTiros get tirosAdversario => (tiros: 0, acertos: 0);

  final disparos = <Coordenada>[];
  final casasAdversarias = <Coordenada, EstadoCasa>{};

  @override
  EstadoCasa estadoAdversarioDe(Coordenada casa) =>
      casasAdversarias[casa] ?? EstadoCasa.vazia;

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
  testWidgets('A faixa troca entre as três cores e termina em 300 ms', (
    tester,
  ) async {
    final partida = _PartidaFalsa()..vez = 'eu';
    addTearDown(partida.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: temaNaval,
        home: TelaJogo(partida: partida),
      ),
    );

    Finder faixa(String texto) => find.ancestor(
      of: find.text(texto),
      matching: find.byType(AnimatedContainer),
    );

    void conferir(String texto, Color fundo) {
      final barra = tester.widget<AnimatedContainer>(faixa(texto));
      expect((barra.decoration! as BoxDecoration).color, fundo);
      final corTexto = tester.widget<Text>(find.text(texto)).style!.color!;
      expect(corTexto, Colors.white);
      expect(
        (corTexto.computeLuminance() + 0.05) /
            (fundo.computeLuminance() + 0.05),
        greaterThanOrEqualTo(4.5),
      );
    }

    conferir('Sua vez', const Color(0xFF2E7D32));
    partida.mudarVez('outro');
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.text('Sua vez'), findsNothing);
    conferir('Vez do adversário', const Color(0xFFC62828));

    partida.mudarVez('eu');
    await partida.atirar(const Coordenada(0, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Vez do adversário'), findsNothing);
    conferir('Aguardando resultado…', const Color(0xFF455A64));
  });

  for (final semAnimacoes in [false, true]) {
    testWidgets(
      'Marcas existentes aparecem direto (movimento reduzido: $semAnimacoes)',
      (tester) async {
        final vibracoes = <MethodCall>[];
        final mensageiro = tester.binding.defaultBinaryMessenger;
        mensageiro.setMockMethodCallHandler(SystemChannels.platform, (
          chamada,
        ) async {
          if (chamada.method == 'HapticFeedback.vibrate') {
            vibracoes.add(chamada);
          }
          return null;
        });
        addTearDown(
          () => mensageiro.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        const marcaAntiga = Coordenada(0, 0);
        const marcaNova = Coordenada(0, 1);
        final partida = _PartidaFalsa()
          ..casasAdversarias[marcaAntiga] = EstadoCasa.acerto
          ..casasAdversarias[const Coordenada(0, 2)] = EstadoCasa.afundado
          ..ultimoResultado = const ResultadoTiro.acerto();
        addTearDown(partida.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: temaNaval,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: semAnimacoes),
              child: child!,
            ),
            home: TelaJogo(partida: partida),
          ),
        );

        Finder escalaDaCasa(String rotulo) => find.descendant(
          of: find.bySemanticsLabel(rotulo),
          matching: find.byType(ScaleTransition),
        );
        expect(find.bySemanticsLabel('A1, Acerto'), findsOneWidget);
        expect(escalaDaCasa('A1, Acerto'), findsNothing);
        expect(find.bySemanticsLabel('A3, Afundado'), findsOneWidget);
        expect(escalaDaCasa('A3, Afundado'), findsNothing);
        expect(vibracoes, isEmpty);

        partida.meusTiros = (tiros: 3, acertos: 3);
        partida.casasAdversarias[marcaNova] = EstadoCasa.afundado;
        partida.mudarVez('eu');
        await tester.pump();
        expect(vibracoes, hasLength(1));
        final escala = escalaDaCasa('A2, Afundado');
        final escalaResultado = find.ancestor(
          of: find.text('Acerto!'),
          matching: find.byType(ScaleTransition),
        );
        if (semAnimacoes) {
          expect(escala, findsNothing);
          expect(escalaResultado, findsNothing);
          expect(find.text('Vez do adversário'), findsNothing);
        } else {
          expect(
            tester.widget<ScaleTransition>(escala).scale.value,
            closeTo(0.6, 0.001),
          );
          expect(
            tester.widget<ScaleTransition>(escalaResultado).scale.value,
            closeTo(0.94, 0.001),
          );
        }
        await tester.pump(const Duration(milliseconds: 250));
        if (!semAnimacoes) {
          expect(tester.widget<ScaleTransition>(escala).scale.value, 1);
          expect(
            tester.widget<ScaleTransition>(escalaResultado).scale.value,
            1,
          );
        }
        partida.mudarVez('eu');
        await tester.pumpAndSettle();
        expect(escala, findsNothing);
        expect(vibracoes, hasLength(1));
        expect(escalaDaCasa('A1, Acerto'), findsNothing);
      },
    );
  }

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
    final faixa = find.ancestor(
      of: find.text('Vez do adversário'),
      matching: find.byType(AnimatedContainer),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Água')).dy - tester.getBottomLeft(faixa).dy,
      closeTo(12, 0.01),
    );
    final grades = find.byType(GradeTabuleiro);
    expect(
      tester.getTopLeft(grades.first).dy,
      lessThan(tester.getTopLeft(grades.last).dy),
    );
    expect(find.byType(Scrollable), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  for (final tamanho in [const Size(800, 360), const Size(915, 412)]) {
    testWidgets(
      'Deitado em ${tamanho.width.toInt()}×${tamanho.height.toInt()}, '
      'a grade usa a altura do corpo e a faixa cabe no painel',
      (tester) async {
        tester.view.physicalSize = tamanho;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final partida = _PartidaFalsa()..vez = 'eu';
        addTearDown(partida.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: temaNaval,
            home: TelaJogo(partida: partida),
          ),
        );

        final grades = find.byType(GradeTabuleiro);
        expect(grades, findsNWidgets(2));
        expect(find.text('Água'), findsNothing);
        final frotaAntes = tester.getRect(grades.last);
        partida.ultimoResultado = const ResultadoTiro.agua();
        partida.mudarVez('eu');
        await tester.pump();
        expect(tester.getRect(grades.last), frotaAntes);
        await tester.pumpAndSettle();

        final adversario = tester.getRect(grades.first);
        final frota = tester.getRect(grades.last);
        final titulo = find.text('Adversário');
        final painel = tester.getRect(
          find
              .ancestor(
                of: find.text('Minha frota'),
                matching: find.byType(Column),
              )
              .first,
        );
        final faixa = tester.getRect(
          find.ancestor(
            of: find.text('Sua vez'),
            matching: find.byType(AnimatedContainer),
          ),
        );
        final alturaDoCorpo =
            tamanho.height - tester.getBottomLeft(find.byType(AppBar)).dy - 16;
        expect(
          adversario.height,
          greaterThanOrEqualTo(
            alturaDoCorpo - tester.getSize(titulo).height - 4,
          ),
        );
        expect(adversario.width, closeTo(adversario.height, 0.01));
        expect(painel.left - adversario.right, closeTo(16, 0.01));
        expect(painel.width, 320);
        expect(faixa.topLeft, painel.topLeft);
        expect(faixa.width, painel.width);
        expect(faixa.height, 40);
        expect(
          tester.getTopLeft(find.text('Água')).dy - faixa.bottom,
          closeTo(12, 0.01),
        );
        expect(frota, frotaAntes);
        expect(frota.width, closeTo(frota.height, 0.01));
        expect(frota.center.dx, closeTo(painel.center.dx, 0.01));
        expect(frota.bottom, closeTo(painel.bottom, 0.01));
        expect(find.byType(Scrollable), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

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
      ..meusTiros = (tiros: 3, acertos: 1);
    addTearDown(partida.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: temaNaval,
        home: TelaJogo(partida: partida),
      ),
    );

    final grades = find.byType(GradeTabuleiro);
    expect(grades, findsNWidgets(2));
    expect(find.text('Água'), findsNothing);
    final adversarioAntes = tester.getRect(grades.first);
    partida.ultimoResultado = const ResultadoTiro.agua();
    partida.mudarVez('eu');
    await tester.pump();
    expect(tester.getRect(grades.first), adversarioAntes);
    await tester.pumpAndSettle();

    final adversario = tester.getRect(grades.first);
    expect(adversario, adversarioAntes);
    final minhaFrota = tester.getRect(grades.last);
    final colunaAdversaria = tester.getRect(
      find
          .ancestor(of: find.text('Adversário'), matching: find.byType(Column))
          .first,
    );
    final painel = tester.getRect(
      find
          .ancestor(of: find.text('Minha frota'), matching: find.byType(Column))
          .first,
    );
    final faixaDeVez = tester.getRect(
      find.ancestor(
        of: find.text('Sua vez'),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(painel.left - adversario.right, closeTo(16, 0.01));
    expect(painel.height, closeTo(colunaAdversaria.height, 0.01));
    expect(painel.top, closeTo(colunaAdversaria.top, 0.01));
    expect(adversario.left, closeTo(1280 - painel.right, 2));
    expect(faixaDeVez.left, closeTo(adversario.left, 0.01));
    expect(faixaDeVez.right, closeTo(painel.right, 0.01));
    expect(
      tester.getTopLeft(find.text('Água')).dy - faixaDeVez.bottom,
      closeTo(12, 0.01),
    );
    expect(faixaDeVez.bottom, lessThan(colunaAdversaria.top));
    final topoDoCorpo = tester.getBottomLeft(find.byType(AppBar)).dy;
    expect(faixaDeVez.top - topoDoCorpo, closeTo(752 - painel.bottom, 2));
    expect(adversario.width, closeTo(adversario.height, 0.01));
    expect(minhaFrota.center.dx, closeTo(painel.center.dx, 0.01));
    expect(minhaFrota.width, 320);
    expect(adversario.width, greaterThan(minhaFrota.width));
    expect(adversario.bottom, lessThanOrEqualTo(752));
    expect(minhaFrota.bottom, lessThanOrEqualTo(752));
    expect(find.text('Sua vez'), findsOneWidget);
    expect(find.text('Água'), findsOneWidget);
    expect(find.text('Tiros: 3 · Acertos: 1'), findsOneWidget);
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);

    double contraste(Color primeiro, Color segundo) {
      final a = primeiro.computeLuminance();
      final b = segundo.computeLuminance();
      return (max(a, b) + 0.05) / (min(a, b) + 0.05);
    }

    final faixa = tester.widget<Text>(find.text('Sua vez'));
    final fundoDaFaixa = tester.widget<AnimatedContainer>(
      find
          .ancestor(
            of: find.text('Sua vez'),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(
      contraste(
        faixa.style!.color!,
        (fundoDaFaixa.decoration! as BoxDecoration).color!,
      ),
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
