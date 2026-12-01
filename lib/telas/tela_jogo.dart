import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../jogo/coordenada.dart';
import '../jogo/tabuleiro.dart';
import '../partida/partida.dart';
import 'widgets/grade_tabuleiro.dart';

class TelaJogo extends StatelessWidget {
  const TelaJogo({super.key, required this.partida});

  final Partida partida;

  bool get _aceitaTiro =>
      partida.minhaVez && !partida.aguardandoResultado && !partida.terminou;

  Future<void> _atirar(BuildContext context, Coordenada casa) async {
    if (!_aceitaTiro || partida.estadoAdversarioDe(casa) != EstadoCasa.vazia) {
      return;
    }
    try {
      await partida.atirar(casa);
    } on FalhaPartida catch (falha) {
      if (context.mounted) _mostrarErro(context, falha);
    }
  }

  Future<void> _confirmarDesistencia(BuildContext context) async {
    final desistir = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desistir da partida?'),
        content: const Text('O adversário vence se você desistir.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuar jogando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Desistir'),
          ),
        ],
      ),
    );
    if (desistir != true || !context.mounted || partida.terminou) return;
    try {
      await partida.desistir();
    } on FalhaPartida catch (falha) {
      if (context.mounted) _mostrarErro(context, falha);
    }
  }

  void _mostrarErro(BuildContext context, FalhaPartida falha) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(falha.mensagem)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partida,
    builder: (context, _) {
      final tema = Theme.of(context);
      final faixa = partida.aguardandoResultado
          ? 'Aguardando resultado…'
          : partida.minhaVez
          ? 'Sua vez'
          : 'Vez do adversário';
      final resultado = partida.ultimoResultado;
      final textoResultado = switch (resultado?.estado) {
        EstadoTiro.agua => 'Água',
        EstadoTiro.acerto => 'Acerto!',
        EstadoTiro.afundou => 'Afundou o ${resultado!.tipoNavio!.nome}!',
        null => null,
      };

      return Scaffold(
        appBar: AppBar(
          title: const Text('Partida'),
          actions: [
            TextButton(
              onPressed: () => unawaited(_confirmarDesistencia(context)),
              child: const Text('Desistir'),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                ColoredBox(
                  color: tema.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(faixa, textAlign: TextAlign.center),
                    ),
                  ),
                ),
                if (textoResultado != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(textoResultado, textAlign: TextAlign.center),
                  ),
                const SizedBox(height: 8),
                Text('Adversário', style: tema.textTheme.titleSmall),
                GradeTabuleiro(
                  tamanho: partida.tamanho,
                  estadoDe: partida.estadoAdversarioDe,
                  onToque: _aceitaTiro
                      ? (casa) => unawaited(_atirar(context, casa))
                      : null,
                ),
                if (partida.meuTabuleiro case final tabuleiro?) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Minha frota', style: tema.textTheme.titleSmall),
                          GradeTabuleiro.doTabuleiro(tabuleiro),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
