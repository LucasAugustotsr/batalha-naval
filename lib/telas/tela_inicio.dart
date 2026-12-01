import 'package:material_ui/material_ui.dart';

import '../servicos/servico_crashlytics.dart';
import 'tela_online.dart';
import 'tela_partida_cpu.dart';
import 'tela_posicionamento.dart';

class TelaInicio extends StatelessWidget {
  const TelaInicio({
    super.key,
    required this.construirDiagnostico,
    this.crashlytics = const ServicoCrashlytics(),
  });

  final WidgetBuilder construirDiagnostico;
  final ServicoCrashlytics crashlytics;

  Future<void> _jogarContraCpu(BuildContext context) async {
    final rapida = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Qual tipo de partida?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Normal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Rápida'),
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
                    crashlytics: crashlytics,
                  ),
                ),
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    void mostrarEmBreve() =>
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Em breve')));

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: () => Navigator.of(
            context,
          ).push<void>(MaterialPageRoute<void>(builder: construirDiagnostico)),
          child: const Text('Batalha Naval'),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              for (final (rotulo, aoTocar) in [
                (
                  'Jogar online',
                  () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(builder: (_) => const TelaOnline()),
                  ),
                ),
                ('Jogar contra a CPU', () => _jogarContraCpu(context)),
                ('Ranking', mostrarEmBreve),
                ('Perfil', mostrarEmBreve),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(onPressed: aoTocar, child: Text(rotulo)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
