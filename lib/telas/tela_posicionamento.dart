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

class _TelaPosicionamentoState extends State<TelaPosicionamento> {
  late final _random = widget.random ?? Random();
  late Frota _frota = _sortear();
  TipoNavio? _selecionado;
  bool _horizontal = true;
  List<Coordenada> _casasInvalidas = const [];
  Timer? _timerDestaque;

  List<TipoNavio> get _composicao =>
      widget.rapida ? Frota.rapida : Frota.completa;

  List<TipoNavio> get _pendentes {
    final colocados = _frota.navios.map((navio) => navio.tipo).toSet();
    return _composicao.where((tipo) => !colocados.contains(tipo)).toList();
  }

  Frota _sortear({Frota? diferenteDe}) =>
      Frota.sortear(_random, composicao: _composicao, diferenteDe: diferenteDe);

  void _limparDestaque() {
    _timerDestaque?.cancel();
    _timerDestaque = null;
    _casasInvalidas = const [];
  }

  void _carregar(Frota frota) {
    _frota = frota;
    _selecionado = null;
    _horizontal = true;
    _limparDestaque();
  }

  void _tocarCasa(BuildContext context, Coordenada casa) {
    final colocado = _frota.navios
        .where((navio) => navio.casas.contains(casa))
        .firstOrNull;
    if (colocado != null) {
      setState(() {
        _frota = Frota(_frota.navios.where((navio) => navio != colocado));
        _limparDestaque();
      });
      return;
    }
    final tipo = _selecionado;
    if (tipo == null) return;

    final candidato = Navio(tipo, casa, _horizontal);
    if (!_frota.cabeNavio(candidato)) {
      _mostrarPosicaoInvalida(context, candidato);
      return;
    }
    setState(() {
      _frota = Frota([..._frota.navios, candidato]);
      _selecionado = null;
      _limparDestaque();
    });
  }

  void _mostrarPosicaoInvalida(BuildContext context, Navio candidato) {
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
        setState(_limparDestaque);
      });
    });
  }

  @override
  void didUpdateWidget(TelaPosicionamento oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rapida != widget.rapida) _carregar(_sortear());
  }

  @override
  void dispose() {
    _timerDestaque?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tela = MediaQuery.sizeOf(context);
    final ladoALado = tela.width >= 600 && tela.width > tela.height;
    final pendentes = _pendentes;
    final tabuleiro = Tabuleiro(
      _frota,
      composicao: _frota.navios.map((navio) => navio.tipo).toList(),
    );
    final corInvalida = Theme.of(context).colorScheme.error
        .withValues(alpha: 0.7);
    final grade = LayoutBuilder(
      builder: (context, espaco) {
        final lado = espaco.maxWidth / (_frota.tamanho + 1);
        return Stack(
          children: [
            GradeTabuleiro.doTabuleiro(
              tabuleiro,
              onToque: (casa) => _tocarCasa(context, casa),
            ),
            if (!MediaQuery.disableAnimationsOf(context))
              for (final casa in _casasInvalidas)
                Positioned(
                  left: (casa.coluna + 1) * lado + 1,
                  top: (casa.linha + 1) * lado + 1,
                  width: max(0.0, lado - 2),
                  height: max(0.0, lado - 2),
                  child: IgnorePointer(child: ColoredBox(color: corInvalida)),
                ),
          ],
        );
      },
    );
    final botoes = [
      if (pendentes.isNotEmpty)
        Wrap(
          spacing: 8,
          children: [
            for (final tipo in pendentes)
              ChoiceChip(
                label: Text('${tipo.nome} (${tipo.tamanho})'),
                selected: tipo == _selecionado,
                onSelected: (selecionado) => setState(() {
                  _selecionado = selecionado ? tipo : null;
                  _horizontal = true;
                  _limparDestaque();
                }),
              ),
          ],
        ),
      OutlinedButton(
        onPressed: _selecionado == null
            ? null
            : () => setState(() {
                _horizontal = !_horizontal;
                _limparDestaque();
              }),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const Text('Girar'),
            if (_selecionado != null)
              Text(_horizontal ? '(horizontal)' : '(vertical)'),
          ],
        ),
      ),
      OutlinedButton(
        onPressed: _frota.navios.isEmpty
            ? null
            : () => setState(() {
                _carregar(Frota(const []));
              }),
        child: const Text('Limpar tabuleiro'),
      ),
      OutlinedButton(
        onPressed: () => setState(() {
          _carregar(_sortear(diferenteDe: _frota));
        }),
        child: const Text('Sortear frota'),
      ),
      if (kDebugMode)
        OutlinedButton(
          onPressed: () => setState(() {
            _carregar(Frota.frotaDemonstracao(widget.rapida));
          }),
          child: const Text('Frota de demonstração'),
        ),
      FilledButton(
        onPressed: pendentes.isNotEmpty
            ? null
            : () {
                if (_pendentes.isEmpty) widget.onPronto(_frota);
              },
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
                  builder: (context, espaco) {
                    final larguraPainel = min(320.0, espaco.maxWidth * 0.4);
                    return Row(
                      spacing: 16,
                      children: [
                        Expanded(
                          child: Center(
                            child: AspectRatio(aspectRatio: 1, child: grade),
                          ),
                        ),
                        SizedBox(
                          width: larguraPainel,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: larguraPainel,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 8,
                                children: botoes,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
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
