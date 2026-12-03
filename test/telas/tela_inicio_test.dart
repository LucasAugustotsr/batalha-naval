import 'package:batalha_naval/servicos/servico_crashlytics.dart';
import 'package:batalha_naval/servicos/servico_jogadores.dart';
import 'package:batalha_naval/telas/tela_diagnostico.dart';
import 'package:batalha_naval/telas/tela_inicio.dart';
import 'package:batalha_naval/telas/tela_jogo.dart';
import 'package:batalha_naval/telas/tela_perfil.dart';
import 'package:batalha_naval/telas/tela_posicionamento.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _CrashlyticsFalso extends ServicoCrashlytics {
  final chaves = <String, Object>{};

  @override
  Future<void> definirChave(String nome, Object valor) async {
    chaves[nome] = valor;
  }
}

class _JogadoresFalso extends ServicoJogadores {
  _JogadoresFalso({this.perfil = const PerfilJogador(apelido: 'Lucas')})
    : super(uid: 'uid-teste');

  final PerfilJogador? perfil;
  final resultadosCpu = <bool>[];

  @override
  Future<PerfilJogador?> carregarPerfil() async => perfil;

  @override
  Future<void> registrarResultadoCpu(bool venceu) async {
    resultadosCpu.add(venceu);
  }
}

void main() {
  Future<void> abrirInicio(
    WidgetTester tester, {
    ServicoCrashlytics? crashlytics,
    ServicoJogadores? jogadores,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: TelaInicio(
          jogadores: jogadores ?? _JogadoresFalso(),
          crashlytics: crashlytics ?? const ServicoCrashlytics(),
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

  for (final rotulo in ['Jogar online', 'Jogar contra a CPU']) {
    testWidgets('$rotulo pede um perfil quando falta apelido', (tester) async {
      await abrirInicio(tester, jogadores: _JogadoresFalso(perfil: null));
      await tester.tap(find.text(rotulo));
      await tester.pumpAndSettle();

      expect(find.byType(TelaPerfil), findsOneWidget);
    });
  }

  testWidgets('Jogar contra a CPU mostra as opções Normal e Rápida', (
    tester,
  ) async {
    await abrirInicio(tester);
    await tester.tap(find.text('Jogar contra a CPU'));
    await tester.pumpAndSettle();

    final dialogo = find.byType(AlertDialog);
    expect(
      find.descendant(of: dialogo, matching: find.text('Partida normal')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialogo, matching: find.text('Partida rápida')),
      findsOneWidget,
    );
  });

  for (final (opcao, rapida) in [
    ('Partida normal', false),
    ('Partida rápida', true),
  ]) {
    testWidgets('$opcao abre o posicionamento e Pronto inicia a partida', (
      tester,
    ) async {
      final crashlytics = _CrashlyticsFalso();
      final jogadores = _JogadoresFalso();
      await abrirInicio(tester, crashlytics: crashlytics, jogadores: jogadores);
      await tester.tap(find.text('Jogar contra a CPU'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(opcao));
      await tester.pumpAndSettle();

      final posicionamento = find.byType(TelaPosicionamento);
      expect(tester.widget<TelaPosicionamento>(posicionamento).rapida, rapida);
      await tester.tap(find.text('Pronto'));
      await tester.pumpAndSettle();

      expect(find.byType(TelaJogo), findsOneWidget);
      expect(find.text('Sua vez'), findsOneWidget);
      expect(crashlytics.chaves, {'modo': 'cpu'});

      await tester.tap(find.text('Desistir'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Desistir').last);
      await tester.pumpAndSettle();
      expect(find.text('Derrota'), findsOneWidget);
      expect(find.text('Ranking atualizado'), findsOneWidget);
      expect(jogadores.resultadosCpu, [false]);
      await tester.tap(find.text('Voltar ao início'));
      await tester.pumpAndSettle();
      expect(find.text('Jogar contra a CPU'), findsOneWidget);
    });
  }
}
