import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../partida/partida.dart';
import '../servicos/servico_crashlytics.dart';

enum _EstadoRegistro { gravando, gravado, erro }

class TelaFim extends StatefulWidget {
  const TelaFim({
    super.key,
    required this.partida,
    required this.registrarResultado,
    this.crashlytics = const ServicoCrashlytics(),
  });

  final Partida partida;
  final Future<void> Function() registrarResultado;
  final ServicoCrashlytics crashlytics;

  @override
  State<TelaFim> createState() => _TelaFimState();
}

class _TelaFimState extends State<TelaFim> {
  _EstadoRegistro _estado = _EstadoRegistro.gravando;

  @override
  void initState() {
    super.initState();
    unawaited(_gravar());
  }

  Future<void> _gravar() async {
    final crashlytics = widget.crashlytics;
    try {
      await widget.registrarResultado();
      if (mounted) setState(() => _estado = _EstadoRegistro.gravado);
    } catch (erro, stack) {
      if (mounted) setState(() => _estado = _EstadoRegistro.erro);
      if (erro is FirebaseException) {
        unawaited(_registrarFalha(crashlytics, erro.code, stack));
      }
    }
  }

  Future<void> _registrarFalha(
    ServicoCrashlytics crashlytics,
    String codigo,
    StackTrace stack,
  ) async {
    try {
      await crashlytics.registrarNaoFatal(
        StateError('Falha do Firestore ($codigo).'),
        stack,
        'registrar_resultado',
      );
    } catch (_) {
      // O jogador ainda pode tentar gravar o resultado.
    }
  }

  void _tentarDeNovo() {
    if (_estado != _EstadoRegistro.erro) return;
    setState(() => _estado = _EstadoRegistro.gravando);
    unawaited(_gravar());
  }

  @override
  Widget build(BuildContext context) {
    final partida = widget.partida;
    final venceu = partida.vencedor == partida.meuUid;
    final desistiu = partida.desistiu;
    final titulo = desistiu != null && desistiu != partida.meuUid
        ? 'O adversário desistiu'
        : venceu
        ? 'Vitória'
        : 'Derrota';

    return Scaffold(
      appBar: AppBar(title: const Text('Fim de partida')),
      body: SafeArea(
        child: Center(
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
                    Expanded(
                      child: Text('Acertos', textAlign: TextAlign.center),
                    ),
                  ],
                ),
                const Divider(),
                _linha('Você', partida.meusTiros),
                _linha('Adversário', partida.tirosAdversario),
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: true,
                  child: Text(switch (_estado) {
                    _EstadoRegistro.gravando => 'Atualizando ranking…',
                    _EstadoRegistro.gravado => 'Ranking atualizado',
                    _EstadoRegistro.erro =>
                      'Não foi possível atualizar o ranking.',
                  }, textAlign: TextAlign.center),
                ),
                if (_estado == _EstadoRegistro.erro)
                  TextButton(
                    onPressed: _tentarDeNovo,
                    child: const Text('Tentar de novo'),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).popUntil((rota) => rota.isFirst),
                  child: const Text('Voltar ao início'),
                ),
              ],
            ),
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
