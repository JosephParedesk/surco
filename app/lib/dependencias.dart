import 'package:http/http.dart' as http;

import 'data/api/admin_api.dart';
import 'data/api/catalogo_api.dart';
import 'data/api/cliente_api.dart';
import 'data/api/monitoreo_api.dart';
import 'data/api/precios_api.dart';
import 'data/api/sesion_api.dart';
import 'data/local/almacen_preferencias.dart';
import 'data/local/avisos_firebase.dart';
import 'data/local/identidad_dispositivo.dart';
import 'domain/gateways/almacen_local.dart';
import 'domain/usecase/administrar_cuentas.dart';
import 'domain/usecase/borrar_precio.dart';
import 'domain/usecase/consultar_catalogo.dart';
import 'domain/usecase/consultar_precios.dart';
import 'domain/usecase/corregir_precio.dart';
import 'domain/usecase/crear_cuenta.dart';
import 'domain/usecase/crear_producto.dart';
import 'domain/usecase/iniciar_sesion.dart';
import 'domain/usecase/precios_sin_senal.dart';
import 'domain/usecase/registrar_precio.dart';
import 'domain/usecase/registrar_uso.dart';
import 'estado/estado_precios.dart';
import 'estado/preferencias.dart';

/// Abre el almacenamiento del celular y devuelve los ajustes que el productor dejó puestos.
///
/// De paso prende los avisos de precio y vuelve a suscribir los productos seguidos; si Firebase
/// no está configurado, [AvisosFirebase.prender] devuelve null y la aplicación sigue igual, solo
/// que los avisos únicamente se ven adentro.
Future<Preferencias> crearPreferencias() async {
  final preferencias = Preferencias(
    almacen: await AlmacenPreferencias.abrir(),
    avisos: await AvisosFirebase.prender(),
  );
  await preferencias.sincronizarAvisos();
  return preferencias;
}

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
  // Donde se guarda la sesión es donde vive también el identificador de la instalación, la copia
  // del catálogo y los precios que esperan señal (HU-12).
  final guardado = almacen ?? preferencias?.almacen;
  final catalogo = CatalogoApi(api, guardado);
  return EstadoPrecios(
    consultarCatalogo: ConsultarCatalogo(catalogo),
    consultarPrecios: ConsultarPrecios(precios),
    registrarPrecio: RegistrarPrecio(precios),
    corregirPrecio: CorregirPrecio(precios),
    borrarPrecio: BorrarPrecio(precios),
    crearProducto: CrearProducto(catalogo),
    iniciarSesion: IniciarSesion(sesiones),
    crearCuenta: CrearCuenta(sesiones),
    administrarCuentas: AdministrarCuentas(AdminApi(api)),
    sinSenal: guardado == null ? null : PreciosSinSenal(precios, guardado),
    uso: RegistrarUso(
      MonitoreoApi(api),
      dispositivo: IdentidadDispositivo.de(guardado),
      reloj: reloj,
    ),
    almacen: guardado,
    reloj: reloj,
  );
}
