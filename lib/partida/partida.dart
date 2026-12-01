import 'package:flutter/foundation.dart';

import '../jogo/coordenada.dart';
import '../jogo/frota.dart';
import '../jogo/tabuleiro.dart';

typedef EstatisticasTiros = ({int tiros, int acertos});

class FalhaPartida implements Exception {
  const FalhaPartida(this.mensagem);

  final String mensagem;
}

abstract class Partida extends ChangeNotifier {
  String get meuUid;
  Tabuleiro? get meuTabuleiro;
  int get tamanho => meuTabuleiro?.frota.tamanho ?? Frota.tamanhoPadrao;
  EstadoCasa estadoAdversarioDe(Coordenada casa);

  String? get vez;
  bool get minhaVez => vez == meuUid;
  bool get aguardandoResultado;
  ResultadoTiro? get ultimoResultado;
  bool get terminou;
  String? get vencedor;
  String? get desistiu;
  EstatisticasTiros get meusTiros;
  EstatisticasTiros get tirosAdversario;

  Future<void> atirar(Coordenada casa);
  Future<void> desistir();
}
