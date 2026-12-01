import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class ServicoCrashlytics {
  const ServicoCrashlytics();

  Future<void> registrarNaoFatal(
    Object erro,
    StackTrace stack,
    String motivo,
  ) async {
    if (kIsWeb) {
      debugPrint('Crashlytics indisponível na Web ($motivo).');
      return;
    }
    await FirebaseCrashlytics.instance.recordError(
      erro,
      stack,
      reason: motivo,
      fatal: false,
    );
  }

  Future<void> log(String mensagem) async {
    if (kIsWeb) {
      debugPrint(mensagem);
      return;
    }
    await FirebaseCrashlytics.instance.log(mensagem);
  }

  Future<void> definirChave(String nome, Object valor) async {
    if (kIsWeb) {
      debugPrint('Crashlytics indisponível na Web (chave $nome).');
      return;
    }
    await FirebaseCrashlytics.instance.setCustomKey(nome, valor);
  }

  void forcarCrash() {
    if (kIsWeb) {
      debugPrint('Crashlytics indisponível na Web (crash de teste).');
      return;
    }
    FirebaseCrashlytics.instance.crash();
  }

  Future<void> definirUsuario(String uid) async {
    if (kIsWeb) return;
    await FirebaseCrashlytics.instance.setUserIdentifier(uid);
  }

  Future<void> recordFlutterFatalError(FlutterErrorDetails detalhes) {
    return _registrarFatal(
      () => FirebaseCrashlytics.instance.recordFlutterFatalError(detalhes),
    );
  }

  Future<void> registrarFatal(Object erro, StackTrace stack) {
    return _registrarFatal(
      () => FirebaseCrashlytics.instance.recordError(erro, stack, fatal: true),
    );
  }

  Future<void> _registrarFatal(Future<void> Function() registrar) async {
    if (kIsWeb) return;
    try {
      await registrar();
    } catch (_) {
      debugPrint('Não foi possível registrar o erro fatal no Crashlytics.');
    }
  }
}
