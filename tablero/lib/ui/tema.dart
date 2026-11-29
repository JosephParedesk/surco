import 'package:flutter/material.dart';

/// A partir de aquí caben dos paneles uno al lado del otro. Por debajo —un celular, o una
/// ventana angosta— el tablero apila todo en una sola columna.
///
/// La web se comparte pegando un enlace en el grupo de WhatsApp de la vereda, así que mucha
/// gente la va a abrir en el celular, no en un computador.
const anchoDeDosPaneles = 760.0;

bool esPantallaAngosta(BuildContext context) =>
    MediaQuery.sizeOf(context).width < anchoDeDosPaneles;

class Colores {
  static const verde = Color(0xFFC2410C);
  static const verdeOscuro = Color(0xFF9A3412);
  static const verdeSuave = Color(0xFFFFEDD5);
  static const naranja = Color(0xFF4D7C0F);
  static const naranjaSuave = Color(0xFFECFCCB);
  static const fondo = Color(0xFFF5F3EE);
  static const borde = Color(0xFFE6E1D6);
  static const texto = Color(0xFF1F1F1F);
  static const apagado = Color(0xFF6B6B6B);
}

/// Alto contraste encendido: fondo blanco, bordes marcados y texto más oscuro, para quien ve poco.
///
/// Es una preferencia de presentación, no un estado del negocio: se deja aquí porque la leen tanto
/// [construirTema] como [decoracionTarjeta], y ambas se llaman al dibujar. Quien la cambia es
/// `Preferencias`, antes de construir el tema.
bool altoContraste = false;

/// Tarjeta con relieve: borde suave y sombra, para que se despegue del fondo.
///
/// [elevacion]: 0 en reposo, 1 cuando el cursor está encima (la sombra crece y la tarjeta sube)
BoxDecoration decoracionTarjeta({
  Color color = Colors.white,
  Color border = Colores.borde,
  double elevacion = 0,
}) =>
    BoxDecoration(
      color: altoContraste ? Colors.white : color,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: altoContraste ? Colores.texto : border, width: altoContraste ? 2.5 : 1.5),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF1F1F1F).withValues(alpha: 0.05 + 0.05 * elevacion),
          blurRadius: 10 + 14 * elevacion,
          offset: Offset(0, 3 + 5 * elevacion),
        ),
        BoxShadow(
          color: const Color(0xFF1F1F1F).withValues(alpha: 0.03),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ],
    );

ThemeData construirTema() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: Colores.verde, primary: Colores.verde),
    scaffoldBackgroundColor: altoContraste ? Colors.white : Colores.fondo,
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(
      color: altoContraste ? Colores.texto : Colores.borde,
      width: altoContraste ? 2.5 : 1.5,
    ),
  );
  // Esquinas redondas, relieve y sombra del propio color: los botones se ven tocables sin
  // necesidad de recargarlos de adornos.
  final formaBoton = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Colores.texto, displayColor: Colores.texto),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Colores.verdeSuave,
      elevation: altoContraste ? 0 : 3,
      shadowColor: const Color(0xFF1F1F1F),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: formaBoton,
        elevation: altoContraste ? 0 : 4,
        shadowColor: Colores.verdeOscuro.withValues(alpha: 0.5),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.2),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        shape: formaBoton,
        elevation: altoContraste ? 0 : 3,
        shadowColor: const Color(0x331F1F1F),
        backgroundColor: Colors.white,
        foregroundColor: Colores.texto,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: formaBoton,
        backgroundColor: Colors.white,
        side: BorderSide(color: altoContraste ? Colores.texto : Colores.borde, width: altoContraste ? 2.5 : 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: const BorderSide(color: Colores.verde, width: 2)),
    ),
  );
}
