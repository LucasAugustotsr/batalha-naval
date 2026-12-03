# Batalha Naval

Projeto final de Programação Mobile.

## Integrantes

| Nome | Matrícula |
| --- | --- |
| Lucas Augusto Rodrigues | 24070323 |
| Analice Pinheiro | 24070032 |
| Bernardo Lins | 24070315 |

Equipe mista, com autorização do professor. Lucas e Analice fazem a complementação da Prova Integrada (seção 7 do enunciado: modo contra a CPU e ranking com persistência).

## Regras do jogo

Dois jogadores jogam em tabuleiros 8×8 (A–H e 1–8). A frota tem Encouraçado (4 casas), Cruzador (3), Submarino (3) e Destróier (2). Os navios ficam na horizontal ou na vertical, podem encostar e ocupam casas distintas. Cada jogador usa **Sortear frota** e confirma com **Pronto**. Na **Partida rápida**, jogam só com Cruzador e Destróier.

Quem cria a sala joga primeiro. Cada turno tem um tiro, mesmo em caso de acerto. O jogo mostra **Água**, **Acerto!** ou **Afundou o \<navio\>!**. Vence quem afundar a frota adversária ou receber a vitória pela desistência do outro jogador.

## Tecnologia e comunicação

Flutter e Dart no Android e na web, Firebase Authentication com login anônimo, Cloud Firestore para sincronização e ranking e Firebase Crashlytics no Android. O projeto usa o plano gratuito Spark. O motor em Dart puro é compartilhado entre `PartidaOnline` e `PartidaCpu`. A CPU usa um algoritmo próprio, alternando entre busca em xadrez e tiros perto de um acerto.

Os dois apps escutam o mesmo documento da sala. O atacante envia a coordenada. O defensor tem acesso à própria frota e calcula a resposta. Uma transação grava o resultado, limpa o tiro pendente, passa a vez e encerra a sala se foi o último navio.

```mermaid
sequenceDiagram
    participant A as App atacante
    participant F as Firestore
    participant D as App defensor
    A->>F: Grava tiroPendente
    F-->>D: snapshots() entrega o tiro
    D->>F: Lê a própria frota privada (se ainda não carregada)
    F-->>D: Entrega a frota ao dono
    D->>F: Transação grava resultado, vez e fim, se houver
    F-->>A: snapshots() entrega a sala atualizada
    F-->>D: snapshots() entrega a sala atualizada
```

## Dados, ranking e privacidade

| Caminho no Firestore | Dados |
| --- | --- |
| `salas/{codigo}` | Código de seis caracteres, participantes, fase, modo, confirmações, vez, tiro pendente, histórico público, vencedor e marca de resultado gravado por jogador. |
| `salas/{codigo}/frotas/{uid}` | Tipo, origem e orientação de cada navio. Só o dono lê e escreve. |
| `jogadores/{uid}` | Apelido, consentimentos, foto e região opcionais, vitórias, derrotas, tiros, acertos, pontos e precisão. |

Cada vitória online vale **3 pontos** e cada vitória contra a CPU vale **1**. O ranking ordena por pontos decrescentes, depois pela precisão (acertos ÷ tiros online) decrescente e pelo apelido em ordem alfabética. Há ranking geral e filtro por UF e cidade. Ao fim da partida, cada app registra seu resultado. No online, a mesma transação marca `resultadoGravado.{uid}` na sala para impedir dupla contagem.

O perfil usa apelido e UID anônimo. A foto pode vir da câmera ou galeria e é reduzida a JPEG de 128×128. A publicação da foto e da cidade/UF depende de consentimentos separados. A foto pode ser removida. Cidade e UF são digitadas, sem GPS. Jogadores logados podem consultar o ranking e editar apenas o próprio perfil.

## Crashlytics

O console mostra tipo, horário, versão e build, aparelho, Android, stack trace, chaves (`modo`, `sala`, `fase`) e logs. O app usa o UID anônimo e mantém foto e cidade fora da telemetria. Em **Diagnóstico**, aberto ao segurar o título na tela inicial, dá para registrar um não fatal ou forçar um crash de teste.

- **Crash** encerra o app. O relatório do crash forçado é enviado depois que o app reabre.
- **Erro não fatal** é uma falha capturada e registrada enquanto o app continua em execução.
- **Evento de uso** é uma ação normal, como iniciar uma partida. O app usa logs de contexto para diagnóstico e roda sem Firebase Analytics.

## Limites assumidos

- **D-003** Cada defensor resolve o tiro no próprio app e pode mentir sobre o resultado. A validação em servidor exigiria Cloud Functions e plano Blaze.
- **D-020** As regras limitam a escrita ao dono e validam campos do perfil. O cliente ainda pode inflar os próprios contadores e pontos.
- **D-013** O botão **Desistir** só aparece durante o jogo. Na fase de posicionamento a partida ainda não pode ser encerrada por desistência.

## Como rodar

- **Web**. Execute `flutter run -d web-server` e abra o endereço informado em uma janela normal e outra anônima. Crie a sala em uma janela e entre com o código na outra.
- **Android**. Conecte o aparelho com depuração USB e execute `flutter run`, ou gere o APK com `flutter build apk --debug` e instale `build/app/outputs/flutter-apk/app-debug.apk`. O APK de debug mantém o botão **Frota de demonstração**.
- **Regras e índices do Firestore**. Com o Firebase CLI autenticado e o projeto configurado, use `firebase deploy --only firestore`.

[Roteiro da apresentação](docs/roteiro-demo.md)
