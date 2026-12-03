import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/telas/widgets/grade_tabuleiro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Água anima ao marcar a casa e não repete ao reconstruir', (
    tester,
  ) async {
    var estado = EstadoCasa.vazia;
    Future<void> montar() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: GradeTabuleiro(tamanho: 1, estadoDe: (_) => estado),
          ),
        ),
      ),
    );
    final escala = find.descendant(
      of: find.bySemanticsLabel('A1, Água'),
      matching: find.byType(ScaleTransition),
    );

    await montar();
    estado = EstadoCasa.agua;
    await montar();
    expect(tester.widget<ScaleTransition>(escala).scale.value, 0.6);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.widget<ScaleTransition>(escala).scale.value, 1);
    await tester.pumpAndSettle();
    await montar();
    expect(escala, findsNothing);
    expect(find.bySemanticsLabel('A1, Água'), findsOneWidget);
  });

  testWidgets('A grade adversária mostra estados públicos e informa o toque', (
    tester,
  ) async {
    const agua = Coordenada(0, 0);
    const acerto = Coordenada(1, 1);
    final toques = <Coordenada>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: GradeTabuleiro(
              tamanho: 8,
              estadoDe: (casa) => switch (casa) {
                agua => EstadoCasa.agua,
                acerto => EstadoCasa.acerto,
                _ => EstadoCasa.vazia,
              },
              onToque: toques.add,
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('A1, Água'), findsOneWidget);
    expect(find.bySemanticsLabel('B2, Acerto'), findsOneWidget);
    final casaVazia = find.bySemanticsLabel('H8, Sem tiro');
    expect(casaVazia, findsOneWidget);

    await tester.tap(casaVazia);
    expect(toques, [const Coordenada(7, 7)]);
  });
}
