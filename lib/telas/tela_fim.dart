import 'package:material_ui/material_ui.dart';

import '../partida/partida.dart';

class TelaFim extends StatelessWidget {
  const TelaFim({super.key, required this.partida});

  final Partida partida;

  @override
  Widget build(BuildContext context) {
    final venceu = partida.vencedor == partida.meuUid;
    final desistiu = partida.desistiu;
    final titulo = desistiu != null && desistiu != partida.meuUid
        ? 'O adversário desistiu'
        : venceu
        ? 'Vitória'
        : 'Derrota';

    return Scaffold(
      appBar: AppBar(title: const Text('Fim de partida')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                titulo,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              const Row(
                children: [
                  Expanded(flex: 2, child: Text('Jogador')),
                  Expanded(child: Text('Tiros', textAlign: TextAlign.center)),
                  Expanded(child: Text('Acertos', textAlign: TextAlign.center)),
                ],
              ),
              const Divider(),
              _linha('Você', partida.meusTiros),
              _linha('Adversário', partida.tirosAdversario),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((rota) => rota.isFirst),
                child: const Text('Voltar ao início'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linha(String jogador, EstatisticasTiros placar) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(flex: 2, child: Text(jogador)),
        Expanded(child: Text('${placar.tiros}', textAlign: TextAlign.center)),
        Expanded(child: Text('${placar.acertos}', textAlign: TextAlign.center)),
      ],
    ),
  );
}
