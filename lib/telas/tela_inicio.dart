import 'package:material_ui/material_ui.dart';

class TelaInicio extends StatelessWidget {
  const TelaInicio({super.key, required this.construirDiagnostico});

  final WidgetBuilder construirDiagnostico;

  @override
  Widget build(BuildContext context) {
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
              for (final rotulo in [
                'Jogar online',
                'Jogar contra a CPU',
                'Ranking',
                'Perfil',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    onPressed: () => ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('Em breve'))),
                    child: Text(rotulo),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
