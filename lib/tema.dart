import 'package:material_ui/material_ui.dart';

final temaNaval = _criarTemaNaval();

class CoresFaixaDeVez extends ThemeExtension<CoresFaixaDeVez> {
  const CoresFaixaDeVez({
    this.suaVez = const Color(0xFF2E7D32),
    this.vezAdversaria = const Color(0xFFC62828),
    this.aguardando = const Color(0xFF455A64),
    this.texto = Colors.white,
  });

  final Color suaVez;
  final Color vezAdversaria;
  final Color aguardando;
  final Color texto;

  @override
  CoresFaixaDeVez copyWith({
    Color? suaVez,
    Color? vezAdversaria,
    Color? aguardando,
    Color? texto,
  }) => CoresFaixaDeVez(
    suaVez: suaVez ?? this.suaVez,
    vezAdversaria: vezAdversaria ?? this.vezAdversaria,
    aguardando: aguardando ?? this.aguardando,
    texto: texto ?? this.texto,
  );

  @override
  CoresFaixaDeVez lerp(CoresFaixaDeVez? other, double t) {
    if (other == null) return this;
    return CoresFaixaDeVez(
      suaVez: Color.lerp(suaVez, other.suaVez, t)!,
      vezAdversaria: Color.lerp(vezAdversaria, other.vezAdversaria, t)!,
      aguardando: Color.lerp(aguardando, other.aguardando, t)!,
      texto: Color.lerp(texto, other.texto, t)!,
    );
  }
}

ThemeData _criarTemaNaval() {
  const azulMarinho = Color(0xFF0B2545);
  const textoDaBarra = Color(0xFFF8FAFF);
  const azulClaro = Color(0xFFD6E9FA);
  const tamanhoBotao = Size(0, 48);
  const cantosBotao = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );
  final cores = ColorScheme.fromSeed(
    seedColor: azulMarinho,
  ).copyWith(secondary: const Color(0xFF51677F), secondaryContainer: azulClaro);

  return ThemeData(
    useMaterial3: true,
    colorScheme: cores,
    extensions: const [CoresFaixaDeVez()],
    appBarTheme: const AppBarThemeData(
      backgroundColor: azulMarinho,
      foregroundColor: textoDaBarra,
      scrolledUnderElevation: 0,
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: textoDaBarra,
      unselectedLabelColor: azulClaro,
      indicatorColor: azulClaro,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: tamanhoBotao,
        shape: cantosBotao,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: tamanhoBotao,
        shape: cantosBotao,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: tamanhoBotao,
        shape: cantosBotao,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(48),
        shape: cantosBotao,
      ),
    ),
  );
}
