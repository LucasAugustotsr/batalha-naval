import 'dart:convert';

import 'package:batalha_naval/servicos/servico_jogadores.dart';
import 'package:batalha_naval/telas/tela_ranking.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

class _JogadorFalso implements JogadorRanking {
  const _JogadorFalso(this.perfil);

  @override
  final PerfilJogador perfil;
  @override
  int get pontos => 3;
  @override
  double get precisao => 0.5;
  @override
  int get vitorias => 1;
  @override
  int get derrotas => 0;
  @override
  int get vitoriasCpu => 0;
  @override
  int get derrotasCpu => 0;
}

class _ServicoFalso extends ServicoJogadores {
  _ServicoFalso({this.jogadores = _jogadores}) : super(uid: 'uid-teste');

  final consultas = <({String? uf, String? cidade})>[];
  final List<JogadorRanking> jogadores;
  static const _jogadores = [
    _JogadorFalso(
      PerfilJogador(
        apelido: 'Alice',
        uf: 'PA',
        cidade: 'Belém',
        consentiuLocal: true,
      ),
    ),
    _JogadorFalso(
      PerfilJogador(
        apelido: 'Bruno',
        uf: 'PA',
        cidade: 'Ananindeua',
        consentiuLocal: true,
      ),
    ),
  ];

  @override
  Future<List<JogadorRanking>> consultarRanking({
    String? uf,
    String? cidade,
  }) async {
    consultas.add((uf: uf, cidade: cidade));
    return jogadores.where((jogador) {
      final perfil = jogador.perfil;
      return (uf == null || perfil.uf == uf) &&
          (cidade == null || perfil.cidade == cidade);
    }).toList();
  }
}

Future<void> _abrirRanking(WidgetTester tester, _ServicoFalso servico) async {
  await tester.pumpWidget(MaterialApp(home: TelaRanking(jogadores: servico)));
  await tester.pumpAndSettle();
}

Future<void> _tocarAba(WidgetTester tester, String titulo) async {
  await tester.tap(find.text(titulo));
  await tester.pumpAndSettle();
}

Future<void> _escolherPa(WidgetTester tester) async {
  await tester.tap(find.text('UF'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('PA').hitTestable(),
    180,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.tap(find.text('PA').hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Foto publicada em formato inválido exibe a inicial', (
    tester,
  ) async {
    final png = img.encodePng(img.Image(width: 1, height: 1));
    final servico = _ServicoFalso(
      jogadores: [
        _JogadorFalso(
          PerfilJogador(
            apelido: 'Alice',
            fotoB64: base64Encode(png),
            consentiuFoto: true,
          ),
        ),
      ],
    );
    await _abrirRanking(tester, servico);

    expect(find.text('Alice'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(CircleAvatar), matching: find.text('A')),
      findsOneWidget,
    );
    expect(find.byType(Image), findsNothing);
  });

  for (final modo in ['toque', 'deslize', 'retorno à aba']) {
    testWidgets('Escolher PA carrega a lista após abrir Por região por $modo', (
      tester,
    ) async {
      final servico = _ServicoFalso();
      await _abrirRanking(tester, servico);
      if (modo == 'deslize') {
        await tester.drag(find.byType(TabBarView), const Offset(-670, 0));
        await tester.pumpAndSettle();
      } else {
        await _tocarAba(tester, 'Por região');
        if (modo == 'retorno à aba') {
          await _tocarAba(tester, 'Geral');
          await _tocarAba(tester, 'Por região');
        }
      }

      await _escolherPa(tester);

      expect(servico.consultas.last, (uf: 'PA', cidade: null));
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bruno'), findsOneWidget);
      expect(
        find.text('Escolha uma UF para ver o ranking da região.'),
        findsNothing,
      );
    });
  }

  testWidgets('A cidade filtra a UF e o botão refaz a consulta da aba atual', (
    tester,
  ) async {
    final servico = _ServicoFalso();
    await _abrirRanking(tester, servico);
    final atualizar = find.byTooltip('Atualizar ranking');

    await tester.tap(atualizar);
    await tester.pumpAndSettle();
    expect(servico.consultas, [
      (uf: null, cidade: null),
      (uf: null, cidade: null),
    ]);

    await _tocarAba(tester, 'Por região');
    await _escolherPa(tester);
    await tester.enterText(find.byType(TextField), 'Belém');
    await tester.tap(find.byTooltip('Filtrar por cidade'));
    await tester.pumpAndSettle();

    expect(servico.consultas.last, (uf: 'PA', cidade: 'Belém'));
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bruno'), findsNothing);

    final antes = servico.consultas.length;
    await tester.tap(atualizar);
    await tester.pumpAndSettle();
    expect(servico.consultas.skip(antes), [(uf: 'PA', cidade: 'Belém')]);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bruno'), findsNothing);
  });

  testWidgets('Voltar da aba Geral mantém a UF e a lista carregada', (
    tester,
  ) async {
    final servico = _ServicoFalso();
    await _abrirRanking(tester, servico);
    await _tocarAba(tester, 'Por região');
    await _escolherPa(tester);
    final antes = servico.consultas.length;

    await _tocarAba(tester, 'Geral');
    await _tocarAba(tester, 'Por região');

    expect(find.text('PA'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
    expect(find.text('Alice'), findsOneWidget);
    expect(servico.consultas.length, antes);
  });
}
