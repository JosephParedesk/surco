import 'package:http/http.dart' as http;

import 'data/api/catalogo_api.dart';
import 'data/api/cliente_api.dart';
import 'data/api/metricas_api.dart';
import 'data/api/monitoreo_api.dart';
import 'data/api/precios_api.dart';
import 'data/api/sesion_api.dart';
import 'data/local/almacen_preferencias.dart';
import 'data/local/identidad_dispositivo.dart';
import 'domain/gateways/almacen_local.dart';
import 'domain/usecase/borrar_precio.dart';
import 'domain/usecase/consultar_catalogo.dart';
import 'domain/usecase/consultar_metricas.dart';
import 'domain/usecase/consultar_precios.dart';
import 'domain/usecase/corregir_precio.dart';
import 'domain/usecase/crear_cuenta.dart';
import 'domain/usecase/crear_producto.dart';
import 'domain/usecase/iniciar_sesion.dart';
import 'domain/usecase/registrar_precio.dart';
import 'domain/usecase/registrar_uso.dart';
import 'estado/estado_precios.dart';
import 'estado/preferencias.dart';

/// Abre el almacenamiento del navegador y devuelve los ajustes que el usuario dejó puestos.
///
/// Aquí no se prenden los avisos de precio: una notificación del navegador necesita otra
/// configuración de Firebase (clave VAPID y un service worker) que el proyecto no tiene, y
/// además tiene poco sentido avisarle a alguien que ya está mirando la pantalla. En la web los
/// avisos se ven dentro de la aplicación, como antes de la HU-13.
Future<Preferencias> crearPreferencias() async =>
    Preferencias(almacen: await AlmacenPreferencias.abrir());

/// Arma las capas: entrega a los casos de uso las implementaciones de sus gateways y devuelve el
/// estado que usan las pantallas. Equivale a ConfiguracionCasosDeUso del backend.
///
/// En las pruebas se pasa un [client] falso para no salir a la red.
///
/// [preferencias] se pasa cuando la app corre de verdad: de ahí sale la dirección del servidor
/// que el equipo haya puesto a mano y el almacenamiento donde queda guardada la sesión. En las
/// pruebas se omite y se usan [urlApi] y [almacen].
EstadoPrecios crearEstado({
  http.Client? client,
  String? urlApi,
  Preferencias? preferencias,
  AlmacenLocal? almacen,
  DateTime Function()? reloj,
}) {
  final api = ClienteApi(
    client: client,
    urlApi: urlApi,
    resolverUrl: preferencias == null
        ? null
        : () => preferencias.urlApi.isEmpty ? urlApiPorDefecto() : preferencias.urlApi,
  );
  final precios = PreciosApi(api);
  final sesiones = SesionApi(api);
  final catalogo = CatalogoApi(api);
  // Donde se guarda la sesión vive también el identificador de esta instalación del tablero.
  final guardado = almacen ?? preferencias?.almacen;
  return EstadoPrecios(
    consultarCatalogo: ConsultarCatalogo(catalogo),
    consultarPrecios: ConsultarPrecios(precios),
    registrarPrecio: RegistrarPrecio(precios),
    corregirPrecio: CorregirPrecio(precios),
    borrarPrecio: BorrarPrecio(precios),
    crearProducto: CrearProducto(catalogo),
    iniciarSesion: IniciarSesion(sesiones),
    crearCuenta: CrearCuenta(sesiones),
    consultarMetricas: ConsultarMetricas(MetricasApi(api)),
    uso: RegistrarUso(
      MonitoreoApi(api),
      dispositivo: IdentidadDispositivo.de(guardado),
      reloj: reloj,
    ),
    almacen: guardado,
    reloj: reloj,
  );
}
