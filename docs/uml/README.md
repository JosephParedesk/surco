# Diagramas UML

Fuente de las figuras UML de la monografía, en [PlantUML](https://plantuml.com). Cada `.puml` es un
diagrama; `estilo.iuml` es el estilo común (Times New Roman, blanco y negro, APA 7) y no se renderiza solo.

Para regenerar los PNG en `png/` (requiere Java 21, el mismo del backend; PlantUML trae Graphviz en Windows):

```
java -DPLANTUML_LIMIT_SIZE=16384 -jar plantuml.jar -charset UTF-8 -tpng -o png *.puml
```

Con `-tsvg` en vez de `-tpng` salen en vectorial. Versión usada: PlantUML 1.2026.8.

| Archivo | Diagrama |
|---|---|
| `01-casos-de-uso` | Casos de uso |
| `02-clases-catalogo-precios` | Clases del dominio: catálogo y precios |
| `03-clases-usuarios` | Clases del dominio: usuarios y cuentas |
| `04a-puertos-precios` | Casos de uso y puertos: catálogo y precios |
| `04b-puertos-usuarios` | Casos de uso y puertos: cuentas y sesión |
| `04c-monitoreo` | Clases y puertos: monitoreo y calificaciones |
| `05a-clases-flutter-catalogo` | Clases del cliente Flutter: catálogo y precios |
| `05b-clases-flutter-vista` | Clases del cliente Flutter: estadística, sesión y monitoreo |
| `06-paquetes` | Paquetes (arquitectura limpia) |
| `07-componentes` | Componentes |
| `08-despliegue` | Despliegue del piloto (Render, Neon, Vercel) |
| `09-secuencia-registrar` | Secuencia: registrar un precio |
| `10-secuencia-iniciar-sesion` | Secuencia: iniciar sesión |
| `11-entidad-relacion` | Modelo entidad-relación (Flyway V1 a V7) |

Si cambia el dominio, se actualiza el `.puml` en el mismo commit que el código.
