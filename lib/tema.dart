import 'package:material_ui/material_ui.dart';

final temaNaval = _criarTemaNaval();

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
