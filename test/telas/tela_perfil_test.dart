import 'dart:async';

import 'package:batalha_naval/servicos/servico_jogadores.dart';
import 'package:batalha_naval/telas/tela_perfil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

class _JogadoresFalso extends ServicoJogadores {
  _JogadoresFalso() : super(uid: 'uid-teste');

  PerfilJogador? salvo;
  Future<void>? gravacao;

  @override
  Future<PerfilJogador?> carregarPerfil() async => null;

  @override
  Future<void> salvarPerfil(PerfilJogador perfil) async {
    salvo = perfil;
    await gravacao;
  }
}

void main() {
  late _JogadoresFalso jogadores;

  Future<void> abrirPerfil(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    jogadores = _JogadoresFalso();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => TelaPerfil(
                    jogadores: jogadores,
                    escolherFoto: (_) async =>
                        img.encodePng(img.Image(width: 2, height: 2)),
                  ),
                ),
              ),
              child: const Text('Abrir perfil'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir perfil'));
    await tester.pumpAndSettle();
  }

  testWidgets('Apelido com menos de três caracteres não é salvo', (
    tester,
  ) async {
    await abrirPerfil(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Lu');
    await tester.tap(find.text('Salvar perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Use de 3 a 16 caracteres.'), findsOneWidget);
    expect(jogadores.salvo, isNull);
  });

  testWidgets('Sem consentimento, foto, UF e cidade são salvas como nulas', (
    tester,
  ) async {
    await abrirPerfil(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Lucas');
    await tester.tap(find.text('UF'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PA').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Belém');
    await tester.tap(find.text('Galeria'));
    await tester.pumpAndSettle();
    expect(find.text('Remover foto'), findsOneWidget);
    expect(find.text('PA'), findsOneWidget);
    expect(find.text('Belém'), findsOneWidget);

    await tester.tap(find.text('Salvar perfil'));
    await tester.pumpAndSettle();

    final salvo = jogadores.salvo!;
    expect(salvo.apelido, 'Lucas');
    expect(salvo.consentiuFoto, isFalse);
    expect(salvo.consentiuLocal, isFalse);
    expect(salvo.fotoB64, isNull);
    expect(salvo.uf, isNull);
    expect(salvo.cidade, isNull);
  });

  testWidgets('Salvar ao sair do Perfil não fecha a rota anterior', (
    tester,
  ) async {
    await abrirPerfil(tester);
    final gravacao = Completer<void>();
    jogadores.gravacao = gravacao.future;
    await tester.enterText(find.byType(TextFormField).first, 'Lucas');
    await tester.tap(find.text('Salvar perfil'));
    await tester.pump();
    await tester.pageBack();
    await tester.pump();

    gravacao.complete();
    await tester.pumpAndSettle();

    expect(find.text('Abrir perfil'), findsOneWidget);
  });
}
