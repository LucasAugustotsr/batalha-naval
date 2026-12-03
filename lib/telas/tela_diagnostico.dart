import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../servicos/servico_crashlytics.dart';

class TelaDiagnostico extends StatefulWidget {
  const TelaDiagnostico({
    super.key,
    required this.uid,
    required this.crashlytics,
    this.carregarInfo = PackageInfo.fromPlatform,
  });

  final String uid;
  final ServicoCrashlytics crashlytics;
  final Future<PackageInfo> Function() carregarInfo;

  @override
  State<TelaDiagnostico> createState() => _TelaDiagnosticoState();
}

class _TelaDiagnosticoState extends State<TelaDiagnostico> {
  late final Future<PackageInfo> _info;
  bool _registrando = false;

  @override
  void initState() {
    super.initState();
    _info = widget.carregarInfo();
  }

  Future<void> _registrarErroDeTeste() async {
    const motivo = 'teste_apresentacao';
    setState(() => _registrando = true);
    var mensagem = 'Erro não fatal registrado.';

    try {
      try {
        throw StateError('Erro não fatal de teste da apresentação');
      } catch (erro, stack) {
        await widget.crashlytics.definirChave('motivo', motivo);
        await widget.crashlytics.registrarNaoFatal(erro, stack, motivo);
      }
    } catch (_) {
      mensagem = 'Não foi possível registrar o erro de teste.';
    }

    if (!mounted) return;
    setState(() => _registrando = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _confirmarCrash() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forçar crash de teste?'),
        content: const Text(
          'O app vai fechar. Abra-o novamente para enviar o relatório.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Forçar crash'),
          ),
        ],
      ),
    );
    if (mounted && confirmou == true) widget.crashlytics.forcarCrash();
  }

  @override
  Widget build(BuildContext context) {
    const modo = kReleaseMode
        ? 'release'
        : (kProfileMode ? 'profile' : 'debug');
    final plataforma = kIsWeb
        ? 'Web'
        : defaultTargetPlatform == TargetPlatform.android
        ? 'Android'
        : defaultTargetPlatform.name;

    return Scaffold(
      appBar: AppBar(title: const Text('Diagnóstico')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              title: const Text('UID'),
              subtitle: SelectableText(widget.uid),
            ),
            FutureBuilder<PackageInfo>(
              future: _info,
              builder: (context, snapshot) {
                final info = snapshot.data;
                final versao = info != null
                    ? '${info.version} (${info.buildNumber})'
                    : snapshot.hasError
                    ? 'Indisponível'
                    : 'Carregando…';
                return ListTile(
                  title: const Text('Versão do app'),
                  subtitle: Text(versao),
                );
              },
            ),
            ListTile(
              title: const Text('Plataforma'),
              subtitle: Text(plataforma),
            ),
            const ListTile(title: Text('Modo da build'), subtitle: Text(modo)),
            const SizedBox(height: 16),
            if (kIsWeb) const Text('Crashlytics só no Android'),
            FilledButton(
              onPressed: kIsWeb || _registrando ? null : _registrarErroDeTeste,
              child: const Text('Registrar erro não fatal'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: kIsWeb || _registrando ? null : _confirmarCrash,
              child: const Text('Forçar crash de teste'),
            ),
          ],
        ),
      ),
    );
  }
}
