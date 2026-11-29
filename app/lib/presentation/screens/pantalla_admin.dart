import 'package:flutter/material.dart';

import 'package:surco/domain/model/cuenta_resumen.dart';
import 'package:surco/domain/usecase/administrar_cuentas.dart';
import 'package:surco/estado/estado_precios.dart';
import 'package:surco/ui/formatos.dart';
import 'package:surco/ui/tema.dart';
import 'package:surco/ui/widgets/autorizacion_datos.dart';
import '../widgets/boton_grande.dart';

/// Lo que puede hacer el equipo del proyecto y nadie más.
///
/// Solo aparece para las cuentas marcadas como administradoras. Quien decide eso es el servidor:
/// si responde que no, la pestaña no se muestra. Esconderla es comodidad, no seguridad.
class PantallaAdmin extends StatefulWidget {
  const PantallaAdmin({super.key, required this.estado});
  final EstadoPrecios estado;

  @override
  State<PantallaAdmin> createState() => _PantallaAdminState();
}

class _PantallaAdminState extends State<PantallaAdmin> {
  @override
  void initState() {
    super.initState();
    widget.estado.cargarCuentas();
  }

  Future<void> _crearCuenta() async {
    final creada = await showDialog<bool>(
      context: context,
      builder: (context) => _DialogoNuevaCuenta(estado: widget.estado),
    );
    if (creada == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Cuenta creada. Ya puede iniciar sesión.')));
    }
  }

  Future<void> _restablecer(CuentaResumen cuenta) async {
    final cambiada = await showDialog<bool>(
      context: context,
      builder: (context) => _DialogoClaveNueva(estado: widget.estado, cuenta: cuenta),
    );
    if (cambiada == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Contraseña nueva para ${cuenta.usuario.nombre}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = widget.estado;
    final cuentas = estado.cuentas;

    return RefreshIndicator(
      color: Colores.verde,
      onRefresh: estado.cargarCuentas,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Administración', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
          const Text('Solo para el equipo del proyecto.', style: TextStyle(color: Colores.apagado)),
          const SizedBox(height: 18),
          BotonGrande(
            icon: Icons.person_add_alt_1_rounded,
            title: 'Crear cuenta de un productor',
            subtitle: 'Con la autorización de datos firmada',
            color: Colores.verde,
            onTap: _crearCuenta,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text('Cuentas', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              ),
              if (cuentas != null)
                Text('${cuentas.length}',
                    style: const TextStyle(color: Colores.apagado, fontWeight: FontWeight.w700)),
            ],
          ),
          const Text('Deslice hacia abajo para actualizar.',
              style: TextStyle(color: Colores.apagado, fontSize: 13)),
          const SizedBox(height: 10),
          if (estado.errorCuentas != null)
            _Aviso(texto: estado.errorCuentas!, alReintentar: estado.cargarCuentas)
          else if (cuentas == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator(color: Colores.verde)),
            )
          else if (cuentas.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Todavía no hay cuentas creadas.', textAlign: TextAlign.center),
            )
          else
            for (final cuenta in cuentas)
              _TarjetaCuenta(cuenta: cuenta, alRestablecer: () => _restablecer(cuenta)),
        ],
      ),
    );
  }
}

class _TarjetaCuenta extends StatelessWidget {
  const _TarjetaCuenta({required this.cuenta, required this.alRestablecer});
  final CuentaResumen cuenta;
  final VoidCallback alRestablecer;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(cuenta.usuario.nombre,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              if (cuenta.esAdmin)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colores.verdeSuave,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('equipo',
                      style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800, color: Colores.verdeOscuro)),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(cuenta.usuario.telefono, style: const TextStyle(color: Colores.apagado)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _Dato(
                icono: cuenta.autorizoDatos ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded,
                color: cuenta.autorizoDatos ? Colores.verde : Colores.naranja,
                texto: cuenta.autorizoDatos ? 'Autorizó sus datos' : 'Sin autorización',
              ),
              _Dato(
                icono: Icons.event_rounded,
                color: Colores.apagado,
                texto: 'Desde ${formatearDia(cuenta.fechaCreacion)}',
              ),
              _Dato(
                icono: Icons.sell_rounded,
                color: Colores.apagado,
                texto: cuenta.precios == 1 ? '1 precio' : '${cuenta.precios} precios',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: Key('clave-${cuenta.usuario.id}'),
              onPressed: alRestablecer,
              icon: const Icon(Icons.key_rounded, size: 18),
              label: const Text('Contraseña nueva'),
              style: TextButton.styleFrom(foregroundColor: Colores.verde),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.color, required this.texto});
  final IconData icono;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 15, color: color),
        const SizedBox(width: 4),
        Text(texto, style: TextStyle(fontSize: 13, color: color)),
      ],
    );
  }
}

/// Crear la cuenta de un productor, en el taller y con él presente.
class _DialogoNuevaCuenta extends StatefulWidget {
  const _DialogoNuevaCuenta({required this.estado});
  final EstadoPrecios estado;

  @override
  State<_DialogoNuevaCuenta> createState() => _DialogoNuevaCuentaState();
}

class _DialogoNuevaCuentaState extends State<_DialogoNuevaCuenta> {
  final _nombre = TextEditingController();
  final _celular = TextEditingController();
  final _clave = TextEditingController();
  bool _firmo = false;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _celular.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    final error = await widget.estado.crearCuentaDeProductor(
      nombre: _nombre.text,
      telefono: _celular.text,
      clave: _clave.text,
      autorizacionFirmada: _firmo,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _enviando = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva cuenta', style: TextStyle(fontWeight: FontWeight.w900)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('admin-nombre'),
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Don Efraín'),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('admin-celular'),
              controller: _celular,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Celular', hintText: '300 123 4567'),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('admin-clave'),
              controller: _clave,
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                helperText: 'Mínimo 6 caracteres. Dígasela al productor.',
              ),
            ),
            AutorizacionDatos(
              marcada: _firmo,
              alCambiar: (valor) => setState(() => _firmo = valor),
              titulo: 'El productor firmó la autorización',
              detalle: 'La autorización se recoge firmada en papel, con la persona presente. '
                  'Esta casilla deja la constancia.',
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!,
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(
          key: const Key('admin-guardar'),
          onPressed: _enviando || !_firmo ? null : _guardar,
          child: Text(_enviando ? 'Un momento...' : 'Crear'),
        ),
      ],
    );
  }
}

/// Contraseña nueva para quien olvidó la suya.
class _DialogoClaveNueva extends StatefulWidget {
  const _DialogoClaveNueva({required this.estado, required this.cuenta});
  final EstadoPrecios estado;
  final CuentaResumen cuenta;

  @override
  State<_DialogoClaveNueva> createState() => _DialogoClaveNuevaState();
}

class _DialogoClaveNuevaState extends State<_DialogoClaveNueva> {
  final _clave = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    final error = await widget.estado.restablecerClave(cuenta: widget.cuenta, clave: _clave.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _enviando = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Contraseña nueva', style: TextStyle(fontWeight: FontWeight.w900)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Para ${widget.cuenta.usuario.nombre} (${widget.cuenta.usuario.telefono}).',
              style: const TextStyle(color: Colores.apagado)),
          const SizedBox(height: 12),
          TextField(
            key: const Key('clave-nueva'),
            controller: _clave,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _guardar(),
            decoration: const InputDecoration(
              labelText: 'Contraseña',
              helperText: 'Mínimo 6 caracteres. Dígasela al productor.',
            ),
          ),
          const SizedBox(height: 8),
          const Text('También desbloquea la cuenta si quedó bloqueada por intentos fallidos.',
              style: TextStyle(fontSize: 12, color: Colores.apagado)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!,
                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _enviando || _clave.text.length < AdministrarCuentas.largoMinimoClave
              ? null
              : _guardar,
          child: Text(_enviando ? 'Un momento...' : 'Cambiar'),
        ),
      ],
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto, required this.alReintentar});
  final String texto;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 44, color: Colores.apagado),
          const SizedBox(height: 10),
          Text(texto, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          FilledButton(onPressed: alReintentar, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
