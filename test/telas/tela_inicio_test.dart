import 'package:batalha_naval/servicos/servico_crashlytics.dart';
import 'package:batalha_naval/telas/tela_diagnostico.dart';
import 'package:batalha_naval/telas/tela_inicio.dart';
import 'package:batalha_naval/telas/tela_posicionamento.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  Future<void> abrirInicio(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: TelaInicio(
          construirDiagnostico: (_) => TelaDiagnostico(
            uid: 'uid-teste',
            crashlytics: const ServicoCrashlytics(),
            carregarInfo: () async => PackageInfo(
              appName: 'Batalha Naval',
              packageName: 'br.com.lucas.batalha_naval',
              version: '1.0.0',
              buildNumber: '1',
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('A tela inicial mostra os quatro botões', (tester) async {
    await abrirInicio(tester);

    for (final rotulo in [
      'Jogar online',
      'Jogar contra a CPU',
      'Ranking',
      'Perfil',
    ]) {
      expect(find.widgetWithText(FilledButton, rotulo), findsOneWidget);
    }
  });

  testWidgets('Toque longo no título abre o Diagnóstico', (tester) async {
    await abrirInicio(tester);

    await tester.longPress(find.text('Batalha Naval'));
    await tester.pumpAndSettle();

    expect(find.text('Diagnóstico'), findsOneWidget);
    expect(find.text('uid-teste'), findsOneWidget);
    expect(find.text('1.0.0 (1)'), findsOneWidget);
  });

  testWidgets('Jogar contra a CPU abre o posicionamento', (tester) async {
    await abrirInicio(tester);
    await tester.tap(find.text('Jogar contra a CPU'));
    await tester.pumpAndSettle();

    final posicionamento = find.byType(TelaPosicionamento);
    expect(posicionamento, findsOneWidget);
    expect(tester.widget<TelaPosicionamento>(posicionamento).rapida, isFalse);

    await tester.tap(find.text('Pronto'));
    await tester.pumpAndSettle();
    expect(find.text('Jogar contra a CPU'), findsOneWidget);
  });
}
