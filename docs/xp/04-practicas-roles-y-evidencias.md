# Prácticas XP, roles y evidencias

## Roles

| Rol XP | Quién | Qué hace |
|---|---|---|
| Cliente | Productores de los mercados de Valle Alto y Asocítricos DLM como representante | Escribe o valida historias, prioriza y acepta lo terminado |
| Programadores | Ana María Mendoza y Joseph Alejandro Paredes | Estiman, programan en pareja, escriben pruebas |
| Encargado de pruebas (*tester*) | Se turna cada iteración entre los dos | Prepara y corre las pruebas de aceptación con productores |
| Encargado de seguimiento (*tracker*) | Se turna cada iteración (el que no es *tester*) | Lleva la velocidad y el tablero; avisa si la iteración no se va a cumplir |
| Entrenador (*coach*) | Docente asesor del proyecto | Revisa que se sigan las prácticas; hace la demostración de fin de iteración |

## Valores

Comunicación, simplicidad, retroalimentación, valentía y respeto (Beck y Andres, 2004). En este proyecto se concretan así:
hablar con los productores en su lenguaje (comunicación), construir solo lo que pide la historia actual (simplicidad), mostrar
la app en el mercado cada iteración (retroalimentación), decir a tiempo cuando algo va atrasado (valentía) y tomar en serio
el conocimiento campesino (respeto).

## Prácticas y cómo se evidencian

| Práctica | Cómo se aplica | Evidencia verificable |
|---|---|---|
| Juego de la planificación | Al inicio de cada iteración se escogen historias según la velocidad | Acta corta de planificación (plantilla abajo); columna "Iteración" en `01-historias-de-usuario.md` |
| Entregas pequeñas | Una versión instalable cada 2 semanas | Etiquetas de versión en GitHub (`v1.1.0`, `v1.2.0`...); al subir la etiqueta, Actions compila el APK y lo publica en *Releases* |
| Metáfora del sistema | "La app es el tablero de precios de la plaza, pero en el bolsillo y escrito por los mismos campesinos" | Este documento |
| Diseño simple | Nada que no pida una historia; `DEUDA:` en el código marca los atajos conscientes | Código y comentarios |
| Pruebas (TDD) | Prueba primero, código después | Carpetas `app/test/`, `tablero/test/` y `backend/src/test/`; cada commit de funcionalidad trae su prueba |
| Refactorización | Mejorar el código sin cambiar su comportamiento, con las pruebas en verde | Commits que empiezan por `refactor:` |
| Programación en pareja | Obligatoria en sincronización, sesión y API; recomendada en el resto | Bitácora de parejas (abajo) y commits con `Co-authored-by:` |
| Propiedad colectiva | Cualquiera de los dos cambia cualquier archivo | Historial de Git con ambos autores en todas las carpetas |
| Integración continua | Varios commits pequeños al día; GitHub Actions corre análisis, pruebas y la compilación del APK y del tablero en cada push | Pestaña *Actions* del repositorio |
| Ritmo sostenible | Jornadas planeadas según la carga académica, sin maratones | Horas registradas en la bitácora |
| Cliente en el sitio | Visitas al mercado en cada iteración; contacto directo con Asocítricos | Actas de taller, fotos y listas de asistencia (el formato de Interacción Social las exige) |
| Estándar de código | `flutter_lints` + `flutter analyze` sin advertencias | `analysis_options.yaml`; el CI falla si hay advertencias |

## Tablero Scrumban

Columnas: **Por hacer → En diseño → En desarrollo → En prueba → Terminado**. Límite de trabajo en curso: **máximo 2 tarjetas por
persona** entre "En diseño" y "En prueba". Se puede usar GitHub Projects en el mismo repositorio: cada historia es un *issue*
y los commits la cierran con `Closes #número`, lo que deja la trazabilidad historia → código → prueba.

Una tarjeta pasa a **Terminado** solo si: tiene pruebas y pasan en el CI, se revisó en pareja y el cliente la aceptó (o se
agendó su aceptación en el siguiente taller).

## Convención de commits

```
feat(HU-08): registrar precio contra la API
test(HU-08): prueba de registro compartido entre dos usuarios
fix(HU-04): no permitir precio en cero
refactor: separar cliente HTTP de EstadoPrecios
docs: acta de planificación iteración 1
```

Los dos programan en el mismo computador, así que el autor se indica en cada commit. El repositorio tiene dos atajos
(configurados en `.git/config`, solo en este computador):

| Quién escribe el código | Comando | Autor | Coautor |
|---|---|---|---|
| Joseph | `git commit-joseph -m "feat(HU-08): ..."` | Joseph Paredes | Ana María Mendoza |
| Ana | `git commit-ana -m "feat(HU-08): ..."` | Ana María Mendoza | Joseph Paredes |

GitHub asocia cada commit al perfil por el correo, así que deben coincidir con los correos de las cuentas:
Ana `anitamigajas26@gmail.com` (AnitaMendoza2606) y Joseph `alejitoparedes2006@gmail.com` (JosephParedesk).
Si se configura el repositorio en otro computador, los atajos se crean así:

```bash
git config alias.commit-joseph 'commit --trailer "Co-authored-by: Ana María Mendoza Moreno <anitamigajas26@gmail.com>"'
git config alias.commit-ana 'commit --author="Ana María Mendoza Moreno <anitamigajas26@gmail.com>" --trailer "Co-authored-by: Joseph Paredes <alejitoparedes2006@gmail.com>"'
```

## Plantillas

### Acta de planificación de iteración

```
Iteración N — del __/__ al __/__
Velocidad de la iteración anterior: __ puntos
Historias comprometidas: HU-__ (__ pts), HU-__ (__ pts)  Total: __ pts
Tareas de ingeniería y responsable (pareja): ...
Riesgos: ...
```

### Bitácora de programación en pareja

| Fecha | Horas | Conductor | Navegante | Historia / tarea | Commits |
|---|---|---|---|---|---|
| | | | | | |

### Retrospectiva de fin de iteración

```
Iteración N — fecha
¿Qué funcionó?
¿Qué no funcionó?
¿Qué cambiamos en la próxima iteración?
Puntos planeados / terminados:
Retroalimentación de productores (textual):
```
