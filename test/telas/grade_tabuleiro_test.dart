import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/telas/widgets/grade_tabuleiro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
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
