class Coordenada {
  const Coordenada(this.linha, this.coluna);

  final int linha;
  final int coluna;

  static String rotuloLinha(int linha) {
    var numero = linha + 1;
    var rotulo = '';
    while (numero > 0) {
      numero--;
      rotulo = String.fromCharCode(65 + numero % 26) + rotulo;
      numero ~/= 26;
    }
    return rotulo;
  }

  static String rotuloColuna(int coluna) => (coluna + 1).toString();

  String get rotulo => rotuloLinha(linha) + rotuloColuna(coluna);

  bool dentroDe(int tamanho) =>
      linha >= 0 && linha < tamanho && coluna >= 0 && coluna < tamanho;

  @override
  bool operator ==(Object other) =>
      other is Coordenada && linha == other.linha && coluna == other.coluna;

  @override
  int get hashCode => Object.hash(linha, coluna);
}
