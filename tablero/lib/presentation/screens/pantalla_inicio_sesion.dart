import 'package:flutter/material.dart';
import 'package:tablero/estado/estado_precios.dart';
import 'package:tablero/ui/imagen_nitida.dart';
import 'package:tablero/ui/tema.dart';
import 'package:tablero/ui/widgets/autorizacion_datos.dart';

import '../widgets/boton_grande.dart';

/// Entrar con el celular y la contraseña.
///
/// Aquí ya no se crean cuentas. En el piloto las crea el equipo del proyecto en los talleres,
/// con la persona presente y con la autorización de tratamiento de datos firmada en papel: una
/// casilla marcada por otra persona no sería una autorización válida, y los precios deben tener
/// detrás a alguien conocido.
class PantallaInicioSesion extends StatefulWidget {
  const PantallaInicioSesion({super.key, required this.estado});
  final EstadoPrecios estado;

  @override
  State<PantallaInicioSesion> createState() => _EstadoPantallaInicioSesion();
}

class _EstadoPantallaInicioSesion extends State<PantallaInicioSesion> {
  final _celular = TextEditingController();
  final _clave = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _celular.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    final error = await widget.estado.entrar(_celular.text, _clave.text);
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    const etiqueta = TextStyle(fontWeight: FontWeight.w800);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        ImagenNitida('assets/images/logo.png', lado: 180),
        const SizedBox(height: 8),
        const Text('Inicie sesión para registrar un precio.',
            textAlign: TextAlign.center, style: TextStyle(color: Colores.apagado)),
        const SizedBox(height: 24),
        const Text('Iniciar sesión', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        const Text('Número de celular', style: etiqueta),
        const SizedBox(height: 6),
        TextField(
          key: const Key('celular'),
          controller: _celular,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.phone), hintText: '300 123 4567'),
        ),
        const SizedBox(height: 14),
        const Text('Contraseña', style: etiqueta),
        const SizedBox(height: 6),
        TextField(
          key: const Key('clave'),
          controller: _clave,
          obscureText: true,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.lock), hintText: '••••••'),
          onSubmitted: (_) => _enviar(),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_error!,
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
          ),
        const SizedBox(height: 20),
        BotonGrande(
          icon: Icons.arrow_forward,
          title: _enviando ? 'Un momento...' : 'Entrar',
          color: Colores.verde,
          onTap: _enviar,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: decoracionTarjeta(color: Colores.verdeSuave, border: Colores.verdeSuave),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('¿No tiene cuenta?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Las cuentas las crea el equipo de Surco en los talleres. '
                  'Pida la suya ahí, o escríbanos desde la pestaña de Ayuda.',
                  style: TextStyle(color: Colores.apagado)),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => AutorizacionDatos.verTextoCompleto(context),
                  child: const Text('Qué datos se guardan',
                      style: TextStyle(color: Colores.verde, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
