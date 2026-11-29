/// Error con un mensaje listo para mostrarle al productor (los de la API ya vienen en español).
class ErrorApp implements Exception {
  const ErrorApp(this.message);
  final String message;

  @override
  String toString() => message;
}

/// No se llegó al servidor, o el servidor no pudo atender (error 5xx). Vale la pena intentar más tarde.
///
/// Se distingue del error común por el registro sin señal (HU-12): un precio que falla por esto se
/// queda guardado en el celular esperando señal; uno que el servidor rechaza (4xx) no va a pasar
/// nunca, por más veces que se mande.
class SinConexionException extends ErrorApp {
  const SinConexionException([super.message = 'No hay conexión con el servidor. Revise su internet e intente de nuevo.']);
}

/// El token dejó de servir: la app debe pedir iniciar sesión otra vez.
class SesionVencidaException extends ErrorApp {
  const SesionVencidaException() : super('Su sesión venció. Inicie sesión de nuevo.');
}

/// El servidor sabe quién es, pero no lo deja hacer eso.
///
/// Se distingue del error común porque el que llama suele querer reaccionar distinto: ante una
/// falla se muestra el mensaje, pero ante una falta de permiso lo que se hace es esconder la
/// sección, que es lo que pasa con el panel de monitoreo.
class SinPermisoException extends ErrorApp {
  const SinPermisoException(super.message);
}
