import 'package:material_ui/material_ui.dart';

import 'tela_online.dart';
import 'tela_posicionamento.dart';

class TelaInicio extends StatelessWidget {
  const TelaInicio({
    super.key,
    required this.construirDiagnostico,
    this.construirPosicionamento = _posicionamentoPadrao,
  });

  final WidgetBuilder construirDiagnostico;
  final WidgetBuilder construirPosicionamento;

  static Widget _posicionamentoPadrao(BuildContext context) =>
      TelaPosicionamento(onPronto: (_) => Navigator.of(context).pop());

  static Widget _online(BuildContext context) => const TelaOnline();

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
              for (final (rotulo, construirTela) in [
                ('Jogar online', _online),
                ('Jogar contra a CPU', construirPosicionamento),
                ('Ranking', null),
                ('Perfil', null),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    onPressed: () {
                      if (construirTela != null) {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(builder: construirTela),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Em breve')),
                        );
                      }
                    },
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
