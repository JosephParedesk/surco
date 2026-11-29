import '../gateways/repositorio_catalogo.dart';
import '../model/catalogo.dart';

/// HU-14: la app trae el catálogo del servidor, ya no lo tiene fijo en el código.
class ConsultarCatalogo {
  const ConsultarCatalogo(this._catalogo);
  final RepositorioCatalogo _catalogo;

  Future<Catalogo> ejecutar() => _catalogo.consultar();
}
