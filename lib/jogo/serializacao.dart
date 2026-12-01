import 'coordenada.dart';
import 'frota.dart';
import 'navio.dart';

Map<String, Object> frotaToMap(Frota frota) => {
  'tamanho': frota.tamanho,
  'navios': [
    for (final navio in frota.navios)
      {
        'tipo': navio.tipo.name,
        ..._coordenadaToMap(navio.origem),
        'horizontal': navio.horizontal,
      },
  ],
};

Frota frotaFromMap(Object? dados) {
  if (dados case {'tamanho': int tamanho, 'navios': List<Object?> navios}) {
    return Frota(navios.map(_navioFromMap), tamanho: tamanho);
  }
  throw const FormatException('A frota deve ter tamanho e lista de navios.');
}

Navio _navioFromMap(Object? dados) {
  if (dados case {'tipo': String tipo, 'horizontal': bool horizontal}) {
    final origem = _coordenadaFromMap(dados);
    for (final valor in TipoNavio.values) {
      if (valor.name == tipo) return Navio(valor, origem, horizontal);
    }
    throw FormatException('Tipo de navio desconhecido: $tipo.');
  }
  throw const FormatException('O navio deve ter tipo e orientação.');
}

List<Map<String, int>> tirosToMap(Iterable<Coordenada> tiros) =>
    tiros.map(_coordenadaToMap).toList();

List<Coordenada> tirosFromMap(Object? dados) {
  if (dados is List<Object?>) return dados.map(_coordenadaFromMap).toList();
  throw const FormatException('Os tiros devem ser uma lista.');
}

Map<String, int> _coordenadaToMap(Coordenada coordenada) => {
  'linha': coordenada.linha,
  'coluna': coordenada.coluna,
};

Coordenada _coordenadaFromMap(Object? dados) {
  if (dados case {'linha': int linha, 'coluna': int coluna}) {
    return Coordenada(linha, coluna);
  }
  throw const FormatException('A coordenada deve ter linha e coluna inteiras.');
}
