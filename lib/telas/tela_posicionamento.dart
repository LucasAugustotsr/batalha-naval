import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../jogo/frota.dart';
import '../jogo/navio.dart';
import '../jogo/tabuleiro.dart';
import 'widgets/grade_tabuleiro.dart';

class TelaPosicionamento extends StatefulWidget {
  const TelaPosicionamento({
    super.key,
    this.rapida = false,
    this.random,
    required this.onPronto,
  });

  final bool rapida;
  final Random? random;
  final ValueChanged<Frota> onPronto;

  @override
  State<TelaPosicionamento> createState() => _TelaPosicionamentoState();
}

class _TelaPosicionamentoState extends State<TelaPosicionamento> {
  late final _random = widget.random ?? Random();
  late Tabuleiro _tabuleiro = _sortear();

  List<TipoNavio> get _composicao =>
      widget.rapida ? Frota.rapida : Frota.completa;

  Tabuleiro _sortear({Frota? diferenteDe}) => Tabuleiro(
    Frota.sortear(_random, composicao: _composicao, diferenteDe: diferenteDe),
    composicao: _composicao,
  );

  @override
  void didUpdateWidget(TelaPosicionamento oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rapida != widget.rapida) _tabuleiro = _sortear();
  }

  @override
  Widget build(BuildContext context) {
    final tela = MediaQuery.sizeOf(context);
    final ladoALado = tela.width >= 600 && tela.width > tela.height;
    final grade = GradeTabuleiro.doTabuleiro(_tabuleiro);
    final botoes = [
      OutlinedButton(
        onPressed: () => setState(() {
          _tabuleiro = _sortear(diferenteDe: _tabuleiro.frota);
        }),
        child: const Text('Sortear frota'),
      ),
      if (kDebugMode)
        OutlinedButton(
          onPressed: () => setState(() {
            _tabuleiro = Tabuleiro(
              Frota.frotaDemonstracao(widget.rapida),
              composicao: _composicao,
            );
          }),
          child: const Text('Frota de demonstração'),
        ),
      FilledButton(
        onPressed: () => widget.onPronto(_tabuleiro.frota),
        child: const Text('Pronto'),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Posicionar frota')),
      body: SafeArea(
        child: ladoALado
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, espaco) => Row(
                    spacing: 16,
                    children: [
                      Expanded(
                        child: Center(
                          child: AspectRatio(aspectRatio: 1, child: grade),
                        ),
                      ),
                      SizedBox(
                        width: min(320.0, espaco.maxWidth * 0.4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 8,
                          children: botoes,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    children: [grade, const SizedBox(height: 16), ...botoes],
                  ),
                ),
              ),
      ),
    );
  }
}
