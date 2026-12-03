import 'package:material_ui/material_ui.dart';

import '../servicos/servico_crashlytics.dart';
import '../servicos/servico_jogadores.dart';
import 'tela_online.dart';
import 'tela_partida_cpu.dart';
import 'tela_perfil.dart';
import 'tela_posicionamento.dart';
import 'tela_ranking.dart';

class TelaInicio extends StatefulWidget {
  const TelaInicio({
    super.key,
    required this.construirDiagnostico,
    required this.jogadores,
    this.crashlytics = const ServicoCrashlytics(),
  });

  final WidgetBuilder construirDiagnostico;
  final ServicoJogadores jogadores;
  final ServicoCrashlytics crashlytics;

  @override
  State<TelaInicio> createState() => _TelaInicioState();
}

class _TelaInicioState extends State<TelaInicio> {
  bool _abrindoJogo = false;

  Future<bool?> _abrirPerfil(BuildContext context) => Navigator.of(context)
      .push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => TelaPerfil(jogadores: widget.jogadores),
        ),
      );

  Future<void> _jogar(
    BuildContext context,
    Future<void> Function(BuildContext) abrirJogo,
  ) async {
    if (_abrindoJogo) return;
    setState(() => _abrindoJogo = true);
    try {
      final perfil = await widget.jogadores.carregarPerfil();
      if (!context.mounted) return;
      if (perfil == null || perfil.apelido.trim().isEmpty) {
        final salvo = await _abrirPerfil(context);
        if (salvo != true || !context.mounted) return;
      }
      await abrirJogo(context);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir a partida.')),
      );
    } finally {
      if (mounted) setState(() => _abrindoJogo = false);
    }
  }

  Future<void> _jogarOnline(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => TelaOnline(
            jogadores: widget.jogadores,
            crashlytics: widget.crashlytics,
          ),
        ),
      );

  Future<void> _jogarContraCpu(BuildContext context) async {
    final rapida = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tipo de partida'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Partida normal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Partida rápida'),
          ),
        ],
      ),
    );
    if (rapida == null || !context.mounted) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => TelaPosicionamento(
          rapida: rapida,
          onPronto: (frota) =>
              Navigator.of(context).pushReplacement<void, void>(
                MaterialPageRoute<void>(
                  builder: (_) => TelaPartidaCpu(
                    frota: frota,
                    rapida: rapida,
                    jogadores: widget.jogadores,
                    crashlytics: widget.crashlytics,
                  ),
                ),
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: widget.construirDiagnostico),
          ),
          child: const Text('Batalha Naval'),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                for (final (rotulo, aoTocar) in [
                  ('Jogar online', () => _jogar(context, _jogarOnline)),
                  (
                    'Jogar contra a CPU',
                    () => _jogar(context, _jogarContraCpu),
                  ),
                  (
                    'Ranking',
                    () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            TelaRanking(jogadores: widget.jogadores),
                      ),
                    ),
                  ),
                  ('Perfil', () => _abrirPerfil(context)),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton(
                      onPressed: _abrindoJogo ? null : aoTocar,
                      child: Text(rotulo),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
