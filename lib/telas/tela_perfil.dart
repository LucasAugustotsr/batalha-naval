import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../servicos/foto_perfil.dart';
import '../servicos/servico_jogadores.dart';

class TelaPerfil extends StatefulWidget {
  const TelaPerfil({super.key, required this.jogadores, this.escolherFoto});

  final ServicoJogadores jogadores;
  final Future<Uint8List?> Function(ImageSource)? escolherFoto;

  @override
  State<TelaPerfil> createState() => _TelaPerfilState();
}

class _TelaPerfilState extends State<TelaPerfil> {
  final _formulario = GlobalKey<FormState>();
  final _apelido = TextEditingController();
  final _cidade = TextEditingController();
  String? _uf;
  String? _fotoB64;
  bool _consentiuFoto = false;
  bool _consentiuLocal = false;
  bool _carregando = true;
  bool _erroAoCarregar = false;
  bool _salvando = false;
  bool _escolhendoFoto = false;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erroAoCarregar = false;
    });
    try {
      final perfil = await widget.jogadores.carregarPerfil();
      if (!mounted || perfil == null) return;
      setState(() {
        _apelido.text = perfil.apelido;
        _cidade.text = perfil.cidade ?? '';
        _uf = PerfilJogador.ufs.contains(perfil.uf) ? perfil.uf : null;
        _fotoB64 = perfil.fotoB64;
        _consentiuFoto = perfil.consentiuFoto;
        _consentiuLocal = perfil.consentiuLocal;
      });
    } catch (_) {
      if (mounted) setState(() => _erroAoCarregar = true);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<Uint8List?> _selecionarImagem(ImageSource origem) async {
    final arquivo = await ImagePicker().pickImage(
      source: origem,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 90,
    );
    return arquivo?.readAsBytes();
  }

  Future<void> _selecionarFoto(ImageSource origem) async {
    if (_salvando || _escolhendoFoto) return;
    setState(() => _escolhendoFoto = true);
    try {
      final bytes = await (widget.escolherFoto ?? _selecionarImagem)(origem);
      if (!mounted || bytes == null) return;
      final foto = prepararFotoPerfil(bytes);
      setState(() => _fotoB64 = foto);
    } on FormatException catch (erro) {
      if (mounted) _mostrarMensagem(erro.message);
    } catch (_) {
      if (mounted) _mostrarMensagem('Não foi possível usar esta foto.');
    } finally {
      if (mounted) setState(() => _escolhendoFoto = false);
    }
  }

  Future<void> _salvar() async {
    if (_salvando || _escolhendoFoto) return;
    if (!_formulario.currentState!.validate()) return;
    setState(() => _salvando = true);
    final cidade = _cidade.text.trim();
    try {
      await widget.jogadores.salvarPerfil(
        PerfilJogador(
          apelido: _apelido.text.trim(),
          uf: _uf,
          cidade: cidade.isEmpty ? null : cidade,
          fotoB64: _fotoB64,
          consentiuFoto: _consentiuFoto,
          consentiuLocal: _consentiuLocal,
        ),
      );
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _mostrarMensagem('Não foi possível salvar o perfil.');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  void dispose() {
    _apelido.dispose();
    _cidade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Perfil')),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _carregando
              ? const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Carregando perfil',
                  ),
                )
              : _erroAoCarregar
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Não foi possível carregar o perfil.'),
                      TextButton(
                        onPressed: _carregar,
                        child: const Text('Tentar de novo'),
                      ),
                    ],
                  ),
                )
              : _editarPerfil(),
        ),
      ),
    ),
  );

  Widget _editarPerfil() {
    final foto = decodificarFotoPerfil(_fotoB64);
    final apelido = _apelido.text.trim();
    final inicial = Text(
      apelido.isEmpty ? '?' : apelido.characters.first.toUpperCase(),
    );
    final ocupado = _salvando || _escolhendoFoto;
    return Form(
      key: _formulario,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextFormField(
            controller: _apelido,
            enabled: !ocupado,
            maxLength: 16,
            decoration: const InputDecoration(
              labelText: 'Apelido',
              helperText: 'É o nome que aparece no ranking.',
              border: OutlineInputBorder(),
            ),
            validator: (valor) {
              final tamanho = valor?.trim().runes.length ?? 0;
              return tamanho < 3 || tamanho > 16
                  ? 'Use de 3 a 16 caracteres.'
                  : null;
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _uf,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'UF',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Sem UF')),
              for (final uf in PerfilJogador.ufs)
                DropdownMenuItem(value: uf, child: Text(uf)),
            ],
            onChanged: ocupado
                ? null
                : (uf) => setState(() => _uf = uf == '' ? null : uf),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _cidade,
            enabled: !ocupado,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Cidade',
              border: OutlineInputBorder(),
            ),
            validator: (valor) => (valor?.trim().runes.length ?? 0) > 40
                ? 'Use até 40 caracteres.'
                : null,
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Mostrar minha cidade e UF no ranking'),
            subtitle: const Text('Esses dados servem para filtrar por região.'),
            value: _consentiuLocal,
            onChanged: ocupado
                ? null
                : (valor) => setState(() => _consentiuLocal = valor ?? false),
          ),
          const SizedBox(height: 16),
          if (_fotoB64 != null)
            Align(
              alignment: Alignment.centerLeft,
              child: CircleAvatar(
                radius: 32,
                child: foto == null
                    ? inicial
                    : ClipOval(
                        child: Image.memory(
                          foto,
                          width: 64,
                          height: 64,
                          cacheWidth: 128,
                          cacheHeight: 128,
                          semanticLabel: 'Prévia da foto de perfil',
                          errorBuilder: (_, _, _) => Center(child: inicial),
                        ),
                      ),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              if (!kIsWeb)
                OutlinedButton(
                  onPressed: ocupado
                      ? null
                      : () => _selecionarFoto(ImageSource.camera),
                  child: const Text('Câmera'),
                ),
              OutlinedButton(
                onPressed: ocupado
                    ? null
                    : () => _selecionarFoto(ImageSource.gallery),
                child: const Text('Galeria'),
              ),
              if (_fotoB64 != null)
                TextButton(
                  onPressed: ocupado
                      ? null
                      : () => setState(() {
                          _fotoB64 = null;
                          _consentiuFoto = false;
                        }),
                  child: const Text('Remover foto'),
                ),
            ],
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Mostrar minha foto no ranking'),
            subtitle: const Text('A foto aparece ao lado do seu apelido.'),
            value: _consentiuFoto,
            onChanged: ocupado
                ? null
                : (valor) => setState(() => _consentiuFoto = valor ?? false),
          ),
          const SizedBox(height: 16),
          if (ocupado)
            LinearProgressIndicator(
              semanticsLabel: _salvando ? 'Salvando perfil' : 'Carregando foto',
            ),
          FilledButton(
            onPressed: ocupado ? null : _salvar,
            child: const Text('Salvar perfil'),
          ),
        ],
      ),
    );
  }
}
