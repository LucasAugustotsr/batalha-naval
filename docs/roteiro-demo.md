# Roteiro da demo · sexta, 04/12/2026

## Preparo

- [ ] Carregar o tablet Galaxy Tab S6 Lite (SM-P613, Android 14) e o celular SM-A066M. Instalar o APK de debug `1.0.0+2` nos dois e deixar o tablet deitado.
- [ ] Na rede do laboratório, abrir o app nos dois, conferir o login anônimo e voltar à tela inicial. Usar apelidos, fotos e UFs diferentes, com consentimento para exibir foto e região no ranking.
- [ ] Deixar abertas no notebook as abas do Crashlytics, Firestore e repositório no GitHub. Deixar o app web aberto em uma sessão independente como reserva, com o perfil preenchido.
- [ ] Na véspera, em um Android, segurar **Batalha Naval** na tela inicial. Em **Diagnóstico**, tocar em **Registrar erro não fatal**, depois em **Forçar crash de teste** e confirmar **Forçar crash**. Reabrir o app e conferir se as duas ocorrências aparecem no console. Elas podem levar alguns minutos.
- [ ] Salvar prints das telas, das duas ocorrências, do Firestore e do ranking. Guardar uma gravação da partida rápida que possa ser aberta sem rede.

## Apresentação

| Passo | O que tocar e onde | Fala |
| --- | --- | --- |
| 1. Conceito e regras (30 s) | No tablet, mostrar a tela inicial. No notebook, abrir o diagrama no README. | “Cada jogador tem um tabuleiro de 8 por 8. A gente alterna os tiros e vence quem afundar a frota do outro. O app é Flutter, com um motor em Dart e a sala sincronizada pelo Firestore.” |
| 2. Criar e entrar na sala | No tablet, tocar em **Jogar online**, ativar **Partida rápida** e tocar em **Criar sala**. Mostrar **Copiar código** e a confirmação “Código copiado”. No celular, tocar em **Jogar online**, digitar o código e tocar em **Entrar**. | “O tablet cria a sala. Dá para copiar o código para enviar a alguém. Aqui eu vou digitar esse mesmo código no celular.” |
| 3. Posicionar e concluir | No tablet, tocar em **Sortear frota** uma vez. Nos dois aparelhos, tocar em **Frota de demonstração** e em **Pronto**. Seguir os tiros abaixo e mostrar as duas telas de fim. | “O jogo normal sorteia a frota. Na demo eu uso posições conhecidas para mostrar água, acerto e afundamento até a vitória.” |
| 4. Crashlytics | No notebook, abrir a ocorrência fatal e a não fatal. Apontar tipo, horário, versão/build, aparelho, stack trace, chaves e logs. | “O crash forçado fecha o app e o relatório sobe quando eu reabro. No erro não fatal o app continua rodando e a falha fica registrada no console.” |
| 5. Estado compartilhado | No notebook, voltar ao diagrama no GitHub. Na aba Firestore, abrir a sala terminada e apontar o histórico, o vencedor e `resultadoGravado`. | “O atacante envia a coordenada. O defensor resolve com a frota privada dele e uma transação publica a resposta para os dois. No Crashlytics eu consigo ver onde a falha aconteceu e em qual versão.” |
| 6. CPU, ranking e persistência | No tablet, tocar em **Voltar ao início** → **Jogar contra a CPU** → **Partida rápida** → **Pronto**. Dar 4 ou 5 tiros; se a CPU acertar alguma casa, mostrar que o tiro seguinte dela vai numa casa vizinha. Tocar em **Desistir**, confirmar e mostrar a tela de fim. Voltar ao início, abrir **Ranking** → **Geral** → **Por região**, selecionar a UF e mostrar a foto. Fechar e reabrir o app e conferir o ranking de novo. | “A CPU procura em padrão de xadrez e, quando acerta, tenta as casas vizinhas até afundar o navio. Contra a CPU eu desisto aqui para caber no tempo; a derrota já conta no ranking.” |

### Tiros do passo 3

Começa o tablet. Espere a faixa de vez mudar antes de tocar no outro aparelho.

| Rodada | Tablet (atira no celular) | Celular (atira no tablet) |
| --- | --- | --- |
| 1 | A1 → Água | A2 |
| 2 | C1 → Acerto! | A3 |
| 3 | C2 → Acerto! | A4 |
| 4 | C3 → Afundou o Cruzador! | A5 |
| 5 | G1 → Acerto! | A6 |
| 6 | G2 → Afundou o Destróier! Vitória no tablet. | Mostrar a derrota. |

## Perguntas prováveis

- **Onde ficam os dados?** No Firestore. A sala guarda o estado compartilhado, cada frota fica num documento privado e o perfil e o ranking ficam no documento do jogador.
- **Dá para trapacear?** Sim. O cliente defensor pode mentir sobre o tiro e cada jogador pode inflar os próprios pontos. Uma validação no servidor com Cloud Functions pediria o plano Blaze. O trabalho usa o Spark.
- **Qual é a diferença entre crash, erro não fatal e evento de uso?** No crash de teste, o app fecha. O não fatal é uma falha registrada que o app conseguiu tratar. Um tiro dado normalmente é um evento de uso. A ferramenta para medir eventos de uso é o Analytics.
- **Quanto custa?** A demo usa o plano gratuito Spark. A referência do projeto é 50 mil leituras e 20 mil gravações por dia no Firestore, com 1 GiB de armazenamento. A partida rápida usa poucas dezenas de gravações.

## Plano B

- **A rede caiu.** Mostrar a gravação da partida e os prints salvos localmente.
- **Um aparelho falhou.** Usar o navegador do notebook como segunda instância. Se a partida já tiver começado, criar outra sala rápida com os dois aparelhos disponíveis.
- **O console não abre.** Mostrar os prints das duas ocorrências, da sala no Firestore e do ranking.
