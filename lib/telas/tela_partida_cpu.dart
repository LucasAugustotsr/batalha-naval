import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../jogo/frota.dart';
import '../partida/partida_cpu.dart';
import '../servicos/servico_crashlytics.dart';
import '../servicos/servico_jogadores.dart';
import 'tela_fim.dart';
import 'tela_jogo.dart';

class TelaPartidaCpu extends StatefulWidget {
  const TelaPartidaCpu({
    super.key,
    required this.frota,
    required this.rapida,
    required this.jogadores,
    this.crashlytics = const ServicoCrashlytics(),
  });

  final Frota frota;
  final bool rapida;
  final ServicoJogadores jogadores;
  final ServicoCrashlytics crashlytics;

  @override
  State<TelaPartidaCpu> createState() => _TelaPartidaCpuState();
}

class _TelaPartidaCpuState extends State<TelaPartidaCpu> {
  late final PartidaCpu _partida;
  bool _terminou = false;

  @override
  void initState() {
    super.initState();
    _partida = PartidaCpu(frota: widget.frota, rapida: widget.rapida);
    _partida.addListener(_verificarFim);
    unawaited(widget.crashlytics.definirChave('modo', 'cpu'));
  }

  void _verificarFim() {
    if (_partida.terminou) setState(() => _terminou = true);
  }

  @override
  void dispose() {
    _partida.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _terminou
      ? TelaFim(
          partida: _partida,
          registrarResultado: () => widget.jogadores.registrarResultadoCpu(
            _partida.vencedor == _partida.meuUid,
          ),
          crashlytics: widget.crashlytics,
        )
      : TelaJogo(partida: _partida);
}
