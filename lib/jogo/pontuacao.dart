typedef PosicaoRanking = ({int pontos, double precisao, String apelido});

int calcularPontos({required int vitorias, required int vitoriasCpu}) =>
    3 * vitorias + vitoriasCpu;

double calcularPrecisao({required int tiros, required int acertos}) =>
    tiros == 0 ? 0 : acertos / tiros;

int compararRanking(PosicaoRanking a, PosicaoRanking b) {
  final porPontos = b.pontos.compareTo(a.pontos);
  if (porPontos != 0) return porPontos;
  final porPrecisao = b.precisao.compareTo(a.precisao);
  if (porPrecisao != 0) return porPrecisao;
  return a.apelido.toLowerCase().compareTo(b.apelido.toLowerCase());
}

bool deveGravarResultadoOnline(bool? resultadoGravado) =>
    resultadoGravado != true;
