import 'package:material_ui/material_ui.dart';

import '../../jogo/coordenada.dart';
import '../../jogo/tabuleiro.dart';

export '../../jogo/tabuleiro.dart' show EstadoCasa;

class GradeTabuleiro extends StatelessWidget {
  const GradeTabuleiro({
    super.key,
    required this.tamanho,
    required this.estadoDe,
    this.onToque,
  });

  GradeTabuleiro.doTabuleiro(
    Tabuleiro tabuleiro, {
    Key? key,
    ValueChanged<Coordenada>? onToque,
  }) : this(
         key: key,
         tamanho: tabuleiro.frota.tamanho,
         estadoDe: tabuleiro.estadoDe,
         onToque: onToque,
       );

  final int tamanho;
  final EstadoCasa Function(Coordenada) estadoDe;
  final ValueChanged<Coordenada>? onToque;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Column(
      children: [
        for (var linha = -1; linha < tamanho; linha++)
          Row(
            children: [
              for (var coluna = -1; coluna < tamanho; coluna++)
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: linha < 0 || coluna < 0
                        ? Center(
                            child: Text(
                              linha >= 0
                                  ? Coordenada.rotuloLinha(linha)
                                  : coluna >= 0
                                  ? Coordenada.rotuloColuna(coluna)
                                  : '',
                              style: tema.textTheme.labelMedium?.copyWith(
                                color: tema.colorScheme.onSurface,
                              ),
                            ),
                          )
                        : _Casa(
                            coordenada: Coordenada(linha, coluna),
                            estado: estadoDe(Coordenada(linha, coluna)),
                            onToque: onToque,
                          ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Casa extends StatefulWidget {
  const _Casa({
    required this.coordenada,
    required this.estado,
    required this.onToque,
  });

  final Coordenada coordenada;
  final EstadoCasa estado;
  final ValueChanged<Coordenada>? onToque;

  @override
  State<_Casa> createState() => _CasaState();
}

class _CasaState extends State<_Casa> {
  bool _animarMarca = false;

  @override
  void didUpdateWidget(covariant _Casa oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.estado == widget.estado) return;
    _animarMarca =
        oldWidget.estado == EstadoCasa.vazia &&
        switch (widget.estado) {
          EstadoCasa.agua || EstadoCasa.acerto || EstadoCasa.afundado => true,
          _ => false,
        };
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) _animarMarca = false;
    final cores = Theme.of(context).colorScheme;
    final (rotulo, fundo, icone, corIcone) = switch (widget.estado) {
      EstadoCasa.acerto => ('Acerto', cores.error, Icons.close, cores.onError),
      EstadoCasa.afundado => (
        'Afundado',
        cores.onSurface,
        Icons.close,
        cores.surface,
      ),
      EstadoCasa.agua => (
        'Água',
        cores.secondaryContainer,
        Icons.circle,
        cores.onSecondaryContainer,
      ),
      EstadoCasa.navio => ('Navio', cores.secondary, null, null),
      EstadoCasa.vazia => (
        'Sem tiro',
        cores.surfaceContainerHighest,
        null,
        null,
      ),
    };
    final toque = widget.onToque;
    final coordenada = widget.coordenada;
    final simbolo = icone == null
        ? null
        : Icon(icone, size: 14, color: corIcone);

    return Padding(
      padding: const EdgeInsets.all(1),
      child: Semantics(
        label: '${coordenada.rotulo}, $rotulo',
        button: toque != null,
        child: Material(
          color: _animarMarca ? cores.surfaceContainerHighest : fundo,
          child: InkWell(
            onTap: toque == null ? null : () => toque(coordenada),
            child: _animarMarca
                ? TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    onEnd: () => setState(() {
                      _animarMarca = false;
                    }),
                    builder: (context, progresso, child) => FadeTransition(
                      opacity: AlwaysStoppedAnimation(progresso),
                      child: ScaleTransition(
                        scale: AlwaysStoppedAnimation(0.6 + 0.4 * progresso),
                        child: child,
                      ),
                    ),
                    child: ColoredBox(
                      color: fundo,
                      child: Center(child: simbolo),
                    ),
                  )
                : simbolo,
          ),
        ),
      ),
    );
  }
}
