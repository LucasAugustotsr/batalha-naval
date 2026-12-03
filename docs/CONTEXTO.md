# CONTEXTO: Batalha Naval (Projeto Final de Programação Mobile)

Atualizado em 03/12/2026. Apresentação em laboratório na sexta, 04/12. Equipe mista, com autorização do professor: Lucas Augusto Rodrigues (24070323), Analice Pinheiro (24070032) e Bernardo Lins (24070315). Lucas e Analice fazem a complementação da Prova Integrada.

Quem faz o quê: o **Codex** planeja e escreve o código e os testes; o **Claude.ai** (este projeto) revisa cada etapa antes do commit e guia o que é de painel (console Firebase); o **Lucas** roda os comandos, testa nos aparelhos e faz todo o git. O objetivo paralelo é medir a cota e o acerto do Codex (2º projeto inteiro dele, depois do Proj-Final de DevOps).

## 1. O que o enunciado exige

Atividade principal (3,0):
- Partida com 2 jogadores humanos em 2 dispositivos ou 2 instâncias independentes.
- Fluxo claro para criar ou entrar numa partida (aqui: sala com código).
- Regras compreensíveis, interação, progressão e fim com vencedor.
- Estado consistente entre os dois.
- Firebase Crashlytics integrado, com ocorrência de teste no console (tipo, momento, versão, stack trace).
- Saber explicar: crash × erro não fatal × evento de uso, e o que o Crashlytics mostra para diagnóstico.
- Resumo com regras, tecnologia, arquitetura de comunicação e integrante.
- Só ferramentas e serviços gratuitos, inclusive na demo.

Complementação (2,0), feita sozinho:
- 7.1 (1,0): modo contra CPU com algoritmo próprio, partida completa. O multiplayer continua obrigatório.
- 7.2 (1,0): banco remoto (Firestore) com ranking persistente (identificação, pontuação/vitórias, posição) e critério de ordenação explicado; atualização automática ao fim da partida; foto da câmera ou galeria no perfil, exibida no ranking; cidade e estado informados pelo jogador; filtro por região além do geral; dados que persistem depois de reiniciar o app; consentimento para foto e localização.

## 2. Regras do jogo (versão do projeto)

- Tabuleiro 8×8 (linhas A–H, colunas 1–8).
- Frota de 4 navios, 12 casas: Encouraçado (4), Cruzador (3), Submarino (3), Destróier (2). Na horizontal ou vertical; não se sobrepõem; podem encostar.
- Posicionamento pelo botão **Sortear frota** (quantas vezes quiser) e **Pronto**. Arrastar navio fica fora do escopo.
- Os jogadores se alternam, um tiro por vez, sempre (acertar não dá tiro extra).
- Resposta de cada tiro: **Água**, **Acerto** ou **Afundou o <navio>!**.
- Vence quem afundar a frota inteira do outro primeiro. **Desistir** encerra a partida com vitória do outro.
- **Partida rápida** (opção ao criar a sala e no modo CPU): frota de 2 navios, Cruzador (3) e Destróier (2). Serve para a demo caber no tempo.
- Em build de debug, o posicionamento tem também **Frota de demonstração**: posições fixas e conhecidas, para quem apresenta afundar tudo sem procurar.

## 3. Tecnologia

- Flutter 3.50.1 / Dart 3.14 (versões da máquina do Lucas). UI por `package:material_ui/material_ui.dart`: o Flutter 3.50 depreciou `package:flutter/material.dart` (ver Stack "Flutter e Dart" no cofre).
- Firebase no plano **Spark** (gratuito, sem cartão): Authentication anônima, Cloud Firestore, Crashlytics. Analytics é opcional (só para mostrar um "evento de uso").
- **Sem Firebase Storage e sem Cloud Functions:** os dois exigem o plano Blaze, que pede cartão. Por isso a foto vai como miniatura JPEG em base64 dentro do documento do jogador, e o ranking é atualizado pelo próprio app.
- Pacotes previstos: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_crashlytics`, `image_picker`, `image` (redimensionar e comprimir). `firebase_analytics` só se der tempo.
- **Plataformas: Android e Web.** O Lucas não tem celular Android próprio (o SM-A066M é da Cultura) e o notebook não roda o emulador do Android Studio. Por isso:
  - **Desenvolvimento e teste do multiplayer na web:** `flutter run -d web-server` e duas janelas do navegador, uma normal e uma anônima (ou Brave e Edge). Cada janela vira um jogador anônimo diferente. Duas abas da mesma janela **não** servem: elas dividem o mesmo login.
  - **Crashlytics e entrega mobile no Android:** o SM-A066M, que é da Cultura. O Lucas usa de manhã no estágio e pode pegar emprestado à tarde. Com o celular no cabo, `flutter run` direto; sem cabo, `flutter build apk --release` e instalar o arquivo. O Crashlytics não tem suporte na web: no código, toda chamada a ele passa por um serviço que não faz nada quando `kIsWeb`.
  - Notebook (30/11): `flutter doctor` com Android toolchain (SDK 36) e Chrome ok. Gera APK; não roda emulador.
  - Tablet de casa (02/12): Galaxy Tab S6 Lite (SM-P613, Android 14), com depuração USB (`flutter run -d RX2W3030KLH`). Testa Android sem depender do horário do SM-A066M e pode ser o segundo aparelho da demo (tablet × celular). Com os dois no cabo, rodar um `flutter run` por vez; se o adb travar no `force-stop`, `adb kill-server` e `adb start-server`. Serial do SM-A066M: `R9XYB03HCFA`.

## 4. Arquitetura

Três camadas, para o mesmo motor servir ao online e à CPU:

1. **Motor (Dart puro, `lib/jogo/`)**: tabuleiro, frota, sorteio, resolução de tiro, fim de jogo. Sem Flutter e sem Firebase; 100% coberto por `flutter test`.
2. **Partida (`lib/partida/`)**: uma interface `Partida` com duas implementações. `PartidaOnline` conversa com o Firestore; `PartidaCpu` roda tudo em memória com o `JogadorCpu`.
3. **Telas (`lib/telas/`)**: início, perfil, criar/entrar sala, posicionamento, jogo, fim, ranking, diagnóstico.

### Como o estado multiplayer é compartilhado (para explicar na demo)

O Firestore é a fonte da verdade e as duas instâncias (celular ou navegador) escutam o mesmo documento da sala em tempo real (`snapshots()`).

O problema da batalha naval é o estado escondido: se a frota dos dois ficasse no documento da sala, o app do adversário conseguiria ler. A solução sem servidor próprio:

- Cada frota fica em `salas/{codigo}/frotas/{uid}`, e a regra de segurança só deixa o dono ler.
- O atacante grava só a coordenada do tiro em `tiroPendente`.
- O app do **defensor**, que é o único que conhece a frota, vê o tiro pendente, calcula o resultado e grava, numa transação, o resultado no tabuleiro público, limpa o `tiroPendente`, passa a vez e, se a frota acabou, encerra a sala com o vencedor.
- Transação + campo `vez` + `tiroPendente` nulo impedem dois tiros ao mesmo tempo e tiro fora da vez.

Limite assumido (para dizer se o professor perguntar): o defensor poderia mentir o resultado, porque quem confere é o app dele. Resolver isso pede uma Cloud Function, que exige o plano Blaze. Para o trabalho, a confiança fica no cliente.

### Modelo de dados (Firestore)

`jogadores/{uid}`
- `apelido` (3–16 caracteres), `uf` (sigla), `cidade`
- `fotoB64` (opcional, JPEG 128×128, até ~40 KB), `consentiuFoto`, `consentiuLocal`
- `vitorias`, `derrotas`, `tiros`, `acertos` (só partidas online)
- `vitoriasCpu`, `derrotasCpu`
- `pontos`, `precisao` (calculados a cada atualização), `atualizadoEm`

`salas/{codigo}` (código de 6 caracteres, sem 0/O/1/I)
- `status`: `aguardando` → `posicionando` → `jogando` → `encerrada` | `abandonada`
- `jogadores`: [uidCriador, uidConvidado]; `apelidos`: {uid: apelido}
- `rapida`: bool (frota reduzida)
- `prontos`: {uid: bool}; `vez`: uid (começa o criador da sala)
- `tiroPendente`: {de, linha, coluna} ou null
- `tirosRecebidos`: {uid: [{linha, coluna, resultado, navio?}]} (o tabuleiro público de cada um)
- `vencedor`, `resultadoGravado`: {uid: bool}, `criadaEm`, `atualizadaEm`

`salas/{codigo}/frotas/{uid}`: lista de navios {tipo, linha, coluna, horizontal}. Só o dono lê e escreve.

### Ranking

- `pontos` = 3 × vitórias online + 1 × vitória contra a CPU.
- Ordem: `pontos` decrescente; empate por `precisao` (acertos ÷ tiros online) decrescente; depois `apelido`.
- Geral e filtrado por UF (e por cidade dentro da UF). Consulta no Firestore com índice composto em `firestore.indexes.json`.
- Atualização ao fim da partida: cada app grava **só o próprio** documento de jogador, numa transação que marca `resultadoGravado.{uid} = true` na sala. Se a tela de fim abrir duas vezes, a transação vê a marca e não conta de novo.

### Privacidade

- Login anônimo; nenhum e-mail, nome real ou telefone.
- Foto e cidade só com consentimento explícito na tela de perfil, com botão para remover a foto.
- Cidade e UF digitadas pelo jogador; o app não usa GPS.
- Regras: qualquer jogador logado lê o ranking; só o dono escreve o próprio documento; `fotoB64` com limite de tamanho na regra.

## 5. Crashlytics (o que a demo precisa mostrar)

No app:
- `FlutterError.onError` e `PlatformDispatcher.instance.onError` mandando para o Crashlytics.
- `setUserIdentifier(uid anônimo)` e chaves `modo`, `sala`, `fase`; `log()` nos passos da partida (sala criada, tiro enviado, tiro resolvido).
- Tela **Diagnóstico** (aberta por toque longo no título da tela inicial) com dois botões: "Registrar erro não fatal" (`recordError(..., fatal: false)`) e "Forçar crash de teste" (`FirebaseCrashlytics.instance.crash()`).

No console, abrir a ocorrência e apontar: tipo do erro, data e hora, versão do app (versionName e build), aparelho e Android, stack trace, chaves personalizadas e logs. O crash só sobe quando o app é aberto de novo, e pode levar alguns minutos: **gerar as ocorrências na véspera** e repetir na hora só como bônus.

Para explicar:
- **Crash (fatal):** o app fecha. O Crashlytics guarda o stack trace e envia na próxima abertura.
- **Erro não fatal:** uma exceção capturada que o app tratou e continuou rodando; o código registra com `recordError` e ela aparece separada no console.
- **Evento de uso:** ação do usuário (partida iniciada, tiro dado), sem erro nenhum. É assunto do Google Analytics; Analytics sozinho não substitui o Crashlytics.
- Além disso, o Crashlytics agrupa ocorrências iguais em "issues", mostra quantos usuários foram afetados, a porcentagem de usuários sem falhas e em qual versão o problema começou. É isso que ajuda na manutenção: saber o que quebrou, onde e para quantos.

## 6. Etapas

| Etapa | Entrega | Prazo |
|---|---|---|
| 0 | Lucas: projeto Firebase (Auth anônimo, Firestore), repo `batalha-naval` vazio no GitHub, clone em `Proj_Final\batalha-naval`, os `.md` do kit em `Proj_Final` | seg 30/11 |
| A | Codex: estrutura do projeto (`flutter create`, pacotes, `flutterfire configure`, `.md` em `docs/`) e app base com login anônimo e Crashlytics com tela Diagnóstico | seg 30/11 |
| B | Motor do jogo em Dart puro + testes + tela de posicionamento | ter 01/12 |
| C | Multiplayer online: sala, posicionamento, turnos, fim, desistência, regras do Firestore | ter 01 e qua 02/12 |
| D | Modo contra CPU | qua 02/12 |
| E | Perfil (apelido, foto, cidade/UF, consentimento) e ranking geral e por região | qui 03/12 |
| F | Polimento, README/resumo, roteiro da demo, ocorrências no Crashlytics, ensaio com o SM-A066M + navegador | qui 03/12 (ensaio à tarde, com o SM-A066M) |

Se atrasar, o corte é nesta ordem: Analytics, filtro por cidade (fica só UF), visual. Multiplayer e Crashlytics não se cortam.

### O que a F precisa incluir (pedidos do Lucas e lições do Proj-Final de DevOps)

- Sala de espera: botão "Copiar código" ao lado do código (copia para a área de transferência e confirma com "Código copiado").
- Visual mais bonito: tema naval e acabamento das telas. Efeitos de animação ficam no extra G3 (skill `motion`), não na F.
- Estados de erro pendentes da C (ver Estado atual).
- Se der tempo: GitHub Actions rodando `flutter analyze` e `flutter test` a cada push (grátis em repo público).
- Roteiro de fala da apresentação (seção 9), com as perguntas prováveis.
- Commit ao fim de cada etapa, sempre antes de abrir a próxima.

### Extras, se der tempo

O que ficou fora para caber no prazo volta nesta ordem, uma etapa pequena por vez, **só depois da F aprovada e do ensaio feito**. Commit antes de cada extra, para dar para voltar atrás se quebrar. Nada de extra na sexta (dia da apresentação).

| Extra | O que é | Custo |
|---|---|---|
| G1 | Posicionamento manual: tocar no navio da lista, tocar na casa, botão Girar; o Sortear continua | Médio |
| G2 | Partida clássica 10×10 com 5 navios (entra o Porta-aviões, 5) como 3ª opção, ao lado da normal e da rápida | Baixo, porque o motor já nasce com tamanho e frota como parâmetro |
| G3 | Animação de tiro (splash na água, explosão no acerto) e vibração no acerto, com a skill `motion` | Médio |
| G4 | Adversário inativo: aviso depois de 60 s sem jogar e vitória por abandono depois de 2 min | Médio |

Não voltam, porque o enunciado pede só ferramentas gratuitas: conferência do tiro por Cloud Function e foto no Firebase Storage (os dois exigem o plano Blaze).

### Fluxo de cada etapa

1. Lucas abre o Codex na pasta do repo e cola o prompt da etapa (arquivo `prompts-codex.md`).
2. O Codex mostra o plano; Lucas confirma.
3. O Codex implementa e roda `dart format .`, `flutter analyze`, `flutter test`.
4. Lucas testa no navegador (e no celular, nas etapas que pedem) e traz aqui: resumo do Codex, `git diff --stat`, saída dos comandos e o `/status` do Codex. Eu leio os arquivos alterados pela ponte (só leitura) e aprovo ou devolvo um prompt de correção.
5. Aprovado, Lucas faz o commit. Conferir se a nota do projeto que o hook do Codex grava no cofre está certa.

## 7. Decisões

- **D-001 (30/11):** Batalha naval, escolhida pelo Lucas, com escopo cortado para caber até 04/12: 8×8, 4 navios, frota sorteada.
- **D-002 (30/11):** Firebase Spark, sem Storage e sem Functions (exigem Blaze). Foto em base64 no Firestore.
- **D-003 (30/11):** O defensor resolve o tiro; frota em subcoleção privada.
- **D-004 (30/11):** Tiros alternados sempre; navios podem encostar.
- **D-005 (30/11):** Pontos = 3 por vitória online + 1 por vitória contra a CPU; desempate por precisão.
- **D-006 (30/11):** Login anônimo; localização digitada (UF + cidade), sem GPS.
- **D-007 (30/11):** Partida rápida (2 navios) e Frota de demonstração (só em debug) para a demo caber no tempo.
- **D-009 (30/11):** App também para web, para testar o multiplayer sem aparelho e servir de segunda instância. Crashlytics no SM-A066M (da Cultura, emprestado à tarde); o APK é gerado no próprio notebook.
- **D-008 (30/11):** O que foi cortado volta como extra (G1 a G4) se sobrar tempo depois da F. O motor nasce com tamanho do tabuleiro e composição da frota como parâmetro, para o 10×10 não pedir refactor.
- **D-010 (01/12):** Serialização: frota `{tamanho, navios: [{tipo, linha, coluna, horizontal}]}` e tiros `[{linha, coluna}]`, tipo pelo `enum.name`, sem lista dentro de lista (limite do Firestore). `fromMap` lança `FormatException`.
- **D-011 (01/12):** `GradeTabuleiro(tamanho, estadoDe, onToque)` não conhece a frota, para servir à grade do adversário; `GradeTabuleiro.doTabuleiro` é o atalho para a minha grade. `EstadoCasa`: vazia, navio, agua, acerto, afundado.
- **D-012 (01/12):** "Sortear frota" nunca repete a posição que está na tela (decisão do Codex, mantida).
- **D-013 (01/12):** Desistência: status `encerrada`, `vencedor` = o outro e campo `desistiu` = uid de quem desistiu. `abandonada` fica sem uso. Só dá para desistir em `jogando`.
- **D-014 (01/12):** Retomada: entrar de novo com o mesmo código e o mesmo uid reabre a fase atual e recarrega a frota de `frotas/{uid}`. Fechar todas as janelas anônimas troca o uid e perde a sala (esperado).
- **D-015 (01/12):** Regras do Firestore: leitura de sala inexistente liberada para logado (senão criar e "código inexistente" dão permission-denied); `jogadores`, `rapida` e `criadaEm` imutáveis; 2º jogador só mexe em `jogadores`, `apelidos`, `status` e `atualizadaEm`; frota gravável só em `posicionando`. Testadas no Firebase Emulator (25 casos) e no projeto real.
- **D-016 (01/12):** Recusa por vez, tiro pendente, repetido ou fase é silenciosa (sem SnackBar nem Crashlytics); erro de rede ou permissão vira não fatal com mensagem na tela.
- **D-017 (01/12):** CPU caça e alvo: xadrez na caça, vizinhos após acerto, pontas com dois acertos alinhados; ao afundar, só descarta as casas daquele navio (navios podem encostar). Média de 33,9 tiros contra 60,3 do aleatório nas mesmas 200 frotas. Grade da CPU esconde navio não atingido.
- **D-018 (01/12):** Consentimento aplicado na gravação: sem a caixa, `fotoB64`, `uf` e `cidade` vão `null`. Foto em JPEG 128×128 de até 40 KB, sem EXIF; o seletor já entrega no máximo 512 px (câmera de 50 MP do SM-A066M ok). Câmera só no Android; na web, só galeria.
- **D-019 (01/12):** A `TelaFim` recebe o registro do resultado de quem a mostra. Online: transação única com `resultadoGravado.{uid}`, e abrir a sala de novo não conta duas vezes (confirmado no console em 02/12). CPU: sem marca; um "Tentar de novo" depois de falha ambígua pode contar duas vezes (limite aceito).
- **D-020 (01/12):** Regras: sala encerrada só aceita a marca do próprio jogador e o `atualizadaEm`. Em `jogadores`, qualquer logado lê e só o dono escreve, com validação de apelido, foto, UF e cidade. Os contadores não são validados: o cliente pode inflar os próprios pontos (mesma linha da D-003).
- **D-021 (01/12):** O ranking pega os 50 primeiros por pontos e precisão no Firestore; o desempate por apelido e o filtro por cidade são feitos no app. Jogador novo nasce com os contadores em 0, para aparecer no ranking. Botão de atualizar no topo (no navegador não dá para puxar a lista com o mouse) e cada aba mantém o próprio estado.
- **D-022 (02/12):** `setState` sempre em bloco quando o valor atribuído é um `Future`: a forma com seta devolve o Future e o Flutter lança exceção em debug sem reconstruir a tela. Aconteceu duas vezes (`main.dart:103` na D e a aba Por região na E). Fix no cofre: "setState callback argument returned a Future".
- **D-023 (02/12):** A demo roda com APK de debug (`flutter build apk --debug`), porque a Frota de demonstração só existe em `kDebugMode`. Atende também ao "testes de falha só em ambiente de desenvolvimento" do enunciado.
- **D-024 (02/12):** Sem desistência no posicionamento (mexeria em `regras_sala` e no `firestore.rules` na véspera). Fica como limite no README.
- **D-025 (02/12):** Analytics e GitHub Actions ficam fora da F.
- **D-026 (02/12):** Erro na partida online fica na tela até "Tentar de novo", sem retomada automática, com um não fatal por falha (tipo da exceção e motivo, sem dado da sala).
- **D-027 (03/12):** Equipe mista com Analice Pinheiro e Bernardo Lins, autorizada pelo professor. A complementação (2,0) conta só para Lucas e Analice, "mediante demonstração e participação efetiva": Analice apresenta a CPU e o ranking (passo 6 do roteiro). Integrantes no README.

## 8. Medição do Codex

Anotar o `/status` do Codex (limites de uso) antes e depois de cada etapa.

| Etapa | Cota antes | Cota depois | Pedidos ao Codex | Barrado na revisão? | Retrabalho | Tempo |
|---|---|---|---|---|---|---|
| A | | | | | | |
| B | 5h 95% · sem. 95% | 5h 87% · sem. 94% | 4 (prompt, ok com ajustes, correção, ok) | Não (1 correção) | Grade acoplada à frota | ~13 min (8m45 + ~4m) |
| C | 5h 87% · sem. 94% | sem. 90% (a 5h zerou às 14:12) | 3 mensagens (prompt, ok com 8 ajustes, condições do emulador) + ~5 aprovações de comando | Não | Nenhum | ~52 min (12:13–13:05) |
| D | 5h 100% · sem. 90% | 5h 94% · sem. 89% | 4 (prompt, ok, correção do main, ok) | Não | Bug da etapa A achado pelo Crashlytics: setState devolvendo Future no "Tentar de novo" (main.dart:103) | 6m47s + 1m24s |
| E | 5h 94% · sem. 89% | 5h 73% · sem. 85%; cota reiniciada, correção 100% → 94% · sem. 100% → 99% | 4 (prompt, ok com 10 ajustes, correção, ok com ajuste) | Não (bug achado no teste em aparelho) | `setState` devolvendo Future na aba Por região, mesmo padrão da D | 1m21s + 15m12s + ~5 min |
| F | 5h 85% · sem. 98% | 5h 72% · sem. 96% (contexto 126K de 475K) | 4 (prompt, ok com 4 ajustes, correção do roteiro, ok com 2 ajustes) | Não (ressalva no passo 6 do roteiro) | Passo da CPU no roteiro não cabia no tempo | 55s + 11m58s + ~40s |

No fim, isso completa a avaliação "Codex no Proj-Final" do cofre e entra na decisão de assinar.

## 9. Roteiro da apresentação (seção 5 do enunciado)

1. Conceito e regras (30 s), tecnologia (Flutter + Firebase) e arquitetura (diagrama da seção 4).
2. Celular Android com o APK e o notebook com o jogo no navegador (ou dois celulares com o APK, se conseguir dois): um cria a sala, o outro digita o código.
3. Sala em **Partida rápida**, os dois com **Frota de demonstração**, Pronto, e partida até o fim (uma partida 8×8 completa às cegas passa de 60 tiros, não cabe). Mostrar um tiro na água, um acerto, um "Afundou" e as telas de vitória e de derrota. Antes, mostrar o **Sortear frota** para deixar claro que o jogo normal é sorteado.
4. Console do Crashlytics: o app, a ocorrência de crash e a não fatal, com versão, horário, stack trace e chaves.
5. Explicar o estado compartilhado (defensor resolve o tiro) e como o Crashlytics ajuda na manutenção.
6. Complementação: partida contra a CPU; ranking geral e por UF com foto; fechar e abrir o app para mostrar que os dados continuam lá.

**Preparação (lições do Proj-Final de DevOps):**
- Uma aba ou tela por passo do roteiro, já abertas antes de começar: app no navegador, console do Crashlytics, console do Firestore, repositório no GitHub.
- APK já instalado no SM-A066M e app já logado nos dois aparelhos.
- Ocorrências do Crashlytics (crash e não fatal) geradas na véspera, para já estarem no console. Nenhum dado pessoal nas mensagens e chaves (só uid anônimo, modo, sala e fase).
- Prints de cada passo guardados como plano B, caso a rede do laboratório falhe.

**Perguntas prováveis e resposta curta:**
- Onde ficam os dados? No Firestore: salas, frotas privadas e jogadores. Por isso perfil e ranking continuam depois de fechar o app.
- O jogador pode trapacear? O defensor resolve o tiro no próprio app e poderia mentir. Resolver isso pede Cloud Function, que exige o plano Blaze (pago); o enunciado pede só ferramentas gratuitas.
- Crash, não fatal e evento: crash é o app fechando; não fatal é um erro capturado que o app tratou e registrou; evento (Analytics) é uso normal, não erro.
- Quanto custa? Nada. Plano Spark do Firebase: 50 mil leituras, 20 mil gravações e 20 mil exclusões por dia no Firestore, 1 GiB armazenado; Auth e Crashlytics sem custo. Uma partida rápida gasta poucas dezenas de gravações.

## 10. Estado atual

- 30/11: kit montado (este CONTEXTO, instruções do projeto, AGENTS.md, prompts).
- 30/11: projeto Firebase `batalha-naval-proj-final` (Spark) com login anônimo e Firestore (default) em southamerica-east1, modo de produção. Repo vazio em github.com/LucasAugustotsr/batalha-naval. Próximo: clone em `Proj_Final\batalha-naval` e etapa A no Codex.
- 01/12: etapas A (`c3c456f`) e B (`5dd2d04`) no `main`. B: motor em Dart puro, serialização no formato do Firestore, grade por estado de casa e posicionamento (22 testes verdes). Próximo: etapa C (Codex high, revisão Opus alto).
- 01/12: etapa C pronta. Partida online por código testada no emulador (Playwright, 2 sessões) e no projeto real (Brave normal + anônima): criar, entrar, posicionar, tiros, desistir. Regras publicadas com `firebase deploy --only firestore`. Próximo: etapa D (CPU).
- (Resolvido na F) Pendências para a F (estados de erro): em `partida_online.dart`, `receberTiro` no `_resolverTiro` e o `onError` da observação lançam exceção sem tratar se a sala tiver dado inconsistente (partida trava em "Aguardando resultado…"); mostrar erro e registrar não fatal. Sem desistência no posicionamento.
- 01/12: etapa D pronta (CPU Normal e Rápida com as mesmas TelaJogo e TelaFim do online, 42 testes verdes). Primeiro teste no SM-A066M (Android 17): Crashlytics, online celular × navegador e CPU.
- 01/12: Crashlytics confirmado no SM-A066M (debug, versão 1.0.0): falha de teste, não fatal de teste e dois achados reais: login anônimo com `network-request-failed` na primeira abertura e o `setState` com Future no "Tentar de novo" (corrigido junto com a D). Para a demo: abrir o app e confirmar o login com a rede do laboratório antes de começar.
- 01/12: teste no SM-A066M ok: CPU Normal (com Desistir) e partida online completa celular × navegador (frota normal, 20 tiros cada, Vitória num e Derrota no outro, placares espelhados). Grade cabe na tela do celular. Próximo: etapa E (perfil e ranking, Codex high, revisão Opus alto).
- 01/12 e 02/12: etapa E pronta (perfil com consentimento, foto 128×128 em base64, ranking geral e por UF/cidade, resultado gravado na tela de fim). Regras e índices publicados. Testada no SM-A066M e no tablet SM-P613: câmera, consentimento, partida online, desistência, CPU, `resultadoGravado` conferido no console e persistência ao reabrir. Bug da aba Por região corrigido (D-022); 59 testes verdes.
- 02/12: diagnóstico dos 7 riscos de upload na foto (nota do cofre de 01/12). SVG, ZIP e PDF não se aplicam; EXIF conforme. Vulneráveis: exibição da foto sem checar formato e tamanho (média), regra do `fotoB64` só checa tamanho e a leitura de `jogadores` não limita a consulta (baixa), e nenhuma trava de tamanho antes de abrir a foto no envio (baixa). Em correção (aprovado pelo Lucas): checagem na exibição, trava no envio e regra (formato JPEG no `fotoB64` e `list` com limite de 50). AGENTS.md ganhou a regra do `setState` em bloco. (Resolvido na F) Pendência para a F: tablet deitado (botão Pronto colado na barra no posicionamento; conferir a tela de jogo).
- 02/12 e 03/12: etapa F pronta (`9054daf`): tema naval, SafeArea e layout deitado, erros da partida online tratados, Copiar código, README e roteiro (`docs/roteiro-demo.md`); 74 testes verdes. APK de debug 1.0.0 (2) testado no tablet e no SM-A066M (online, CPU, ranking, persistência). Não fatal registrado nos dois aparelhos.
- 03/12: equipe mista (D-027): integrantes no README. Próximo: crash de teste nos dois aparelhos, prints e gravação de tela, ensaio cronometrado com a divisão de falas.
