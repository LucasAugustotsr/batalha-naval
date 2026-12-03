import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../partida/partida.dart';
import '../partida/regras_sala.dart';
import '../servicos/servico_auth.dart';
import '../servicos/servico_crashlytics.dart';
import '../servicos/servico_jogadores.dart';
import '../servicos/servico_salas.dart';
import 'tela_sala_espera.dart';

class TelaOnline extends StatefulWidget {
  const TelaOnline({
    super.key,
    required this.jogadores,
    this.crashlytics = const ServicoCrashlytics(),
  });

  final ServicoJogadores jogadores;
  final ServicoCrashlytics crashlytics;

  @override
  State<TelaOnline> createState() => _TelaOnlineState();
}

class _TelaOnlineState extends State<TelaOnline> {
  final _codigo = TextEditingController();
  bool _rapida = false;
  bool _ocupada = false;
  String? _erroCodigo;

  Future<void> _abrirSala({required bool criar}) async {
    if (_ocupada) return;
    var codigo = _codigo.text.trim();
    if (!criar && !ServicoSalas.codigoValido(codigo)) {
      setState(
        () => _erroCodigo =
            'Digite um código de 6 caracteres (sem 0, O, 1 ou I).',
      );
      return;
    }

    setState(() {
      _ocupada = true;
      _erroCodigo = null;
    });
    try {
      final uid = const ServicoAuth().uidAtual;
      if (uid == null) {
        throw const FalhaPartida(
          'Sua sessão expirou. Reabra o app para entrar de novo.',
        );
      }
      final servico = ServicoSalas(uid: uid);
      if (criar) {
        codigo = await servico.criarSala(rapida: _rapida);
      } else {
        await servico.entrarSala(codigo);
      }
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => TelaSalaEspera(
            codigo: codigo,
            servico: servico,
            jogadores: widget.jogadores,
            crashlytics: widget.crashlytics,
          ),
        ),
      );
    } on RecusaSala catch (recusa) {
      if (mounted) setState(() => _erroCodigo = recusa.mensagem);
    } on FalhaPartida catch (falha) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(falha.mensagem)));
    } finally {
      if (mounted) setState(() => _ocupada = false);
    }
  }

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sala')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Partida rápida'),
                value: _rapida,
                onChanged: _ocupada
                    ? null
                    : (valor) => setState(() => _rapida = valor),
              ),
              FilledButton(
                onPressed: _ocupada ? null : () => _abrirSala(criar: true),
                child: const Text('Criar sala'),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _codigo,
                enabled: !_ocupada,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.go,
                autocorrect: false,
                maxLength: ServicoSalas.tamanhoCodigo,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  TextInputFormatter.withFunction(
                    (_, texto) =>
                        texto.copyWith(text: texto.text.toUpperCase()),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'Entrar com código',
                  errorText: _erroCodigo,
                  errorMaxLines: 2,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) {
                  if (_erroCodigo != null) setState(() => _erroCodigo = null);
                },
                onSubmitted: (_) => _abrirSala(criar: false),
              ),
              OutlinedButton(
                onPressed: _ocupada ? null : () => _abrirSala(criar: false),
                child: const Text('Entrar'),
              ),
              if (_ocupada)
                const LinearProgressIndicator(semanticsLabel: 'Abrindo sala'),
            ],
          ),
        ),
      ),
    ),
  );
}
