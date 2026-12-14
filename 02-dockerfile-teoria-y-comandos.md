# MultiStack Docker Lab --- Teoría y comandos Dockerfile

Esta wiki es una referencia para escribir desde cero los Dockerfile de
los servicios del laboratorio. No contiene los Dockerfile completos:
explica las instrucciones, conceptos y comandos necesarios para
construirlos y probarlos.

## 1. Estructura de trabajo

``` text
docker-multistack-lab/
├── compose.yaml
├── web/
│   ├── Dockerfile
│   ├── index.html
│   └── nginx.conf
├── node-api/
│   ├── Dockerfile
│   ├── package.json
│   └── server.js
├── python-api/
│   ├── Dockerfile
│   ├── requirements.txt
│   └── app.py
├── powershell-api/
│   ├── Dockerfile
│   └── server.ps1
└── java-api/
    ├── Dockerfile
    └── Main.java
```

Cada servicio tiene su propio Dockerfile. Docker Compose construye cada
imagen utilizando la carpeta del servicio como contexto.

## 2. Instrucciones Dockerfile

### `FROM`

Selecciona la imagen base sobre la que se construye la imagen.

``` dockerfile
FROM python:3.12-slim
```

Un Dockerfile puede tener varios `FROM`, por ejemplo, para construir una
aplicación en una etapa y ejecutarla en otra.

### `WORKDIR`

Establece el directorio de trabajo para las instrucciones posteriores,
como `RUN`, `COPY` y el proceso de ejecución.

``` dockerfile
WORKDIR /app
```

Si el directorio no existe, Docker lo crea.

### `COPY`

Copia archivos o directorios desde el contexto de construcción hacia la
imagen.

``` dockerfile
COPY app.py .
COPY requirements.txt .
```

El punto de destino representa el `WORKDIR` actual, si está definido.

El origen debe estar dentro del contexto de construcción. No se puede
copiar libremente un archivo situado fuera de ese contexto.

### `ADD`

Copia archivos y directorios y tiene funcionalidades adicionales, como
extraer determinados archivos comprimidos.

En general, prefiere `COPY` si no necesitas esas funcionalidades
adicionales.

### `RUN`

Ejecuta comandos durante la construcción de la imagen. Se utiliza para
instalar dependencias, crear directorios o preparar el entorno.

``` dockerfile
RUN pip install -r requirements.txt
```

Cada instrucción `RUN` puede generar una capa de imagen.

### `ENV`

Define variables de entorno que estarán disponibles para los procesos
que se ejecuten en el contenedor.

``` dockerfile
ENV PYTHONUNBUFFERED=1
```

Se utiliza para configurar el comportamiento de la aplicación o del
runtime.

### `ARG`

Define una variable disponible durante la construcción de la imagen.

``` dockerfile
ARG APP_VERSION=1.0
```

A diferencia de `ENV`, `ARG` no se convierte automáticamente en una
variable de entorno disponible en el contenedor en ejecución.

### `EXPOSE`

Documenta el puerto en el que el servicio espera recibir conexiones.

``` dockerfile
EXPOSE 5000
```

No publica por sí solo el puerto en el host. Para publicar un puerto se
utiliza `-p` con `docker run` o `ports` en Compose.

### `USER`

Selecciona el usuario con el que se ejecutarán las instrucciones
posteriores y, normalmente, el proceso del contenedor.

``` dockerfile
USER appuser
```

Es buena práctica ejecutar aplicaciones con un usuario sin privilegios
cuando sea posible.

### `CMD`

Define el comando por defecto que se ejecuta al iniciar el contenedor.

``` dockerfile
CMD ["python", "app.py"]
```

Puede ser reemplazado por argumentos indicados al ejecutar `docker run`.

### `ENTRYPOINT`

Define el ejecutable principal del contenedor.

``` dockerfile
ENTRYPOINT ["pwsh"]
```

Se puede combinar con `CMD`: `ENTRYPOINT` establece el ejecutable y
`CMD` puede proporcionar argumentos por defecto.

### `LABEL`

Añade metadatos a la imagen.

``` dockerfile
LABEL maintainer="equipo"
```

### `VOLUME`

Declara una ruta destinada a almacenar datos persistentes o a recibir un
montaje.

``` dockerfile
VOLUME /data
```

No es necesario declarar un volumen si el servicio no necesita persistir
datos.

### `HEALTHCHECK`

Define un comando que Docker ejecuta periódicamente para evaluar el
estado del contenedor.

``` dockerfile
HEALTHCHECK CMD ...
```

El comando debe comprobar realmente el servicio. No basta con comprobar
que el proceso existe si se quiere verificar que la aplicación responde.

### `SHELL`

Cambia el intérprete utilizado por las instrucciones `RUN` en formato
shell.

``` dockerfile
SHELL ["/bin/bash", "-c"]
```

No todas las imágenes incluyen Bash. En imágenes mínimas puede estar
disponible únicamente `/bin/sh`, o no existir ningún shell.

## 3. RUN, CMD y ENTRYPOINT: diferencias

  Instrucción    Cuándo se ejecuta           Uso
  -------------- --------------------------- ----------------------
  `RUN`          Durante el build            Instalar o preparar
  `CMD`          Al arrancar el contenedor   Comando por defecto
  `ENTRYPOINT`   Al arrancar el contenedor   Ejecutable principal

Ejemplo ilustrativo:

``` dockerfile
RUN pip install -r requirements.txt
CMD ["python", "app.py"]
```

La instalación ocurre al construir la imagen. La aplicación se inicia
cuando se crea el contenedor.

## 4. Sintaxis exec y shell

Se recomienda utilizar la forma JSON (*exec form*) para `CMD` y
`ENTRYPOINT`:

``` dockerfile
CMD ["node", "server.js"]
```

En lugar de depender de una shell:

``` dockerfile
CMD node server.js
```

La forma exec ejecuta el proceso directamente, facilita la gestión de
señales y evita depender de un shell para arrancar la aplicación.

## 5. COPY frente a ADD

  -----------------------------------------------------------------------
  `COPY`                              `ADD`
  ----------------------------------- -----------------------------------
  Copia archivos y directorios        Copia y ofrece funcionalidades
                                      adicionales

  Comportamiento más explícito        Puede extraer archivos comprimidos

  Opción preferida para copias        Úsalo cuando necesites sus
  normales                            funcionalidades específicas
  -----------------------------------------------------------------------

## 6. ARG frente a ENV

  -----------------------------------------------------------------------
  `ARG`                               `ENV`
  ----------------------------------- -----------------------------------
  Variable de construcción            Variable de entorno de la imagen

  Se utiliza durante el build         Está disponible en ejecución

  Útil para parametrizar la           Útil para configurar la aplicación
  construcción                        
  -----------------------------------------------------------------------

No introduzcas secretos en `ARG` o `ENV` pensando que quedan protegidos:
pueden quedar expuestos en metadatos o en la configuración de la imagen.
Para secretos de build utiliza los mecanismos específicos de BuildKit.

## 7. Contexto de construcción

Al ejecutar:

``` bash
docker build -t mi-api .
```

El punto (`.`) indica el contexto de construcción: el conjunto de
archivos que Docker puede utilizar durante el build.

Ejemplo: si ejecutas el comando dentro de `python-api/`, Docker puede
copiar `app.py` y `requirements.txt` desde esa carpeta.

El archivo `.dockerignore` permite excluir archivos del contexto, como
`.git`, archivos temporales, entornos virtuales o secretos locales.

## 8. Capas y caché de construcción

Las instrucciones que modifican el sistema de archivos, como `RUN` y
`COPY`, generan capas.

El orden de las instrucciones afecta a la caché. Una práctica habitual
es copiar primero los archivos de dependencias, instalarlas y después
copiar el código de la aplicación.

Así, si cambia el código pero no las dependencias, Docker puede
reutilizar la capa de instalación.

## 9. Usuario y permisos

Los contenedores suelen ejecutar como root si la imagen base no define
otro usuario.

Cuando sea posible:

1.  Crear un usuario dedicado.
2.  Asignarle permisos sobre los archivos necesarios.
3.  Cambiar a ese usuario con `USER`.
4.  Evitar ejecutar la aplicación con privilegios innecesarios.

Comprueba que el usuario puede leer el código y acceder a los
directorios que necesita.

## 10. Multi-stage builds

Un Dockerfile puede contener varias etapas `FROM`.

Se utiliza cuando una aplicación necesita herramientas para compilarse,
pero no necesita esas herramientas para ejecutarse.

Ejemplo conceptual:

``` dockerfile
FROM eclipse-temurin:21-jdk AS build
# Compilar la aplicación en esta etapa

FROM eclipse-temurin:21-jre
# Copiar el resultado compilado desde la etapa build
COPY --from=build /ruta/origen /ruta/destino
```

En Java, el JDK contiene el compilador `javac`; el JRE contiene el
entorno necesario para ejecutar la aplicación.

La etapa final puede ser más pequeña porque no incluye el compilador ni
otras herramientas de construcción.

## 11. Versiones y variantes de imágenes

Para este laboratorio se utilizan estas referencias:

  Servicio       Imagen
  -------------- -------------------------------------------------
  Nginx          `nginx:1.27-alpine`
  Node.js        `node:22-alpine`
  Python         `python:3.12-slim`
  PowerShell     `mcr.microsoft.com/powershell:7.4-ubuntu-22.04`
  Java build     `eclipse-temurin:21-jdk`
  Java runtime   `eclipse-temurin:21-jre`

Variantes importantes:

-   `alpine`: imagen basada en Alpine Linux, normalmente pequeña;
    utiliza musl en lugar de glibc.
-   `slim`: variante reducida de una imagen Debian.
-   `jdk`: incluye herramientas de desarrollo y compilación Java.
-   `jre`: incluye el entorno de ejecución Java, sin el compilador del
    JDK.

Un tag de versión mayor o menor no siempre fija el parche exacto. Para
builds reproducibles se pueden fijar versiones más específicas o
digests.

## 12. Arquitectura de CPU

El proyecto Compose solicita:

``` yaml
platform: linux/amd64
```

Esto fuerza la selección de imágenes AMD64. En un Mac con Apple Silicon
(ARM64), Docker Desktop puede utilizar emulación para ejecutar o
construir imágenes AMD64.

Si se elimina esa configuración, Docker puede seleccionar imágenes ARM64
nativas cuando estén disponibles. La arquitectura de las imágenes debe
ser compatible con el entorno donde se ejecutarán.

## 13. Comandos Docker: construir y consultar imágenes

Construir una imagen desde el directorio del servicio:

``` bash
docker build -t nombre-imagen .
```

Construir especificando el Dockerfile:

``` bash
docker build -f Dockerfile -t nombre-imagen .
```

Listar imágenes locales:

``` bash
docker image ls
```

Inspeccionar una imagen:

``` bash
docker image inspect nombre-imagen
```

Ver el historial de capas:

``` bash
docker history nombre-imagen
```

Eliminar una imagen:

``` bash
docker image rm nombre-imagen
```

## 14. Comandos Docker: ejecutar contenedores

Ejecutar en primer plano:

``` bash
docker run --rm nombre-imagen
```

Ejecutar en segundo plano:

``` bash
docker run -d --name mi-contenedor nombre-imagen
```

Publicar un puerto:

``` bash
docker run --rm -p 5000:5000 nombre-imagen
```

La sintaxis es `PUERTO_HOST:PUERTO_CONTENEDOR`.

Definir variables de entorno:

``` bash
docker run --rm -e MI_VARIABLE=valor nombre-imagen
```

Sobrescribir el comando por defecto:

``` bash
docker run --rm nombre-imagen comando argumento
```

Consultar contenedores activos:

``` bash
docker ps
```

Consultar todos los contenedores:

``` bash
docker ps -a
```

Ver logs:

``` bash
docker logs mi-contenedor
docker logs -f mi-contenedor
```

Ejecutar un comando dentro de un contenedor:

``` bash
docker exec -it mi-contenedor comando
```

Detener y eliminar:

``` bash
docker stop mi-contenedor
docker rm mi-contenedor
```

## 15. Comandos Docker Compose

Arrancar y construir todos los servicios:

``` bash
docker compose up --build -d
```

Consultar estado:

``` bash
docker compose ps
```

Ver logs de todos los servicios:

``` bash
docker compose logs -f
```

Ver logs de un servicio:

``` bash
docker compose logs -f python-api
```

Construir un servicio concreto:

``` bash
docker compose build python-api
```

Reconstruir sin utilizar la caché:

``` bash
docker compose build --no-cache python-api
```

Arrancar un servicio:

``` bash
docker compose start python-api
```

Detener un servicio:

``` bash
docker compose stop python-api
```

Reiniciar un servicio:

``` bash
docker compose restart python-api
```

Ejecutar un comando en un servicio:

``` bash
docker compose exec python-api python --version
```

Detener y eliminar los contenedores y la red del proyecto:

``` bash
docker compose down
```

`docker compose down -v` elimina también los volúmenes del proyecto. No
lo utilices si quieres conservar datos persistentes.

## 16. Pruebas HTTP

Comprobar el endpoint de salud de Python:

``` bash
curl http://localhost:5000/health
```

Enviar una petición de procesamiento:

``` bash
curl -X POST http://localhost:5000/process \
  -H "Content-Type: application/json" \
  -d '{"name":"prueba","message":"hola"}'
```

Adapta el puerto y el endpoint según el servicio y la forma en que lo
hayas publicado.

## 17. Checklist para cada Dockerfile

Antes de dar por terminado un servicio, comprueba:

-   [ ] La imagen base y la versión son correctas.
-   [ ] El contexto de construcción contiene los archivos necesarios.
-   [ ] El directorio de trabajo es adecuado.
-   [ ] Se han copiado los archivos necesarios.
-   [ ] Las dependencias están instaladas, si existen.
-   [ ] El proceso principal arranca correctamente.
-   [ ] La aplicación escucha en `0.0.0.0`, no solo en `127.0.0.1`.
-   [ ] El puerto interno es el esperado.
-   [ ] El contenedor puede ejecutar el proceso con permisos adecuados.
-   [ ] Los logs se escriben en stdout/stderr.
-   [ ] El endpoint `/health` responde.
-   [ ] El endpoint `/process` acepta y devuelve JSON.

## 18. Documentación oficial

-   Dockerfile reference: https://docs.docker.com/reference/dockerfile/
-   Docker build best practices:
    https://docs.docker.com/build/building/best-practices/
-   Docker build context:
    https://docs.docker.com/build/concepts/context/
-   Docker multi-stage builds:
    https://docs.docker.com/build/building/multi-stage/
-   Docker Compose: https://docs.docker.com/compose/
-   Node Docker Official Image: https://hub.docker.com/\_/node
-   Python Docker Official Image: https://hub.docker.com/\_/python
-   Nginx Docker Official Image: https://hub.docker.com/\_/nginx
-   Eclipse Temurin: https://hub.docker.com/\_/eclipse-temurin
-   PowerShell en Ubuntu:
    https://learn.microsoft.com/en-us/powershell/scripting/install/install-ubuntu
-   Flask installation:
    https://flask.palletsprojects.com/en/stable/installation/
