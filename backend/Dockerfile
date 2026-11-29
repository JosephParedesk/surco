# Imagen del servidor de Surco.
#
# Render no tiene entorno nativo de Java: los servicios en JVM se despliegan con Docker. Se
# compila en dos etapas para que la imagen final lleve solo el jar y una JRE, y no Maven entero
# ni el código fuente.

# --- Etapa 1: compilar el jar -------------------------------------------------------------
FROM eclipse-temurin:21-jdk AS construccion
WORKDIR /obra

# El wrapper y el pom van primero y solos: mientras no cambien, Docker reaprovecha la capa de
# dependencias y una compilación que solo tocó código no vuelve a bajar medio Maven Central.
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./

# El repositorio se edita en Windows y mvnw queda con fin de línea CRLF. En Linux eso da
# "bad interpreter: No such file or directory" y la imagen ni siquiera empieza a compilar.
RUN sed -i 's/\r$//' mvnw && chmod +x mvnw

RUN ./mvnw -B dependency:go-offline

COPY src/ src/
# Las pruebas corren antes de subir el código; repetirlas aquí solo gasta minutos de compilación.
RUN ./mvnw -B clean package -DskipTests

# --- Etapa 2: la imagen que se ejecuta ----------------------------------------------------
FROM eclipse-temurin:21-jre
WORKDIR /app

# Sin esto el proceso corre como root dentro del contenedor.
RUN useradd --system --no-create-home --uid 10001 surco

COPY --from=construccion /obra/target/*.jar app.jar
USER surco

# El plan gratuito da 512 MB de memoria. Sin un límite explícito la JVM calcula el montón a
# partir de la memoria que ve, se pasa, y el contenedor muere por falta de memoria al rato de
# estar arriba. El recolector serial y una pila más pequeña también ahorran en un servicio con
# poca concurrencia como este.
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=70 -XX:+UseSerialGC -Xss512k"

# Informativo: el puerto real lo pone el alojamiento en la variable PORT.
EXPOSE 8081

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
