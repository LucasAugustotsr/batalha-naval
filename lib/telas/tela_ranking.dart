import 'package:material_ui/material_ui.dart';

import '../servicos/foto_perfil.dart';
import '../servicos/servico_jogadores.dart';

class TelaRanking extends StatefulWidget {
  const TelaRanking({super.key, required this.jogadores});

  final ServicoJogadores jogadores;

  @override
  State<TelaRanking> createState() => _TelaRankingState();
}

class _TelaRankingState extends State<TelaRanking>
    with SingleTickerProviderStateMixin {
  late final _abas = TabController(length: 2, vsync: this);
  final _geral = GlobalKey<_ListaRankingState>();
  final _regiao = GlobalKey<_ListaRankingState>();

  @override
  void dispose() {
    _abas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Ranking'),
      actions: [
        IconButton(
          tooltip: 'Atualizar ranking',
          icon: const Icon(Icons.refresh),
          onPressed: () {
            final aba = _abas.index == 0 ? _geral : _regiao;
            aba.currentState?._atualizar();
          },
        ),
      ],
      bottom: TabBar(
        controller: _abas,
        tabs: const [
          Tab(text: 'Geral'),
          Tab(text: 'Por região'),
        ],
      ),
    ),
    body: SafeArea(
      child: TabBarView(
        controller: _abas,
        children: [
          _ListaRanking(key: _geral, jogadores: widget.jogadores),
          _ListaRanking(
            key: _regiao,
            jogadores: widget.jogadores,
            porRegiao: true,
          ),
        ],
      ),
    ),
  );
}

class _ListaRanking extends StatefulWidget {
  const _ListaRanking({
    super.key,
    required this.jogadores,
    this.porRegiao = false,
  });

  final ServicoJogadores jogadores;
  final bool porRegiao;

  @override
  State<_ListaRanking> createState() => _ListaRankingState();
}

class _ListaRankingState extends State<_ListaRanking>
    with AutomaticKeepAliveClientMixin<_ListaRanking> {
  final _cidade = TextEditingController();
  String? _uf;
  String? _cidadeFiltrada;
  Future<List<JogadorRanking>>? _consulta;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (!widget.porRegiao) _consulta = widget.jogadores.consultarRanking();
  }

  Future<void> _atualizar() async {
    if (widget.porRegiao && _uf == null) return;
    final consulta = widget.jogadores.consultarRanking(
      uf: _uf,
      cidade: _cidadeFiltrada,
    );
    setState(() {
      _consulta = consulta;
    });
    try {
      await consulta;
    } catch (_) {
      // O FutureBuilder mostra o erro da consulta.
    }
  }

  void _aplicarCidade() {
    _cidadeFiltrada = _cidade.text.trim();
    _atualizar();
  }

  @override
  void dispose() {
    _cidade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: RefreshIndicator(
          onRefresh: _atualizar,
          child: FutureBuilder<List<JogadorRanking>>(
            future: _consulta,
            builder: (context, snapshot) {
              final lista = snapshot.data ?? const <JogadorRanking>[];
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Mais pontos primeiro. Empates por maior precisão e depois por apelido.',
                  ),
                  if (widget.porRegiao) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _uf,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'UF',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final uf in PerfilJogador.ufs)
                          DropdownMenuItem(value: uf, child: Text(uf)),
                      ],
                      onChanged: (uf) {
                        setState(() {
                          _uf = uf;
                          _cidadeFiltrada = null;
                        });
                        _cidade.clear();
                        _atualizar();
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _cidade,
                      enabled: _uf != null,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _aplicarCidade(),
                      decoration: InputDecoration(
                        labelText: 'Cidade (opcional)',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: 'Filtrar por cidade',
                          onPressed: _uf == null ? null : _aplicarCidade,
                          icon: const Icon(Icons.search),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (_consulta == null)
                    const Text('Escolha uma UF para ver o ranking da região.')
                  else if (snapshot.connectionState == ConnectionState.waiting)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Carregando ranking',
                    )
                  else if (snapshot.hasError) ...[
                    const Text('Não foi possível carregar o ranking.'),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _atualizar,
                        child: const Text('Tentar de novo'),
                      ),
                    ),
                  ] else if (lista.isEmpty)
                    const Text('Nenhum jogador encontrado.')
                  else
                    for (var indice = 0; indice < lista.length; indice++)
                      _linha(indice + 1, lista[indice]),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _linha(int posicao, JogadorRanking jogador) {
    final perfil = jogador.perfil;
    final local = [perfil.cidade, perfil.uf].nonNulls.join(' / ');
    final foto = decodificarFotoPerfil(perfil.fotoB64);
    final inicial = Text(
      perfil.apelido.isEmpty
          ? '?'
          : perfil.apelido.characters.first.toUpperCase(),
    );
    final placar =
        'Online ${jogador.vitorias} V / ${jogador.derrotas} D · '
        'CPU ${jogador.vitoriasCpu} V / ${jogador.derrotasCpu} D';
    final precisao = (jogador.precisao * 100)
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 34,
            child: Text('$posicaoº', semanticsLabel: 'Posição $posicao'),
          ),
          CircleAvatar(
            child: foto == null
                ? inicial
                : ClipOval(
                    child: Image.memory(
                      foto,
                      width: 40,
                      height: 40,
                      cacheWidth: 128,
                      cacheHeight: 128,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Center(child: inicial),
                    ),
                  ),
          ),
        ],
      ),
      title: Text(perfil.apelido),
      subtitle: Text(
        [
          if (local.isNotEmpty) local,
          placar,
          '$precisao% de precisão',
        ].join('\n'),
      ),
      trailing: Text(
        '${jogador.pontos} pts',
        semanticsLabel: '${jogador.pontos} pontos',
      ),
    );
  }
}
