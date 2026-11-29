import 'dart:math';

import 'package:flutter/material.dart';
import 'package:surco/configuracion.dart';
import 'package:surco/domain/model/evento_uso.dart';
import 'package:surco/estado/estado_precios.dart';
import 'package:surco/estado/preferencias.dart';
import 'package:surco/ui/tema.dart';
import 'package:url_launcher/url_launcher.dart';

import 'pantalla_admin.dart';

class PantallaAyuda extends StatelessWidget {
  const PantallaAyuda({super.key, required this.estado, required this.preferencias});
  final EstadoPrecios estado;
  final Preferencias preferencias;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('¿Cómo se usa?', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
        const Text('Es muy fácil. Siga estos pasos.', style: TextStyle(color: Colores.apagado)),
        const SizedBox(height: 18),
        const _Paso(
          icon: Icons.search_rounded,
          color: Colores.verde,
          title: 'Para ver precios',
          body: 'Toque el botón verde "Ver precios". Elija un producto arriba y verá cuánto cuesta en cada mercado.',
        ),
        const _Paso(
          icon: Icons.add_circle_rounded,
          color: Colores.naranja,
          title: 'Para registrar un precio',
          body: 'Toque el botón naranja "Registrar un precio". La aplicación le pregunta paso a paso: '
              'producto, mercado y precio.',
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: decoracionTarjeta(color: Colores.verdeSuave, border: Colores.verdeSuave),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¿Qué significan las flechas y las marcas?',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colores.verdeOscuro)),
              SizedBox(height: 10),
              _Flecha(
                  icon: Icons.trending_up_rounded,
                  color: Colores.naranja,
                  label: 'Subió:',
                  text: ' el precio está más caro que antes.'),
              SizedBox(height: 8),
              _Flecha(
                  icon: Icons.trending_down_rounded,
                  color: Colores.verdeOscuro,
                  label: 'Bajó:',
                  text: ' el precio está más barato que antes.'),
              SizedBox(height: 8),
              _Flecha(
                  icon: Icons.priority_high_rounded,
                  color: Colores.naranja,
                  label: 'Revisar:',
                  text: ' ese precio se sale mucho de lo que reportan los demás. Puede ser un error de '
                      'digitación; conviene confirmarlo antes de negociar con él.'),
              SizedBox(height: 8),
              _Flecha(
                  icon: Icons.check_rounded,
                  color: Colores.verdeOscuro,
                  label: 'Confirmado:',
                  text: ' otra persona reportó un precio parecido en el mismo mercado, con menos de dos '
                      'días de diferencia.'),
            ],
          ),
        ),
        // Solo para las cuentas del equipo. Quien decide es el servidor: si responde que no,
        // esto no aparece.
        if (estado.esAdmin) ...[
          const SizedBox(height: 14),
          _Administracion(estado: estado),
        ],
        const SizedBox(height: 14),
        _Escribirnos(estado: estado),
        const SizedBox(height: 14),
        _Ajustes(preferencias: preferencias),
        // Solo para la cuenta de soporte: el productor no tiene por qué ver esto.
        if (estado.usuarioActual?.telefono == telefonoDeSoporte) ...[
          const SizedBox(height: 14),
          _Servidor(estado: estado, preferencias: preferencias),
        ],
      ],
    );
  }
}

/// Entrada al panel de administración, para el equipo del proyecto.
///
/// Va aquí y no como pestaña propia porque la barra de abajo ya tiene cinco y una sexta no cabe
/// en un celular, menos con la letra grande del ajuste de accesibilidad.
class _Administracion extends StatelessWidget {
  const _Administracion({required this.estado});
  final EstadoPrecios estado;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.admin_panel_settings_rounded, color: Colores.verdeOscuro),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Administración',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Crear cuentas de productores, ver quién tiene cuenta y cambiar contraseñas.',
              style: TextStyle(color: Colores.apagado)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('abrir-administracion'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: const Text('Administración')),
                  body: PantallaAdmin(estado: estado),
                ),
              )),
              icon: const Icon(Icons.group_rounded),
              label: const Text('Abrir administración'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón para escribirle al equipo del proyecto por WhatsApp.
///
/// En el campo la gente no escribe correos ni abre formularios: escribe por WhatsApp. Esta es la
/// forma de que una duda o una falla llegue sin que el productor tenga que aprender nada nuevo.
///
/// El número se escoge al azar entre los dos del equipo, para repartir las consultas en vez de
/// mandárselas todas siempre a la misma persona.
class _Escribirnos extends StatelessWidget {
  const _Escribirnos({required this.estado});
  final EstadoPrecios estado;

  static const _saludo = 'Hola, escribo por la aplicación Surco. Necesito ayuda con: ';

  Future<void> _escribir(BuildContext context) async {
    final numero = whatsappDeSoporte[Random().nextInt(whatsappDeSoporte.length)];
    final enlace = Uri.parse(
        'https://wa.me/$indicativoPais$numero?text=${Uri.encodeComponent(_saludo)}');
    estado.uso.anotar(TipoEvento.abrirWhatsapp);
    // Fuera de la aplicación: WhatsApp si está instalado y, si no, el navegador.
    final abrio = await launchUrl(enlace, mode: LaunchMode.externalApplication);
    if (!abrio && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('No pudimos abrir WhatsApp. Escríbanos al $numero.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoracionTarjeta(color: Colores.verdeSuave, border: Colores.verdeSuave),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('¿Necesita ayuda?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Escríbanos por WhatsApp y le respondemos. Cuéntenos qué le pasó y, si puede, '
              'mándenos una foto de la pantalla.',
              style: TextStyle(color: Colores.apagado)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _escribir(context),
              icon: const Icon(Icons.chat_rounded),
              label: const Text('Escribirnos por WhatsApp'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dirección del servidor, para el equipo del proyecto (HU de mantenimiento).
///
/// Mientras el servidor no tenga una dirección fija, el equipo necesita poder apuntar la app a
/// otra —la del computador en la casa, la del piloto, la de la universidad— sin volver a
/// instalarla en cada celular. Solo aparece para la cuenta de soporte.
class _Servidor extends StatefulWidget {
  const _Servidor({required this.estado, required this.preferencias});
  final EstadoPrecios estado;
  final Preferencias preferencias;

  @override
  State<_Servidor> createState() => _ServidorState();
}

class _ServidorState extends State<_Servidor> {
  late final _direccion = TextEditingController(text: widget.preferencias.urlApi);
  bool _probando = false;

  @override
  void dispose() {
    _direccion.dispose();
    super.dispose();
  }

  Future<void> _guardar(String direccion) async {
    setState(() => _probando = true);
    final mensajero = ScaffoldMessenger.of(context);
    await widget.preferencias.cambiarUrlApi(direccion);
    // Se consulta de una vez: así el equipo sabe en el momento si la dirección sirve.
    await widget.estado.actualizar();
    if (!mounted) return;
    setState(() {
      _probando = false;
      _direccion.text = widget.preferencias.urlApi;
    });
    final error = widget.estado.errorCarga;
    mensajero.showSnackBar(SnackBar(
      content: Text(error ?? 'Listo: la aplicación ya está trayendo precios de ahí.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.preferencias,
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(16),
        decoration: decoracionTarjeta(color: const Color(0xFFF9F8F4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.dns_rounded, color: Colores.apagado),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Dirección del servidor',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                ),
                const Text('Soporte',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colores.naranja)),
              ],
            ),
            const SizedBox(height: 4),
            const Text('Solo para el equipo del proyecto. Si se equivoca aquí, la aplicación deja de '
                'traer precios hasta que lo corrija.',
                style: TextStyle(color: Colores.apagado, fontSize: 13)),
            const SizedBox(height: 12),
            Text(
                widget.preferencias.urlApi.isEmpty
                    ? 'Ahora mismo: la dirección con la que se instaló la aplicación.'
                    : 'Ahora mismo: ${widget.preferencias.urlApi}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 10),
            TextField(
              key: const Key('url-api'),
              controller: _direccion,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.link),
                hintText: 'http://192.168.1.14:8081',
                helperText: 'Vacío = la dirección con la que se instaló la aplicación',
              ),
            ),
            const SizedBox(height: 12),
            // Wrap y no Row: los dos botones no caben en una línea de celular.
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton(
                  key: const Key('guardar-url'),
                  onPressed: _probando ? null : () => _guardar(_direccion.text),
                  child: Text(_probando ? 'Probando...' : 'Guardar y probar'),
                ),
                TextButton(
                  key: const Key('url-de-fabrica'),
                  onPressed: _probando ? null : () => _guardar(''),
                  child: const Text('Volver a la de fábrica',
                      style: TextStyle(color: Colores.verde, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Ajustes de cómo se ve la aplicación. Van en la ayuda porque es donde el productor entra cuando
/// algo no le cuadra, y porque son dos interruptores: no ameritan una pantalla aparte.
class _Ajustes extends StatelessWidget {
  const _Ajustes({required this.preferencias});
  final Preferencias preferencias;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: preferencias,
      builder: (context, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: decoracionTarjeta(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Text('¿Le cuesta leer la pantalla?',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ),
            SwitchListTile(
              value: preferencias.letraGrande,
              onChanged: preferencias.cambiarLetraGrande,
              activeThumbColor: Colores.verde,
              title: const Text('Letra grande', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Agranda todos los textos de la aplicación.'),
              secondary: const Icon(Icons.format_size_rounded, color: Colores.verde),
            ),
            SwitchListTile(
              value: preferencias.altoContraste,
              onChanged: preferencias.cambiarAltoContraste,
              activeThumbColor: Colores.verde,
              title: const Text('Alto contraste', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Fondo blanco y bordes marcados, sin figuras de adorno.'),
              secondary: const Icon(Icons.contrast_rounded, color: Colores.verde),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Text('La aplicación recuerda cómo lo dejó.',
                  style: TextStyle(color: Colores.apagado, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.icon, required this.color, required this.title, required this.body});
  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: decoracionTarjeta(color: const Color(0xFFF9F8F4)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(body, style: const TextStyle(color: Colores.apagado)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Flecha extends StatelessWidget {
  const _Flecha({required this.icon, required this.color, required this.label, required this.text});
  final IconData icon;
  final Color color;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(TextSpan(children: [
            TextSpan(text: label, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
            TextSpan(text: text),
          ])),
        ),
      ],
    );
  }
}
