import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'servicos/servico_auth.dart';
import 'servicos/servico_crashlytics.dart';
import 'servicos/servico_jogadores.dart';
import 'telas/tela_diagnostico.dart';
import 'telas/tela_inicio.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  const crashlytics = ServicoCrashlytics();
  if (!kIsWeb) {
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (erro, stack) {
      unawaited(crashlytics.registrarFatal(erro, stack));
      return true;
    };
  }

  runApp(const _BatalhaNaval(crashlytics: crashlytics));
}

class _BatalhaNaval extends StatefulWidget {
  const _BatalhaNaval({required this.crashlytics});

  final ServicoCrashlytics crashlytics;

  @override
  State<_BatalhaNaval> createState() => _BatalhaNavalState();
}

class _BatalhaNavalState extends State<_BatalhaNaval> {
  late Future<String> _sessao;

  @override
  void initState() {
    super.initState();
    _sessao = _entrar();
  }

  Future<String> _entrar() async {
    final String uid;
    try {
      uid = await const ServicoAuth().entrarAnonimamente();
    } catch (erro, stack) {
      unawaited(
        widget.crashlytics
            .registrarNaoFatal(erro, stack, 'login_anonimo')
            .catchError((Object _) {
              debugPrint('Não foi possível registrar a falha de login.');
            }),
      );
      rethrow;
    }

    try {
      await widget.crashlytics.definirUsuario(uid);
    } catch (_) {
      debugPrint('Não foi possível associar a sessão ao Crashlytics.');
    }
    return uid;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Batalha Naval',
      debugShowCheckedModeBanner: false,
      theme: temaNaval,
      home: FutureBuilder<String>(
        future: _sessao,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: SafeArea(
                child: Center(
                  child: CircularProgressIndicator(semanticsLabel: 'Entrando'),
                ),
              ),
            );
          }

          if (snapshot.hasError) {
            return Scaffold(
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Não foi possível entrar.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() {
                            _sessao = _entrar();
                          }),
                          child: const Text('Tentar de novo'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          return TelaInicio(
            jogadores: ServicoJogadores(uid: snapshot.requireData),
            crashlytics: widget.crashlytics,
            construirDiagnostico: (_) => TelaDiagnostico(
              uid: snapshot.requireData,
              crashlytics: widget.crashlytics,
            ),
          );
        },
      ),
    );
  }
}
