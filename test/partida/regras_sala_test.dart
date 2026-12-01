import 'package:batalha_naval/jogo/coordenada.dart';
import 'package:batalha_naval/jogo/navio.dart';
import 'package:batalha_naval/jogo/tabuleiro.dart';
import 'package:batalha_naval/partida/regras_sala.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const criador = 'criador';
  const convidado = 'convidado';
  const alvo = Coordenada(2, 0);

  DadosSala salaComDois() =>
      RegrasSala.entrar(RegrasSala.criar(criador, rapida: true), convidado);

  DadosSala salaJogando() => RegrasSala.marcarPronto(
    RegrasSala.marcarPronto(salaComDois(), criador),
    convidado,
  );

  DadosSala tiroPendente() =>
      RegrasSala.registrarTiro(salaJogando(), criador, alvo);

  const tiro = (de: criador, coordenada: alvo);

  test('A segunda entrada abre o posicionamento e preserva a ordem', () {
    final sala = salaComDois();
    expect(sala['jogadores'], [criador, convidado]);
    expect(sala['status'], 'posicionando');
    expect(RegrasSala.entrar(sala, convidado), same(sala));
  });

  test('Uma sala cheia recusa um terceiro jogador', () {
    expect(
      () => RegrasSala.entrar(salaComDois(), 'terceiro'),
      throwsA(RecusaSala.cheia),
    );
  });

  test('Esperar o segundo Pronto impede começar antes da hora', () {
    final sala = RegrasSala.marcarPronto(salaComDois(), criador);
    expect(sala['status'], 'posicionando');
    expect(RegrasSala.marcarPronto(sala, criador), same(sala));
    final pronta = RegrasSala.marcarPronto(sala, convidado);
    expect(pronta['status'], 'jogando');
    expect(pronta['vez'], criador);
  });

  test('Tiro fora da vez é recusado', () {
    expect(
      () => RegrasSala.registrarTiro(salaJogando(), convidado, alvo),
      throwsA(RecusaSala.foraDaVez),
    );
  });

  test('Um tiro pendente impede registrar outro', () {
    expect(
      () => RegrasSala.registrarTiro(tiroPendente(), criador, Coordenada(0, 0)),
      throwsA(RecusaSala.tiroPendente),
    );
  });

  test('A mesma casa continua bloqueada quando a vez volta', () {
    final depois = RegrasSala.aplicarResultado(
      tiroPendente(),
      convidado,
      tiro,
      const ResultadoTiro.agua(),
      fim: false,
    );
    const resposta = (de: convidado, coordenada: alvo);
    final volta = RegrasSala.aplicarResultado(
      RegrasSala.registrarTiro(depois, convidado, alvo),
      criador,
      resposta,
      const ResultadoTiro.agua(),
      fim: false,
    );
    expect(
      () => RegrasSala.registrarTiro(volta, criador, alvo),
      throwsA(RecusaSala.tiroRepetido),
    );
  });

  test('Somente o defensor aplica o resultado do tiro atual', () {
    final sala = tiroPendente();
    expect(
      RegrasSala.aplicarResultado(
        sala,
        criador,
        tiro,
        const ResultadoTiro.agua(),
        fim: false,
      ),
      same(sala),
    );
    expect(
      RegrasSala.aplicarResultado(
        sala,
        convidado,
        (de: criador, coordenada: const Coordenada(0, 0)),
        const ResultadoTiro.agua(),
        fim: false,
      ),
      same(sala),
    );
  });

  test('Reaplicar o mesmo resultado preserva histórico e vez', () {
    final antes = tiroPendente();
    final depois = RegrasSala.aplicarResultado(
      antes,
      convidado,
      tiro,
      const ResultadoTiro.acerto(),
      fim: false,
    );
    expect(depois['tiroPendente'], isNull);
    expect(depois['vez'], convidado);
    expect(Sala(depois).tirosRecebidos(convidado), hasLength(1));
    expect(Sala(antes).tirosRecebidos(convidado), isEmpty);
    expect(
      RegrasSala.aplicarResultado(
        depois,
        convidado,
        tiro,
        const ResultadoTiro.acerto(),
        fim: false,
      ),
      same(depois),
    );
  });

  test('Afundar o último navio encerra com vitória do atacante', () {
    final sala = RegrasSala.aplicarResultado(
      tiroPendente(),
      convidado,
      tiro,
      const ResultadoTiro.afundou(TipoNavio.destroier),
      fim: true,
    );
    expect(sala['status'], 'encerrada');
    expect(sala['vencedor'], criador);
    expect(sala['tiroPendente'], isNull);
    expect(Sala(sala).tirosRecebidos(convidado).single['navio'], 'destroier');
  });

  test('Desistir limpa o pendente e dá vitória ao adversário', () {
    final sala = RegrasSala.desistir(tiroPendente(), criador);
    expect(sala['status'], 'encerrada');
    expect(sala['vencedor'], convidado);
    expect(sala['desistiu'], criador);
    expect(sala['tiroPendente'], isNull);
    expect(RegrasSala.desistir(sala, convidado), same(sala));
  });
}
