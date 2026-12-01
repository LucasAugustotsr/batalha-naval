import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/frota.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/partida/partida.dart';
import 'package:batalha_naval/telas/tela_jogo.dart';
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
    final partida = _PartidaFalsa();
    addTearDown(partida.dispose);
    await tester.pumpWidget(MaterialApp(home: TelaJogo(partida: partida)));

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
  });
}
