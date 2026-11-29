import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:surco/domain/model/catalogo.dart';
import 'package:surco/domain/model/error_app.dart';
import 'package:surco/domain/model/producto.dart';
import 'package:surco/domain/model/registro_precio.dart';
import 'package:surco/estado/estado_precios.dart';
import 'package:surco/ui/formatos.dart';
import 'package:surco/ui/iconos_producto.dart';
import 'package:surco/ui/imagen_nitida.dart';
import 'package:surco/ui/tema.dart';
import 'package:surco/ui/tendencia_visual.dart';
import 'package:surco/ui/widgets/boton_chip.dart';
import 'package:surco/ui/widgets/insignia_tendencia.dart';

import '../emojis.dart';

/// Registro de precio en tres pasos: producto, mercado y precio.
class PantallaRegistro extends StatefulWidget {
  const PantallaRegistro({super.key, required this.estado, required this.onInicio});
  final EstadoPrecios estado;
  final VoidCallback onInicio;

  @override
  State<PantallaRegistro> createState() => _EstadoPantallaRegistro();
}

class _EstadoPantallaRegistro extends State<PantallaRegistro> {
  int _paso = 0;
  String _busqueda = '';
  Categoria? _categoria;
  Producto? _producto;
  Mercado? _mercado;
  Unidad? _unidad;
  Tendencia? _tendencia;
  final _precio = TextEditingController();
  final _nombreProducto = TextEditingController();
  bool _creandoProducto = false;
  String? _emojiElegido;
  bool _guardando = false;
  RegistroPrecio? _guardado;

  /// HU-12: no había señal y el precio quedó en el celular, esperando para salir solo.
  bool _guardadoSinSenal = false;

  @override
  void dispose() {
    _precio.dispose();
    _nombreProducto.dispose();
    super.dispose();
  }

  Catalogo get _catalogo => widget.estado.catalogo;

  List<Producto> get _productosFiltrados => _catalogo.buscar(_busqueda, categoria: _categoria);

  /// Emoji propuesto para el producto nuevo; el productor puede cambiarlo.
  String get _emojiSugerido =>
      _emojiElegido ?? widget.estado.sugerirEmoji(_nombreProducto.text, _categoriaNueva);

  Categoria get _categoriaNueva => _categoria ?? _catalogo.categorias.first;

  Future<void> _agregarRegistro() async {
    final precio = int.tryParse(_precio.text) ?? 0;
    if (precio <= 0 || _guardando) return;
    setState(() => _guardando = true);
    try {
      final registro = await widget.estado.guardarPrecio(
        producto: _producto!,
        mercado: _mercado!,
        unidad: _unidad!,
        precio: precio,
        tendencia: _tendencia,
      );
      if (mounted) {
        setState(() {
          _guardado = registro;
          _guardadoSinSenal = registro == null;
        });
      }
    } on ErrorApp catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// HU-14: agrega el producto al catálogo compartido y sigue con el registro del precio.
  Future<void> _agregarProducto() async {
    if (_guardando) return;
    setState(() => _guardando = true);
    try {
      final producto = await widget.estado.agregarProducto(
        nombre: _nombreProducto.text,
        categoria: _categoriaNueva,
        unidadPorDefecto: _unidad ?? _catalogo.unidades.first,
        emoji: _emojiSugerido,
      );
      if (mounted) {
        setState(() {
          _producto = producto;
          _unidad = producto.unidadPorDefecto;
          _creandoProducto = false;
          _paso = 1;
        });
      }
    } on ErrorApp catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _reiniciar() => setState(() {
        _paso = 0;
        _creandoProducto = false;
        _emojiElegido = null;
        _nombreProducto.clear();
        _busqueda = '';
        _categoria = null;
        _producto = null;
        _mercado = null;
        _unidad = null;
        _tendencia = null;
        _precio.clear();
        _guardado = null;
        _guardadoSinSenal = false;
      });

  @override
  Widget build(BuildContext context) {
    final guardado = _guardado;
    if (guardado != null) return _exito(guardado);
    if (_guardadoSinSenal) return _exitoSinSenal();
    final esperando = widget.estado.preciosPendientes.length;
    final aviso = widget.estado.avisoSinSenal;
    return Column(
      children: [
        if (esperando > 0 || aviso != null)
          _AvisoSinSenal(
            texto: [
              if (esperando > 0)
                esperando == 1
                    ? '1 precio guardado en su celular espera señal para enviarse.'
                    : '$esperando precios guardados en su celular esperan señal para enviarse.',
              ?aviso,
            ].join(' '),
          ),
        Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: _Progreso(paso: _paso)),
        Expanded(
          child: _creandoProducto
              ? _formularioProducto()
              : switch (_paso) {
                  0 => _pasoProducto(),
                  1 => _pasoMercado(),
                  _ => _pasoPrecio(),
                },
        ),
        if (_paso > 0 && !_creandoProducto)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton.icon(
                onPressed: () => setState(() => _paso--),
                icon: const Icon(Icons.arrow_back, color: Colores.apagado),
                label: const Text('Volver atrás', style: TextStyle(color: Colores.apagado, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _pasoProducto() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('¿Qué producto vendió?', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar producto...'),
          onChanged: (v) => setState(() => _busqueda = v),
        ),
        const SizedBox(height: 12),
        FilaChips(children: [
          BotonChip(
              label: 'Todas',
              icono: figuraDeTodas,
              selected: _categoria == null,
              onTap: () => setState(() => _categoria = null)),
          for (final c in _catalogo.categorias)
            BotonChip(
              label: c.nombre,
              icono: figuraDeCategoria(c),
              selected: _categoria?.id == c.id,
              onTap: () => setState(() => _categoria = c),
            ),
        ]),
        const SizedBox(height: 12),
        if (_productosFiltrados.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Text(
                  _busqueda.trim().isEmpty
                      ? 'Todavía no hay productos en la lista.'
                      : 'No encontramos "${_busqueda.trim()}" en la lista.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                if (_busqueda.trim().isNotEmpty)
                  FilledButton.icon(
                    key: const Key('agregar-producto'),
                    style: FilledButton.styleFrom(backgroundColor: Colores.naranja, minimumSize: const Size.fromHeight(50)),
                    onPressed: () => setState(() {
                      _nombreProducto.text = _busqueda.trim();
                      _emojiElegido = null;
                      _creandoProducto = true;
                    }),
                    icon: const Icon(Icons.add),
                    label: Text('Agregar "${_busqueda.trim()}"',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ),
        for (final p in _productosFiltrados)
          _Opcion(
            leading: IconoProducto(producto: p, tamano: 30),
            title: p.nombre,
            subtitle: 'Suele venderse por ${p.unidadPorDefecto.singular}',
            onTap: () => setState(() {
              _producto = p;
              _unidad = p.unidadPorDefecto;
              _paso = 1;
            }),
          ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: widget.estado.cerrarSesion,
          icon: const Icon(Icons.logout, color: Colores.apagado),
          label: Text('Cerrar sesión (${widget.estado.usuarioActual?.nombre})', style: const TextStyle(color: Colores.apagado)),
        ),
      ],
    );
  }

  Widget _pasoMercado() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('¿Dónde lo vendió?', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        for (final m in _catalogo.mercados)
          _Opcion(
            title: m.nombre,
            onTap: () => setState(() {
              _mercado = m;
              _paso = 2;
            }),
          ),
      ],
    );
  }

  Widget _pasoPrecio() {
    final unidad = _unidad!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('¿En qué medida lo vende?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final u in _catalogo.unidades)
              BotonChip(
                  label: u.singular,
                  icono: figuraDeUnidad(u),
                  selected: u.id == unidad.id,
                  onTap: () => setState(() => _unidad = u)),
          ],
        ),
        const SizedBox(height: 20),
        Text('¿A qué precio vendió cada ${unidad.singular}?',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        TextField(
          key: const Key('precio'),
          controller: _precio,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          decoration: const InputDecoration(
            prefixText: '\$ ',
            prefixStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colores.texto),
            hintText: '0',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 6),
        const Text('Escriba solo números, sin puntos ni comas.', style: TextStyle(fontSize: 12, color: Colores.apagado)),
        const SizedBox(height: 20),
        const Text('Comparado con antes, el precio...', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final t in Tendencia.values) ...[
              Expanded(child: _BotonTendencia(tendencia: t, selected: _tendencia == t, onTap: () => setState(() => _tendencia = t))),
              if (t != Tendencia.values.last) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colores.verde,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: (int.tryParse(_precio.text) ?? 0) > 0 && !_guardando ? _agregarRegistro : null,
          icon: const Icon(Icons.check),
          label: Text(_guardando ? 'Guardando...' : 'Guardar precio',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }

  /// HU-14: formulario para agregar un producto que no está en la lista.
  Widget _formularioProducto() {
    final unidadElegida = _unidad ?? _catalogo.unidades.first;
    final nombreValido = _nombreProducto.text.trim().length >= 3;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Agregar un producto', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const Text('Quedará disponible para todos los productores.', style: TextStyle(color: Colores.apagado)),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Si el nombre que escribió ya tiene dibujo propio, se le muestra ese.
            if (imagenDe(_nombreProducto.text) case final dibujo?)
              ImagenNitida(dibujo, lado: 46)
            else
              Icon(figuraDeEmoji(_emojiSugerido, categoria: _categoriaNueva).$1,
                  size: 46, color: figuraDeEmoji(_emojiSugerido, categoria: _categoriaNueva).$2),
            const SizedBox(width: 14),
            Expanded(
              child: TextField(
                key: const Key('nombre-producto'),
                controller: _nombreProducto,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Nombre del producto'),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text('Le propusimos un ícono. Toque otro si prefiere.',
            style: TextStyle(fontSize: 12, color: Colores.apagado)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final emoji in emojisDeProductos)
              _BotonEmoji(
                emoji: emoji,
                selected: emoji == _emojiSugerido,
                onTap: () => setState(() => _emojiElegido = emoji),
              ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('¿De qué tipo es?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        FilaChips(children: [
          for (final c in _catalogo.categorias)
            BotonChip(
              label: c.nombre,
              icono: figuraDeCategoria(c),
              selected: _categoriaNueva.id == c.id,
              onTap: () => setState(() => _categoria = c),
            ),
        ]),
        const SizedBox(height: 20),
        const Text('¿Cómo suele venderlo?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final u in _catalogo.unidades)
              BotonChip(
                label: u.singular,
                icono: figuraDeUnidad(u),
                selected: u.id == unidadElegida.id,
                onTap: () => setState(() => _unidad = u),
              ),
          ],
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          key: const Key('guardar-producto'),
          style: FilledButton.styleFrom(
            backgroundColor: Colores.verde,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: nombreValido && !_guardando ? _agregarProducto : null,
          icon: const Icon(Icons.check),
          label: Text(_guardando ? 'Agregando...' : 'Agregar producto',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ),
        TextButton(
          onPressed: () => setState(() => _creandoProducto = false),
          child: const Text('Cancelar', style: TextStyle(color: Colores.apagado, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }

  Widget _exito(RegistroPrecio r) {
    const normal = TextStyle(fontSize: 16, color: Colores.apagado, height: 1.4);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 40),
        const CircleAvatar(
          radius: 40,
          backgroundColor: Colores.verdeSuave,
          child: Icon(Icons.celebration, size: 40, color: Colores.verde),
        ),
        const SizedBox(height: 20),
        const Text('¡Precio guardado!', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(style: normal, children: [
            const TextSpan(text: 'Gracias por compartir. Registró '),
            TextSpan(text: r.producto.nombre, style: const TextStyle(fontWeight: FontWeight.w800, color: Colores.texto)),
            const TextSpan(text: ' a '),
            TextSpan(text: formatearPrecio(r.precio), style: const TextStyle(fontWeight: FontWeight.w800, color: Colores.verdeOscuro)),
            TextSpan(text: ' por ${r.unidad.singular} en ${r.mercado.nombre}.'),
          ]),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colores.naranja, minimumSize: const Size.fromHeight(50)),
          onPressed: _reiniciar,
          child: const Text('Registrar otro precio', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: widget.onInicio,
          child: const Text('Volver al inicio', style: TextStyle(color: Colores.texto, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }

  /// HU-12: se guardó en el celular porque no había señal. Lo importante es que el productor sepa
  /// que no tiene que volver a escribirlo.
  Widget _exitoSinSenal() {
    const normal = TextStyle(fontSize: 16, color: Colores.apagado, height: 1.4);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 40),
        const CircleAvatar(
          radius: 40,
          backgroundColor: Colores.naranjaSuave,
          child: Icon(Icons.cloud_off, size: 40, color: Colores.naranja),
        ),
        const SizedBox(height: 20),
        const Text('Guardado en su celular',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(style: normal, children: [
            const TextSpan(text: 'Ahora no hay señal. Apenas vuelva, el precio de '),
            TextSpan(
                text: _producto?.nombre ?? '',
                style: const TextStyle(fontWeight: FontWeight.w800, color: Colores.texto)),
            const TextSpan(text: ' se envía solo. No tiene que volver a escribirlo.'),
          ]),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colores.naranja, minimumSize: const Size.fromHeight(50)),
          onPressed: _reiniciar,
          child: const Text('Registrar otro precio', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: widget.onInicio,
          child: const Text('Volver al inicio', style: TextStyle(color: Colores.texto, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

/// Franja que avisa cuántos precios esperan señal (HU-12).
class _AvisoSinSenal extends StatelessWidget {
  const _AvisoSinSenal({required this.texto});
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('aviso-sin-senal'),
      width: double.infinity,
      color: Colores.naranjaSuave,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.cloud_upload_outlined, color: Colores.naranja),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: const TextStyle(fontWeight: FontWeight.w700, color: Colores.texto))),
        ],
      ),
    );
  }
}

class _Progreso extends StatelessWidget {
  const _Progreso({required this.paso});
  final int paso;

  @override
  Widget build(BuildContext context) {
    const nombres = ['Producto', 'Mercado', 'Precio'];
    return Row(
      children: [
        for (var i = 0; i < nombres.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= paso ? Colores.verde : Colores.borde,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Text(nombres[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: i <= paso ? Colores.verdeOscuro : Colores.apagado,
                    )),
              ],
            ),
          ),
          if (i < nombres.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.title, required this.onTap, this.subtitle, this.leading});
  final String title;
  final String? subtitle;
  final Widget? leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: decoracionTarjeta(),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    if (subtitle != null) Text(subtitle!, style: const TextStyle(color: Colores.apagado)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward, color: Colores.verde),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonTendencia extends StatelessWidget {
  const _BotonTendencia({required this.tendencia, required this.selected, required this.onTap});
  final Tendencia tendencia;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = colorTendencia(tendencia);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: decoracionTarjeta(
          color: selected ? color.withValues(alpha: 0.12) : Colors.white,
          border: selected ? color : Colores.borde,
        ),
        child: Column(
          children: [
            Icon(tendencia.icon, color: color),
            Text(tendencia.label, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? color : Colores.texto)),
          ],
        ),
      ),
    );
  }
}

class _BotonEmoji extends StatelessWidget {
  const _BotonEmoji({required this.emoji, required this.selected, required this.onTap});

  /// El emoji es lo que se guarda en la base; en pantalla se muestra su figura de contorno.
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: decoracionTarjeta(
          color: selected ? Colores.verdeSuave : Colors.white,
          border: selected ? Colores.verde : Colores.borde,
        ),
        child: Icon(figuraDeEmoji(emoji).$1, size: 24, color: figuraDeEmoji(emoji).$2),
      ),
    );
  }
}
