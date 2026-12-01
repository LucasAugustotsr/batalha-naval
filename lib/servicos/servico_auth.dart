import 'package:firebase_auth/firebase_auth.dart';

class ServicoAuth {
  const ServicoAuth();

  String? get uidAtual => FirebaseAuth.instance.currentUser?.uid;

  Future<String> entrarAnonimamente() async {
    final auth = FirebaseAuth.instance;
    // Aguarda o Auth restaurar a sessão persistida, inclusive na Web.
    final usuario = auth.currentUser ?? await auth.authStateChanges().first;
    if (usuario != null) return usuario.uid;

    final credencial = await auth.signInAnonymously();
    final uid = credencial.user?.uid;
    if (uid == null) {
      throw StateError('O login anônimo não retornou um usuário.');
    }
    return uid;
  }
}
