# AGENTS.md: Batalha Naval (Flutter + Firebase)

Projeto Final de Programação Mobile do Lucas. Apresentação em 04/12/2026. O documento completo (regras, arquitetura, modelo de dados, decisões) está em `docs/CONTEXTO.md`; leia a seção que a tarefa citar, não o arquivo inteiro.

## Como trabalhar aqui

- Antes de editar, mostre o plano (arquivos que vai criar ou mudar) e espere o "ok".
- Faça só o que o prompt da etapa pede. Se algo fora do escopo for necessário, pare e pergunte.
- Não rode nenhum comando git. O Lucas faz commit e push depois da revisão.
- Ao terminar, rode e mostre a saída de:
  ```powershell
  dart format .
  flutter analyze
  flutter test
  ```
  `flutter analyze` precisa sair sem issues. `dart format` às vezes falha na 1ª passada: rode de novo até "0 changed". Se o `dart format .` travar no caminho longo da pasta `build`, rode `dart format lib test` em vez de mover a pasta.
- Entregue no fim: lista de arquivos alterados, o que testar no navegador (e no celular, se a etapa pedir) e qualquer decisão que você tomou sozinho.

## Ambiente

- Windows, PowerShell 5.1 (sem `&&`; use `;` ou linhas separadas).
- Flutter 3.50.1, Dart 3.14. UI por `package:material_ui/material_ui.dart` (o `package:flutter/material.dart` está depreciado nesta versão). `SystemChrome` vem de `package:flutter/services.dart`.
- Android: `compileSdk = 36`, `targetSdk = 36`, Gradle em Kotlin DSL (`.kts`, atribuição com `=`).
- Plataformas: Android e Web. O Lucas não tem emulador nem celular próprio: ele testa na web (`flutter run -d web-server`, duas janelas do navegador, uma normal e uma anônima) e, à tarde, no Samsung SM-A066M (Android 16, emprestado da Cultura) para o Crashlytics e o teste mobile.
- Crashlytics não existe na web. Toda chamada passa por `lib/servicos/servico_crashlytics.dart`, que não faz nada quando `kIsWeb`. Nenhum pacote só-mobile pode quebrar o build web.
- `flutterfire` fica em `%LOCALAPPDATA%\Pub\Cache\bin`.

## Regras do código

- `lib/jogo/` é Dart puro: nada de `package:flutter`, nada de Firebase. Toda regra do jogo mora ali e tem teste em `test/jogo/`.
- `lib/partida/`: interface `Partida`, com `PartidaOnline` (Firestore) e `PartidaCpu` (memória).
- `lib/servicos/`: acesso ao Firebase (auth, salas, jogadores, crashlytics). Telas não chamam `FirebaseFirestore.instance` direto.
- `lib/telas/`: uma tela por arquivo.
- Firebase só no plano Spark: nada de Firebase Storage nem Cloud Functions.
- Escrita concorrente na sala sempre em `runTransaction`.
- `setState` vindo de stream: confira `if (mounted)` antes. Cancele as `StreamSubscription` no `dispose`.
- `setState` sempre com corpo em bloco (`setState(() { ... })`) quando o valor atribuído for um `Future`: a forma com seta devolve o Future e quebra em debug (aconteceu na D e na E).
- Textos da interface em português do Brasil.
- Nunca imprima nem registre no Crashlytics dados pessoais (foto, cidade). O uid anônimo pode.
- Não versionar segredos. `google-services.json` e `firebase_options.dart` podem ir para o repo neste projeto acadêmico (as chaves do Firebase no app não são segredo; a proteção são as regras do Firestore).
