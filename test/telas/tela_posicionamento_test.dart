import 'dart:math';

import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/navio.dart';
import 'package:batalha_naval/jogo/serializacao.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/telas/tela_posicionamento.dart';
import 'package:batalha_naval/telas/widgets/grade_tabuleiro.dart';
import 'package:batalha_naval/tema.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _grade = find.byType(GradeTabuleiro);
final _pronto = find.widgetWithText(FilledButton, 'Pronto');
final _girar = find.widgetWithText(OutlinedButton, 'Girar');

Finder _forma(TipoNavio tipo) => find.byWidgetPredicate(
  (widget) => widget is Draggable && widget.key == ValueKey(tipo),
);

void _tela(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _abrir(
  WidgetTester tester, {
  bool rapida = true,
  bool semAnimacoes = false,
  ValueChanged<Frota>? onPronto,
}) => tester.pumpWidget(
  MaterialApp(
    theme: temaNaval,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: semAnimacoes),
      child: child!,
    ),
    home: TelaPosicionamento(rapida: rapida, onPronto: onPronto ?? (_) {}),
  ),
);

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pump();
}

Offset _centroDaCasa(WidgetTester tester, int linha, int coluna) {
  final grade = tester.getRect(_grade);
  final casa = grade.width / 9;
  return grade.topLeft + Offset((coluna + 1.5) * casa, (linha + 1.5) * casa);
}

Set<String> _ocupadas(WidgetTester tester) {
  final grade = tester.widget<GradeTabuleiro>(_grade);
  return {
    for (var linha = 0; linha < 8; linha++)
      for (var coluna = 0; coluna < 8; coluna++)
        if (grade.estadoDe(Coordenada(linha, coluna)) == EstadoCasa.navio)
          Coordenada(linha, coluna).rotulo,
  };
}

Future<TestGesture> _comecarArrasto(
  WidgetTester tester,
  Offset origem, {
  PointerDeviceKind tipo = PointerDeviceKind.touch,
}) async {
  final gesto = await tester.startGesture(origem, kind: tipo);
  await gesto.moveBy(const Offset(20, 0));
  await tester.pump();
  return gesto;
}

Future<void> _arrastar(
  WidgetTester tester,
  Offset origem,
  Offset destino,
) async {
  final gesto = await _comecarArrasto(tester, origem);
  await gesto.moveTo(destino);
  await tester.pump();
  await gesto.up();
  await tester.pumpAndSettle();
}

Offset _primeiraCasa(WidgetTester tester, TipoNavio tipo) {
  final forma = tester.getRect(_forma(tipo));
  final lado = min(forma.height, forma.width);
  return forma.topLeft + Offset(lado / 2, lado / 2);
}

void main() {
  for (final rapida in [false, true]) {
    testWidgets(
      'Limpar e confirmar a frota montada por arrasto (rápida: $rapida)',
      (tester) async {
        _tela(tester, const Size(360, 740));
        Frota? recebida;
        await _abrir(
          tester,
          rapida: rapida,
          onPronto: (frota) => recebida = frota,
        );
        expect(tester.widget<FilledButton>(_pronto).onPressed, isNotNull);

        await _tocar(tester, find.text('Limpar tabuleiro'));
        expect(_ocupadas(tester), isEmpty);
        expect(tester.widget<FilledButton>(_pronto).onPressed, isNull);

        final composicao = rapida ? Frota.rapida : Frota.completa;
        for (final (linha, tipo) in composicao.indexed) {
          await tester.ensureVisible(_forma(tipo));
          await _arrastar(
            tester,
            _primeiraCasa(tester, tipo),
            _centroDaCasa(tester, linha, 0),
          );
          final completo = linha == composicao.length - 1;
          expect(
            tester.widget<FilledButton>(_pronto).onPressed != null,
            completo,
          );
        }
        await _tocar(tester, _pronto);
        expect(
          Tabuleiro(recebida!, composicao: composicao).frota.navios,
          hasLength(composicao.length),
        );
        expect(_ocupadas(tester), {
          'A1',
          'A2',
          'A3',
          if (!rapida) ...{'A4', 'B3', 'C1', 'C2', 'C3', 'D1', 'D2'},
          'B1',
          'B2',
        });
      },
    );
  }

  testWidgets('O Cruzador segue a ponta segurada pelo mouse até A6–A8', (
    tester,
  ) async {
    _tela(tester, const Size(1280, 800));
    await _abrir(tester);
    await _tocar(tester, find.text('Limpar tabuleiro'));
    final cruzador = _forma(TipoNavio.cruzador);
    final forma = tester.getRect(cruzador);
    expect(forma.height, lessThan(tester.getSize(_grade).width / 9));
    final gesto = await _comecarArrasto(
      tester,
      forma.centerRight - Offset(forma.height / 2, 0),
      tipo: PointerDeviceKind.mouse,
    );
    await gesto.moveTo(_centroDaCasa(tester, 0, 7));
    await tester.pump();
    final verde = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox && widget.color == const Color(0xFF607A70),
    );
    expect(verde, findsNWidgets(3));
    expect(_ocupadas(tester), isEmpty);
    await gesto.up();
    await tester.pumpAndSettle();
    expect(_ocupadas(tester), {'A6', 'A7', 'A8'});
    expect(find.text('Cruzador (3)'), findsNothing);
  });

  for (final semAnimacoes in [false, true]) {
    testWidgets(
      'Solturas sobrepostas, fora da borda ou fora da grade devolvem a peça (movimento reduzido: $semAnimacoes)',
      (tester) async {
        await _abrir(tester, semAnimacoes: semAnimacoes);
        await _tocar(tester, find.text('Limpar tabuleiro'));
        await _arrastar(
          tester,
          _primeiraCasa(tester, TipoNavio.destroier),
          _centroDaCasa(tester, 2, 0),
        );
        final origem = _primeiraCasa(tester, TipoNavio.cruzador);
        final vermelho = find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox &&
              widget.color ==
                  temaNaval.colorScheme.error.withValues(alpha: 0.7),
        );
        for (final (destino, casasVermelhas) in [
          (_centroDaCasa(tester, 0, 6), 2),
          (_centroDaCasa(tester, 2, 0), 3),
          (tester.getCenter(find.byType(AppBar)), 0),
        ]) {
          final gesto = await _comecarArrasto(tester, origem);
          await gesto.moveTo(destino);
          await tester.pump();
          expect(vermelho, findsNWidgets(casasVermelhas));
          await gesto.up();
          await tester.pump();
          expect(
            find.byType(TweenAnimationBuilder<double>),
            semAnimacoes ? findsNothing : findsOneWidget,
          );
          if (!semAnimacoes) {
            await tester.pump(const Duration(milliseconds: 200));
          }
          await tester.pumpAndSettle();
          expect(_ocupadas(tester), {'C1', 'C2'});
          expect(_primeiraCasa(tester, TipoNavio.cruzador), origem);
          expect(find.text('Cruzador (3)'), findsOneWidget);
        }
      },
    );
  }

  testWidgets('Mover ignora a origem do navio e devolver retira da grade', (
    tester,
  ) async {
    await _abrir(tester);
    await _tocar(tester, find.text('Frota de demonstração'));
    await tester.tapAt(_centroDaCasa(tester, 2, 1));
    await tester.pump();
    expect(_ocupadas(tester), {'C1', 'C2', 'C3', 'G1', 'G2'});

    await _arrastar(
      tester,
      _centroDaCasa(tester, 2, 1),
      _centroDaCasa(tester, 2, 2),
    );
    expect(_ocupadas(tester), {'C2', 'C3', 'C4', 'G1', 'G2'});
    await _arrastar(
      tester,
      _centroDaCasa(tester, 2, 1),
      _centroDaCasa(tester, 6, 0),
    );
    expect(_ocupadas(tester), {'C2', 'C3', 'C4', 'G1', 'G2'});
    await _arrastar(
      tester,
      _centroDaCasa(tester, 2, 3),
      tester.getCenter(find.text('Navios')),
    );
    expect(_ocupadas(tester), {'G1', 'G2'});
    expect(find.text('Cruzador (3)'), findsOneWidget);
    expect(tester.widget<FilledButton>(_pronto).onPressed, isNull);
  });

  for (final (origem, destino, colocado, sobreposto) in [
    ('do quadro', 'fora da grade', false, false),
    ('do quadro', 'sobre outro navio', false, true),
    ('da grade', 'sobre outro navio', true, true),
  ]) {
    testWidgets(
      'Trocar para retrato ao arrastar $origem e soltar $destino libera a tela',
      (tester) async {
        _tela(tester, const Size(1280, 800));
        await _abrir(tester);
        await _tocar(tester, find.text('Frota de demonstração'));
        final cruzador = _forma(TipoNavio.cruzador);
        if (!colocado) {
          await _arrastar(
            tester,
            _centroDaCasa(tester, 2, 0),
            tester.getCenter(find.text('Navios')),
          );
        }
        final antes = _ocupadas(tester);
        final gesto = await _comecarArrasto(
          tester,
          _primeiraCasa(tester, TipoNavio.cruzador),
        );
        tester.view.physicalSize = const Size(800, 1280);
        await tester.pump();
        await gesto.moveTo(
          sobreposto
              ? _centroDaCasa(tester, 6, 0)
              : tester.getCenter(find.byType(AppBar)),
        );
        await tester.pump();
        expect(tester.widget<OutlinedButton>(_girar).onPressed, isNull);
        final previaInvalida = find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox &&
              widget.color ==
                  temaNaval.colorScheme.error.withValues(alpha: 0.7),
        );
        expect(previaInvalida, findsNWidgets(sobreposto ? 3 : 0));

        await gesto.up();
        await tester.pump();
        expect(
          find.byType(TweenAnimationBuilder<double>),
          colocado ? findsOneWidget : findsNothing,
        );
        await tester.pumpAndSettle();
        expect(tester.widget<OutlinedButton>(_girar).onPressed, isNotNull);
        expect(previaInvalida, findsNothing);
        expect(_ocupadas(tester), antes);

        await _tocar(tester, _girar);
        expect(tester.getSize(cruzador).aspectRatio, closeTo(1 / 3, 0.001));
        if (colocado) {
          expect(_ocupadas(tester), {'C1', 'D1', 'E1', 'G1', 'G2'});
        }
        await _tocar(tester, find.text('Sortear frota'));
        expect(tester.widget<OutlinedButton>(_girar).onPressed, isNull);
        expect(tester.widget<FilledButton>(_pronto).onPressed, isNotNull);
        await _tocar(tester, find.text('Limpar tabuleiro'));
        expect(_ocupadas(tester), isEmpty);

        await _arrastar(
          tester,
          _primeiraCasa(tester, TipoNavio.cruzador),
          _centroDaCasa(tester, 0, 0),
        );
        expect(_ocupadas(tester), {'A1', 'A2', 'A3'});
      },
    );
  }

  testWidgets('Girar começa desabilitado e gira só a forma selecionada', (
    tester,
  ) async {
    await _abrir(tester);
    await _tocar(tester, find.text('Limpar tabuleiro'));
    expect(tester.widget<OutlinedButton>(_girar).onPressed, isNull);
    final cruzador = _forma(TipoNavio.cruzador);
    final destroier = _forma(TipoNavio.destroier);
    final destroierAntes = tester.getSize(destroier);
    expect(tester.getSize(cruzador).aspectRatio, closeTo(3, 0.001));
    await _tocar(tester, cruzador);
    await _tocar(tester, _girar);
    expect(tester.getSize(cruzador).aspectRatio, closeTo(1 / 3, 0.001));
    expect(tester.getSize(destroier), destroierAntes);

    await _arrastar(
      tester,
      _primeiraCasa(tester, TipoNavio.cruzador),
      _centroDaCasa(tester, 0, 0),
    );
    expect(_ocupadas(tester), {'A1', 'B1', 'C1'});
    await _tocar(tester, _girar);
    expect(_ocupadas(tester), {'A1', 'A2', 'A3'});
    expect(tester.getSize(destroier), destroierAntes);
  });

  for (final semAnimacoes in [false, true]) {
    testWidgets(
      'Giro sem espaço conserva a frota (movimento reduzido: $semAnimacoes)',
      (tester) async {
        await _abrir(tester, semAnimacoes: semAnimacoes);
        await _tocar(tester, find.text('Frota de demonstração'));
        await _arrastar(
          tester,
          _centroDaCasa(tester, 2, 0),
          _centroDaCasa(tester, 7, 0),
        );
        await tester.tapAt(_centroDaCasa(tester, 7, 1));
        await tester.pump();
        await _tocar(tester, _girar);
        expect(_ocupadas(tester), {'G1', 'G2', 'H1', 'H2', 'H3'});
        final vermelho = find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox &&
              widget.color ==
                  temaNaval.colorScheme.error.withValues(alpha: 0.7),
        );
        if (semAnimacoes) {
          expect(find.text('Não cabe aqui'), findsOneWidget);
          expect(vermelho, findsNothing);
        } else {
          expect(vermelho, findsOneWidget);
          await tester.pump(const Duration(milliseconds: 599));
          expect(vermelho, findsOneWidget);
          await tester.pump(const Duration(milliseconds: 1));
          expect(vermelho, findsNothing);
        }
      },
    );
  }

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

  for (final tamanho in const [
    Size(360, 740),
    Size(412, 915),
    Size(800, 1280),
    Size(1280, 800),
    Size(915, 412),
  ]) {
    testWidgets(
      'Posicionamento sem overflow em ${tamanho.width} × ${tamanho.height}',
      (tester) async {
        _tela(tester, tamanho);
        tester.view.padding = const FakeViewPadding(bottom: 24);
        addTearDown(tester.view.resetPadding);
        await _abrir(tester, rapida: false);
        await _tocar(tester, find.text('Limpar tabuleiro'));
        final grade = tester.getRect(_grade);
        final corpo = tester.getRect(
          find.ancestor(of: _grade, matching: find.byType(SafeArea)),
        );
        final navios = tester.getRect(find.text('Navios'));
        expect(grade.width, closeTo(grade.height, 0.01));
        expect(grade.left, greaterThanOrEqualTo(0));
        expect(grade.right, lessThanOrEqualTo(tamanho.width));
        final deitado = tamanho.width > tamanho.height;
        if (deitado) {
          expect(grade.width, closeTo(corpo.height - 24 - 16, 0.01));
          expect(navios.left, greaterThan(grade.right));
          final pronto = tester.getRect(_pronto);
          expect(pronto.left - grade.right, closeTo(24, 0.01));
          expect(pronto.width, 320);
          expect(grade.left, closeTo(tamanho.width - pronto.right, 2));
          expect(grade.bottom, lessThan(tamanho.height - 24));
        } else {
          expect(grade.width, min(560, tamanho.width - 32));
          expect(navios.bottom, lessThan(grade.top));
          expect(tester.getRect(_pronto).top, greaterThan(grade.bottom));
          expect(
            tester.getCenter(_girar).dy,
            tester
                .getCenter(
                  find.widgetWithText(OutlinedButton, 'Limpar tabuleiro'),
                )
                .dy,
          );
        }
        expect(find.text('A'), findsOneWidget);
        expect(find.text('H'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('8'), findsOneWidget);
        final selecao = _forma(TipoNavio.encouracado);
        await _tocar(tester, selecao);
        await _tocar(tester, _girar);
        await tester.ensureVisible(_pronto);
        expect(_pronto.hitTestable(), findsOneWidget);
        expect(tester.widget<FilledButton>(_pronto).onPressed, isNull);
        if (deitado) expect(tester.getRect(_grade), grade);
        expect(tester.takeException(), isNull);
      },
    );
  }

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
