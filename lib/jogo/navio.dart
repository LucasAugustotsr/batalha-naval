import 'coordenada.dart';

enum TipoNavio {
  encouracado('Encouraçado', 4),
  cruzador('Cruzador', 3),
  submarino('Submarino', 3),
  destroier('Destróier', 2);

  const TipoNavio(this.nome, this.tamanho);

  final String nome;
  final int tamanho;
}

class Navio {
  const Navio(this.tipo, this.origem, this.horizontal);

  final TipoNavio tipo;
  final Coordenada origem;
  final bool horizontal;

  List<Coordenada> get casas => [
    for (var trecho = 0; trecho < tipo.tamanho; trecho++)
      Coordenada(
        origem.linha + (horizontal ? 0 : trecho),
        origem.coluna + (horizontal ? trecho : 0),
      ),
  ];
}
