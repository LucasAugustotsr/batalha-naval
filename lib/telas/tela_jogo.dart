import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../jogo/coordenada.dart';
import '../jogo/tabuleiro.dart';
import '../partida/partida.dart';
import '../tema.dart';
import 'widgets/grade_tabuleiro.dart';

class TelaJogo extends StatefulWidget {
  const TelaJogo({super.key, required this.partida});

  final Partida partida;

  @override
  State<TelaJogo> createState() => _TelaJogoState();
}

class _TelaJogoState extends State<TelaJogo> {
  Partida get partida => widget.partida;
  List<EstadoCasa>? _casasAdversariasAnteriores;

  @override
  void didUpdateWidget(covariant TelaJogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.partida != partida) _casasAdversariasAnteriores = null;
  }

  void _vibrarPorAcertoNovo() {
    if (kIsWeb) return;
    final tamanho = partida.tamanho;
    final estados = [
      for (var linha = 0; linha < tamanho; linha++)
        for (var coluna = 0; coluna < tamanho; coluna++)
          partida.estadoAdversarioDe(Coordenada(linha, coluna)),
    ];
    final anteriores = _casasAdversariasAnteriores;
    _casasAdversariasAnteriores = estados;
    if (anteriores == null || anteriores.length != estados.length) return;

    final acertou = estados.indexed.any(
      (casa) =>
          anteriores[casa.$1] == EstadoCasa.vazia &&
          (casa.$2 == EstadoCasa.acerto || casa.$2 == EstadoCasa.afundado),
    );
    if (!acertou) return;

    final partidaAtual = partida;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && partida == partidaAtual) {
        unawaited(HapticFeedback.lightImpact());
      }
    });
  }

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
      _vibrarPorAcertoNovo();
      final tema = Theme.of(context);
      final coresFaixa =
          tema.extension<CoresFaixaDeVez>() ?? const CoresFaixaDeVez();
      final semAnimacoes = MediaQuery.disableAnimationsOf(context);
      final (faixa, fundoFaixa) = partida.aguardandoResultado
          ? ('Aguardando resultado…', coresFaixa.aguardando)
          : partida.minhaVez
          ? ('Sua vez', coresFaixa.suaVez)
          : ('Vez do adversário', coresFaixa.vezAdversaria);
      final meusTiros = partida.meusTiros;
      final resultado = partida.ultimoResultado;
      final textoResultado = switch (resultado?.estado) {
        EstadoTiro.agua => 'Água',
        EstadoTiro.acerto => 'Acerto!',
        EstadoTiro.afundou => 'Afundou o ${resultado!.tipoNavio!.nome}!',
        null => null,
      };
      final tela = MediaQuery.sizeOf(context);
      final ladoALado = tela.width >= 600 && tela.width > tela.height;
      const espacoAteResultado = 12.0;
      final textoFaixa = Text(
        faixa,
        key: ValueKey(faixa),
        textAlign: TextAlign.center,
        style: tema.textTheme.titleMedium?.copyWith(
          color: coresFaixa.texto,
          fontWeight: FontWeight.bold,
        ),
      );
      final avisoDeVez = AnimatedContainer(
        key: ValueKey(semAnimacoes),
        duration: semAnimacoes
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        constraints: const BoxConstraints(minHeight: 56),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: fundoFaixa,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Semantics(
          liveRegion: true,
          child: semAnimacoes
              ? textoFaixa
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOut,
                  layoutBuilder: _mostrarSomenteAtual,
                  child: textoFaixa,
                ),
        ),
      );
      final textoDoTiro = textoResultado == null
          ? null
          : Text(
              textoResultado,
              key: ValueKey((
                textoResultado,
                meusTiros.tiros,
                partida.tirosAdversario.tiros,
              )),
              textAlign: TextAlign.center,
              style: tema.textTheme.titleLarge,
            );
      final resultadoVisivel = semAnimacoes && textoDoTiro == null
          ? null
          : Semantics(
              liveRegion: true,
              child: semAnimacoes
                  ? textoDoTiro
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      switchInCurve: Curves.easeOut,
                      layoutBuilder: _mostrarSomenteAtual,
                      transitionBuilder: _entradaResultado,
                      child: textoDoTiro,
                    ),
            );
      final tituloAdversario = Text(
        'Adversário',
        style: tema.textTheme.titleSmall,
      );
      final gradeAdversaria = GradeTabuleiro(
        key: ObjectKey(partida),
        tamanho: partida.tamanho,
        estadoDe: partida.estadoAdversarioDe,
        onToque: _aceitaTiro
            ? (casa) => unawaited(_atirar(context, casa))
            : null,
      );
      final gradePropria = switch (partida.meuTabuleiro) {
        final tabuleiro? => GradeTabuleiro.doTabuleiro(
          tabuleiro,
          key: ObjectKey(partida),
        ),
        null => null,
      };
      final tituloProprio = Text(
        'Minha frota',
        style: tema.textTheme.titleSmall,
      );

      return Scaffold(
        appBar: AppBar(
          title: const Text('Partida'),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: tema.appBarTheme.foregroundColor,
              ),
              onPressed: () => unawaited(_confirmarDesistencia(context)),
              child: const Text('Desistir'),
            ),
          ],
        ),
        body: SafeArea(
          child: ladoALado
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: LayoutBuilder(
                        builder: (context, espaco) {
                          const larguraPainel = 320.0;
                          const vao = 16.0;
                          const espacoEntreLinhas = 4.0;
                          const espacoAteGrades = 12.0;
                          final compacto = espaco.maxHeight < 500;
                          final alturaFaixa = compacto
                              ? 40.0
                              : max(
                                  56.0,
                                  _alturaDaLinha(context, textoFaixa.style) +
                                      16,
                                );
                          final alturaResultado = _alturaDaLinha(
                            context,
                            tema.textTheme.titleLarge,
                          );
                          final alturaPlacar = _alturaDaLinha(context, null);
                          final alturaTitulo = _alturaDaLinha(
                            context,
                            tema.textTheme.titleSmall,
                          );
                          final cabecalho = [
                            SizedBox(height: alturaFaixa, child: avisoDeVez),
                            const SizedBox(height: espacoAteResultado),
                            SizedBox(
                              height: alturaResultado,
                              child: Center(child: resultadoVisivel),
                            ),
                            const SizedBox(height: espacoEntreLinhas),
                            SizedBox(
                              height: alturaPlacar,
                              child: Center(
                                child: Text(
                                  'Tiros: ${meusTiros.tiros} · Acertos: ${meusTiros.acertos}',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ];
                          if (compacto) {
                            final lado = max(
                              0.0,
                              min(
                                espaco.maxWidth - vao - larguraPainel,
                                espaco.maxHeight - alturaTitulo,
                              ),
                            );
                            return SizedBox(
                              height: espaco.maxHeight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: vao,
                                children: [
                                  SizedBox(
                                    width: lado,
                                    child: Column(
                                      children: [
                                        SizedBox(
                                          height: alturaTitulo,
                                          child: Center(
                                            child: tituloAdversario,
                                          ),
                                        ),
                                        SizedBox.square(
                                          dimension: lado,
                                          child: gradeAdversaria,
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: larguraPainel,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        ...cabecalho,
                                        const SizedBox(height: espacoAteGrades),
                                        SizedBox(
                                          height: alturaTitulo,
                                          child: Center(child: tituloProprio),
                                        ),
                                        if (gradePropria != null)
                                          Expanded(
                                            child: Center(
                                              child: AspectRatio(
                                                aspectRatio: 1,
                                                child: gradePropria,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          final alturaCabecalho =
                              alturaFaixa +
                              alturaResultado +
                              alturaPlacar +
                              espacoAteResultado +
                              espacoEntreLinhas +
                              espacoAteGrades;
                          final lado = max(
                            0.0,
                            min(
                              espaco.maxWidth - vao - larguraPainel,
                              espaco.maxHeight - alturaCabecalho - alturaTitulo,
                            ),
                          );
                          final alturaGrades = alturaTitulo + lado;

                          return SizedBox(
                            width: lado + vao + larguraPainel,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ...cabecalho,
                                const SizedBox(height: espacoAteGrades),
                                SizedBox(
                                  height: alturaGrades,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    spacing: vao,
                                    children: [
                                      SizedBox(
                                        width: lado,
                                        child: Column(
                                          children: [
                                            SizedBox(
                                              height: alturaTitulo,
                                              child: Center(
                                                child: tituloAdversario,
                                              ),
                                            ),
                                            SizedBox.square(
                                              dimension: lado,
                                              child: gradeAdversaria,
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(
                                        width: larguraPainel,
                                        child: Column(
                                          children: [
                                            SizedBox(
                                              height: alturaTitulo,
                                              child: Center(
                                                child: tituloProprio,
                                              ),
                                            ),
                                            if (gradePropria != null)
                                              Expanded(
                                                child: Center(
                                                  child: SizedBox.square(
                                                    dimension: min(
                                                      lado,
                                                      larguraPainel,
                                                    ),
                                                    child: gradePropria,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      children: [
                        avisoDeVez,
                        if (textoDoTiro != null)
                          const SizedBox(height: espacoAteResultado),
                        ?resultadoVisivel,
                        const SizedBox(height: 8),
                        tituloAdversario,
                        gradeAdversaria,
                        if (gradePropria != null) ...[
                          const SizedBox(height: 12),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 220),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [tituloProprio, gradePropria],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
        ),
      );
    },
  );
}

double _alturaDaLinha(BuildContext context, TextStyle? estilo) {
  final medidor = TextPainter(
    text: TextSpan(
      text: ' ',
      style: DefaultTextStyle.of(context).style.merge(estilo),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  );
  final altura = medidor.preferredLineHeight.ceilToDouble();
  medidor.dispose();
  return altura;
}

Widget _mostrarSomenteAtual(Widget? atual, List<Widget> anteriores) =>
    atual ?? const SizedBox.shrink();

Widget _entradaResultado(Widget child, Animation<double> animation) =>
    FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween(begin: 0.94, end: 1.0).animate(animation),
        child: child,
      ),
    );
