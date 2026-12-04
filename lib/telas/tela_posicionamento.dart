import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../jogo/coordenada.dart';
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

typedef _Peca = ({TipoNavio tipo, bool horizontal, Navio? colocado});
typedef _Previa = ({Navio navio, bool cabe});

class _TelaPosicionamentoState extends State<TelaPosicionamento> {
  late final _random = widget.random ?? Random();
  late Frota _frota = _sortear();
  final _chaveGrade = GlobalKey();
  final _orientacoesPendentes = <TipoNavio, bool>{};
  TipoNavio? _selecionado;
  _Peca? _arrastando;
  _Peca? _voltando;
  ({RenderBox forma, double lado})? _origemArrasto;
  OverlayEntry? _retorno;
  _Previa? _previa;
  List<Coordenada> _casasInvalidas = const [];
  Timer? _timerDestaque;

  List<TipoNavio> get _composicao =>
      widget.rapida ? Frota.rapida : Frota.completa;

  bool get _movendo => _arrastando != null || _voltando != null;

  List<TipoNavio> get _pendentes {
    final colocados = _frota.navios.map((navio) => navio.tipo).toSet();
    return _composicao.where((tipo) => !colocados.contains(tipo)).toList();
  }

  Frota _sortear({Frota? diferenteDe}) =>
      Frota.sortear(_random, composicao: _composicao, diferenteDe: diferenteDe);

  Frota _semNavio(TipoNavio tipo) => Frota(
    _frota.navios.where((navio) => navio.tipo != tipo),
    tamanho: _frota.tamanho,
  );

  void _limparDestaque() {
    _timerDestaque?.cancel();
    _timerDestaque = null;
    _casasInvalidas = const [];
  }

  void _removerRetorno() {
    _retorno?.remove();
    _retorno?.dispose();
    _retorno = null;
    _voltando = null;
  }

  void _carregar(Frota frota) {
    _frota = frota;
    _selecionado = null;
    _orientacoesPendentes.clear();
    _arrastando = null;
    _origemArrasto = null;
    _previa = null;
    _removerRetorno();
    _limparDestaque();
  }

  void _selecionar(TipoNavio tipo) {
    if (_movendo) return;
    setState(() {
      _selecionado = tipo;
      _limparDestaque();
    });
  }

  void _girar(TipoNavio tipo) {
    final colocado = _frota.navios
        .where((navio) => navio.tipo == tipo)
        .firstOrNull;
    if (colocado == null) {
      setState(() {
        _orientacoesPendentes[tipo] = !(_orientacoesPendentes[tipo] ?? true);
        _limparDestaque();
      });
      return;
    }
    final candidato = Navio(tipo, colocado.origem, !colocado.horizontal);
    if (!_semNavio(tipo).cabeNavio(candidato)) {
      _mostrarPosicaoInvalida(candidato);
      return;
    }
    setState(() {
      _frota = Frota([
        for (final navio in _frota.navios)
          navio == colocado ? candidato : navio,
      ], tamanho: _frota.tamanho);
      _limparDestaque();
    });
  }

  void _mostrarPosicaoInvalida(Navio candidato) {
    if (MediaQuery.disableAnimationsOf(context)) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Não cabe aqui')),
          snackBarAnimationStyle: AnimationStyle.noAnimation,
        );
      return;
    }

    setState(() {
      _limparDestaque();
      _casasInvalidas = candidato.casas
          .where((casa) => casa.dentroDe(_frota.tamanho))
          .toList();
      _timerDestaque = Timer(const Duration(milliseconds: 600), () {
        if (mounted) setState(_limparDestaque);
      });
    });
  }

  Offset _iniciarArrasto(
    _Peca peca,
    BuildContext contexto,
    Offset posicao,
    double lado,
    double ladoDaGrade,
  ) {
    final forma = contexto.findRenderObject()! as RenderBox;
    final ancora = forma.globalToLocal(posicao) * (ladoDaGrade / lado);
    setState(() {
      _arrastando = peca;
      _origemArrasto = (forma: forma, lado: lado);
      _selecionado = peca.tipo;
      _limparDestaque();
    });
    return ancora;
  }

  _Previa _calcularPrevia(DragTargetDetails<_Peca> detalhes, Frota livre) {
    final grade = _chaveGrade.currentContext!.findRenderObject()! as RenderBox;
    // O Flutter entrega o canto do desenho já descontado da âncora.
    final canto = grade.globalToLocal(detalhes.offset);
    final lado = grade.size.width / (_frota.tamanho + 1);
    final peca = detalhes.data;
    // Encaixa pelo centro da primeira casa e desconta a faixa dos rótulos.
    final origem = Coordenada(
      (canto.dy / lado).round() - 1,
      (canto.dx / lado).round() - 1,
    );
    final navio = Navio(peca.tipo, origem, peca.horizontal);
    return (navio: navio, cabe: livre.cabeNavio(navio));
  }

  void _atualizarPrevia(DragTargetDetails<_Peca> detalhes) {
    if (_arrastando != detalhes.data) return;
    final previa = _calcularPrevia(detalhes, _semNavio(detalhes.data.tipo));
    if (_previa?.navio.origem == previa.navio.origem &&
        _previa?.cabe == previa.cabe) {
      return;
    }
    setState(() => _previa = previa);
  }

  void _colocarNaGrade(DragTargetDetails<_Peca> detalhes) {
    if (_arrastando != detalhes.data) return;
    final livre = _semNavio(detalhes.data.tipo);
    final previa = _calcularPrevia(detalhes, livre);
    if (!previa.cabe) return;
    setState(() {
      _frota = Frota([...livre.navios, previa.navio], tamanho: livre.tamanho);
      _orientacoesPendentes.remove(detalhes.data.tipo);
      _encerrarArrasto();
    });
  }

  void _devolverAoQuadro(DragTargetDetails<_Peca> detalhes) {
    final peca = detalhes.data;
    if (_arrastando != peca || peca.colocado == null) return;
    setState(() {
      _frota = _semNavio(peca.tipo);
      _orientacoesPendentes[peca.tipo] = peca.horizontal;
      _encerrarArrasto();
    });
  }

  void _encerrarArrasto() {
    _arrastando = null;
    _origemArrasto = null;
    _previa = null;
  }

  void _encerrarArrastoDaPeca(_Peca peca) {
    if (mounted && _arrastando == peca) setState(_encerrarArrasto);
  }

  void _finalizarArrasto(_Peca peca, Offset canto, double ladoDaGrade) {
    if (!mounted || _arrastando != peca) return;
    final origem = _origemArrasto;
    setState(_encerrarArrasto);
    if (MediaQuery.disableAnimationsOf(context) ||
        origem == null ||
        !origem.forma.attached) {
      return;
    }

    final overlay = Overlay.of(context);
    final area = overlay.context.findRenderObject()! as RenderBox;
    final destino = origem.forma.localToGlobal(Offset.zero, ancestor: area);
    final deslocamento = area.globalToLocal(canto) - destino;
    final escala = origem.lado / ladoDaGrade;
    final desenho = _DesenhoNavio(
      peca: peca,
      lado: ladoDaGrade,
      cor: Theme.of(context).colorScheme.secondary,
    );
    setState(() {
      _voltando = peca;
      _retorno = OverlayEntry(
        builder: (context) => Positioned(
          left: destino.dx,
          top: destino.dy,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                onEnd: () {
                  if (mounted) setState(_removerRetorno);
                },
                builder: (context, progresso, child) => Transform.translate(
                  offset: deslocamento * (1 - progresso),
                  child: Transform.scale(
                    alignment: Alignment.topLeft,
                    scale: 1 + (escala - 1) * progresso,
                    child: child,
                  ),
                ),
                child: desenho,
              ),
            ),
          ),
        ),
      );
    });
    overlay.insert(_retorno!);
  }

  @override
  void didUpdateWidget(TelaPosicionamento oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rapida != widget.rapida) _carregar(_sortear());
  }

  @override
  void dispose() {
    _timerDestaque?.cancel();
    _removerRetorno();
    super.dispose();
  }

  Widget _forma(_Peca peca, double lado, double ladoDaGrade) {
    final cores = Theme.of(context).colorScheme;
    final selecionada = peca.tipo == _selecionado;
    final oculta = peca == (_arrastando ?? _voltando);
    final rotulo = '${peca.tipo.nome} (${peca.tipo.tamanho})';
    return Draggable<_Peca>(
      key: ValueKey(peca.tipo),
      data: peca,
      maxSimultaneousDrags: _movendo ? 0 : 1,
      dragAnchorStrategy: (_, contexto, posicao) =>
          _iniciarArrasto(peca, contexto, posicao, lado, ladoDaGrade),
      onDragEnd: (detalhes) =>
          _finalizarArrasto(peca, detalhes.offset, ladoDaGrade),
      onDragCompleted: () => _encerrarArrastoDaPeca(peca),
      onDraggableCanceled: (_, _) => _encerrarArrastoDaPeca(peca),
      feedback: _DesenhoNavio(
        peca: peca,
        lado: ladoDaGrade,
        cor: cores.secondary.withValues(alpha: 0.45),
        borda: cores.primary,
      ),
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: Opacity(
          opacity: oculta ? 0 : 1,
          child: Semantics(
            button: true,
            selected: selecionada,
            label: rotulo,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _selecionar(peca.tipo),
              child: _DesenhoNavio(
                peca: peca,
                lado: lado,
                cor: cores.secondary,
                borda: selecionada ? cores.primary : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _grade(double tamanho) {
    final lado = tamanho / (_frota.tamanho + 1);
    final cores = Theme.of(context).colorScheme;
    final navios = _frota.navios;
    final tabuleiro = Tabuleiro(
      _frota,
      composicao: navios.map((navio) => navio.tipo).toList(),
    );
    final casasOcultas = (_arrastando ?? _voltando)?.colocado?.casas.toSet();
    final previa = _previa;
    final casasDestacadas =
        previa?.navio.casas.where((casa) => casa.dentroDe(_frota.tamanho)) ??
        _casasInvalidas;
    final corDestaque = previa?.cabe == true
        ? const Color(0xFF607A70)
        : cores.error.withValues(alpha: 0.7);

    return SizedBox.square(
      dimension: tamanho,
      child: DragTarget<_Peca>(
        onMove: _atualizarPrevia,
        onLeave: (_) {
          if (_previa != null) setState(() => _previa = null);
        },
        onAcceptWithDetails: _colocarNaGrade,
        builder: (context, _, _) => Stack(
          key: _chaveGrade,
          fit: StackFit.expand,
          children: [
            GradeTabuleiro(
              tamanho: _frota.tamanho,
              estadoDe: (casa) => casasOcultas?.contains(casa) == true
                  ? EstadoCasa.vazia
                  : tabuleiro.estadoDe(casa),
            ),
            for (final navio in navios)
              Positioned(
                key: ValueKey(navio.tipo),
                left: (navio.origem.coluna + 1) * lado,
                top: (navio.origem.linha + 1) * lado,
                child: _forma(
                  (
                    tipo: navio.tipo,
                    horizontal: navio.horizontal,
                    colocado: navio,
                  ),
                  lado,
                  lado,
                ),
              ),
            for (final casa in casasDestacadas)
              Positioned(
                left: (casa.coluna + 1) * lado + 1,
                top: (casa.linha + 1) * lado + 1,
                width: max(0.0, lado - 2),
                height: max(0.0, lado - 2),
                child: IgnorePointer(child: ColoredBox(color: corDestaque)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _quadro(List<TipoNavio> pendentes, double ladoDaGrade) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    return DragTarget<_Peca>(
      onWillAcceptWithDetails: (detalhes) => detalhes.data.colocado != null,
      onAcceptWithDetails: _devolverAoQuadro,
      builder: (context, aceitos, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: cores.surfaceContainerLow,
          border: Border.all(
            color: aceitos.isEmpty ? cores.outlineVariant : cores.primary,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: LayoutBuilder(
            builder: (context, espaco) {
              final lado = min(
                ladoDaGrade,
                espaco.maxWidth / TipoNavio.encouracado.tamanho,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Text('Navios', style: tema.textTheme.titleSmall),
                  if (pendentes.isNotEmpty)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tipo in pendentes)
                          Column(
                            key: ValueKey(tipo),
                            mainAxisSize: MainAxisSize.min,
                            spacing: 4,
                            children: [
                              _forma(
                                (
                                  tipo: tipo,
                                  horizontal:
                                      _orientacoesPendentes[tipo] ?? true,
                                  colocado: null,
                                ),
                                lado,
                                ladoDaGrade,
                              ),
                              ExcludeSemantics(
                                child: GestureDetector(
                                  onTap: () => _selecionar(tipo),
                                  child: Text(
                                    '${tipo.nome} (${tipo.tamanho})',
                                    textAlign: TextAlign.center,
                                    style: tema.textTheme.labelMedium,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _botoes(bool frotaCompleta) {
    final selecionado = _selecionado;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _movendo || selecionado == null
                    ? null
                    : () => _girar(selecionado),
                child: const Text('Girar'),
              ),
            ),
            Expanded(
              child: OutlinedButton(
                onPressed: _movendo || _frota.navios.isEmpty
                    ? null
                    : () => setState(() => _carregar(Frota(const []))),
                child: const Text(
                  'Limpar tabuleiro',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _movendo
                    ? null
                    : () => setState(() {
                        _carregar(_sortear(diferenteDe: _frota));
                      }),
                child: const Text('Sortear frota', textAlign: TextAlign.center),
              ),
            ),
            if (kDebugMode)
              Expanded(
                child: OutlinedButton(
                  onPressed: _movendo
                      ? null
                      : () => setState(() {
                          _carregar(Frota.frotaDemonstracao(widget.rapida));
                        }),
                  child: const Text(
                    'Frota de demonstração',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
        FilledButton(
          onPressed: _movendo || !frotaCompleta
              ? null
              : () {
                  if (!_movendo && _pendentes.isEmpty) widget.onPronto(_frota);
                },
          child: const Text('Pronto'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tela = MediaQuery.sizeOf(context);
    final ladoALado = tela.width >= 600 && tela.width > tela.height;
    final pendentes = _pendentes;
    return Scaffold(
      appBar: AppBar(title: const Text('Posicionar frota')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: LayoutBuilder(
            builder: (context, espaco) {
              const larguraPainel = 320.0;
              const vao = 24.0;
              final lado = ladoALado
                  ? max(
                      0.0,
                      min(
                        espaco.maxHeight,
                        espaco.maxWidth - vao - larguraPainel,
                      ),
                    )
                  : min(espaco.maxWidth, 560.0);
              final quadro = _quadro(pendentes, lado / (_frota.tamanho + 1));
              final grade = _grade(lado);
              final botoes = _botoes(pendentes.isEmpty);
              return Center(
                child: ladoALado
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: vao,
                        children: [
                          grade,
                          SizedBox(
                            width: larguraPainel,
                            height: lado,
                            child: Center(
                              child: SingleChildScrollView(
                                child: Column(
                                  spacing: 12,
                                  children: [quadro, botoes],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        child: SizedBox(
                          width: lado,
                          child: Column(
                            spacing: 12,
                            children: [quadro, grade, botoes],
                          ),
                        ),
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DesenhoNavio extends StatelessWidget {
  const _DesenhoNavio({
    required this.peca,
    required this.lado,
    required this.cor,
    this.borda,
  });

  final _Peca peca;
  final double lado;
  final Color cor;
  final Color? borda;

  @override
  Widget build(BuildContext context) {
    final destaque = borda;
    return Container(
      foregroundDecoration: destaque == null
          ? null
          : BoxDecoration(
              border: Border.all(color: destaque, width: 2),
              borderRadius: BorderRadius.circular(3),
            ),
      child: Flex(
        direction: peca.horizontal ? Axis.horizontal : Axis.vertical,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var trecho = 0; trecho < peca.tipo.tamanho; trecho++)
            SizedBox.square(
              dimension: lado,
              child: Padding(
                padding: const EdgeInsets.all(1),
                child: ColoredBox(color: cor),
              ),
            ),
        ],
      ),
    );
  }
}
