import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../jogo/frota.dart';
import '../partida/partida.dart';
import '../partida/partida_online.dart';
import '../partida/regras_sala.dart';
import '../servicos/servico_crashlytics.dart';
import '../servicos/servico_jogadores.dart';
import '../servicos/servico_salas.dart';
import 'tela_fim.dart';
import 'tela_jogo.dart';
import 'tela_posicionamento.dart';

class TelaSalaEspera extends StatefulWidget {
  const TelaSalaEspera({
    super.key,
    required this.codigo,
    required this.servico,
    required this.jogadores,
    this.crashlytics = const ServicoCrashlytics(),
  });

  final String codigo;
  final ServicoSalas servico;
  final ServicoJogadores jogadores;
  final ServicoCrashlytics crashlytics;

  @override
  State<TelaSalaEspera> createState() => _TelaSalaEsperaState();
}

class _TelaSalaEsperaState extends State<TelaSalaEspera> {
  late final _partida = PartidaOnline(
    codigo: widget.codigo,
    servico: widget.servico,
    crashlytics: widget.crashlytics,
  );
  bool _enviandoFrota = false;
  bool _frotaEnviada = false;

  Future<void> _copiarCodigo() async {
    var mensagem = 'Código copiado';
    try {
      await Clipboard.setData(ClipboardData(text: widget.codigo));
    } on PlatformException {
      mensagem = 'Não foi possível copiar o código.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _registrarResultado() {
    final placar = _partida.meusTiros;
    return widget.jogadores.registrarResultadoOnline(
      widget.codigo,
      _partida.vencedor == _partida.meuUid,
      placar.tiros,
      placar.acertos,
    );
  }

  Future<void> _enviarFrota(Frota frota) async {
    if (_enviandoFrota || _frotaEnviada || _partida.pronto) return;
    setState(() => _enviandoFrota = true);
    try {
      await widget.servico.enviarFrota(widget.codigo, frota);
      if (mounted) setState(() => _frotaEnviada = true);
    } on FalhaPartida catch (falha) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(falha.mensagem)));
      }
    } on RecusaSala catch (recusa) {
      if (recusa != RecusaSala.faseInvalida && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(recusa.mensagem)));
      }
    } finally {
      if (mounted) setState(() => _enviandoFrota = false);
    }
  }

  @override
  void dispose() {
    _partida.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _partida,
    builder: (context, _) {
      if (_partida.terminou) {
        return TelaFim(
          partida: _partida,
          registrarResultado: _registrarResultado,
          crashlytics: widget.crashlytics,
        );
      }
      if (_partida.erro case final erro?) {
        return _sala(context, [
          Text(erro, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _partida.tentarDeNovo,
            child: const Text('Tentar de novo'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context).popUntil((rota) => rota.isFirst),
            child: const Text('Voltar ao início'),
          ),
        ]);
      }
      switch (_partida.status) {
        case StatusSala.aguardando:
          return _sala(context, [
            SelectableText(
              widget.codigo,
              semanticsLabel: 'Código da sala: ${widget.codigo}',
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _copiarCodigo,
              icon: const Icon(Icons.copy),
              label: const Text('Copiar código'),
            ),
            const SizedBox(height: 16),
            const Text('Aguardando adversário…'),
          ]);
        case StatusSala.posicionando:
          if (_partida.pronto || _frotaEnviada) {
            return _sala(context, [
              const Text('Adversário posicionando a frota…'),
            ]);
          }
          return Stack(
            children: [
              AbsorbPointer(
                absorbing: _enviandoFrota,
                child: TelaPosicionamento(
                  rapida: _partida.rapida,
                  onPronto: _enviarFrota,
                ),
              ),
              if (_enviandoFrota)
                const SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: LinearProgressIndicator(
                      semanticsLabel: 'Enviando frota',
                    ),
                  ),
                ),
            ],
          );
        case StatusSala.jogando when _partida.meuTabuleiro != null:
          return TelaJogo(partida: _partida);
        default:
          return _sala(context, [
            const CircularProgressIndicator(
              semanticsLabel: 'Carregando partida',
            ),
          ]);
      }
    },
  );

  Widget _sala(BuildContext context, List<Widget> conteudo) => Scaffold(
    appBar: AppBar(title: const Text('Sala')),
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: conteudo),
        ),
      ),
    ),
  );
}
