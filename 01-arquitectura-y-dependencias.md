# MultiStack Docker Lab --- Arquitectura y dependencias

## 1. Objetivo de la aplicación

MultiStack Docker Lab es una aplicación web de laboratorio para probar
la comunicación HTTP entre varios servicios backend escritos en
tecnologías diferentes.

Desde una interfaz web se envía una petición a uno de cuatro backends:

-   Node.js (JavaScript).
-   Python (Flask).
-   PowerShell 7.
-   Java 21.

Cada backend recibe datos JSON y devuelve una respuesta JSON con
información del runtime, su versión, el hostname del contenedor, los
datos recibidos y la fecha de procesamiento.

La aplicación sirve para practicar Docker, construcción de imágenes,
redes entre contenedores, puertos, healthchecks, logs y distintos
runtimes. No despliega aplicaciones ni administra Kubernetes.

## 2. Estructura del proyecto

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

Cada carpeta de servicio tiene su propio contexto de construcción. Por
ejemplo, si Compose construye con `build: ./python-api`, el contexto es
`python-api/`. Las instrucciones `COPY` de ese Dockerfile solo pueden
acceder a archivos dentro de ese contexto.

## 3. Arquitectura

La aplicación está formada por cinco contenedores:

1.  `web`: Nginx sirve la interfaz web y actúa como proxy inverso.
2.  `node-api`: API Node.js.
3.  `python-api`: API Python con Flask.
4.  `powershell-api`: API PowerShell 7.
5.  `java-api`: API Java 21.

Flujo general:

``` text
Navegador
   |
   | HTTP :8080 (host)
   v
web / Nginx (:80)
   |
   +---- /api/node/       ---> node-api:3000
   |
   +---- /api/python/     ---> python-api:5000
   |
   +---- /api/powershell/ ---> powershell-api:8083
   |
   +---- /api/java/       ---> java-api:8084
```

El navegador solo necesita conocer la dirección de Nginx. Los backends
se localizan mediante los nombres de servicio de Docker Compose en la
red interna de Docker.

## 4. Responsabilidad de cada componente

### 4.1 Web: HTML, CSS y JavaScript

Archivos:

-   `index.html`: estructura de la interfaz, formulario y paneles de
    resultados.
-   CSS incluido en la interfaz: presentación visual.
-   JavaScript incluido en la interfaz: validación, comprobaciones de
    estado y llamadas HTTP.

El JavaScript prepara un objeto JSON con los datos del formulario y
realiza una petición `POST` a la ruta correspondiente. También consulta
los endpoints `/health` de los backends para mostrar si están
disponibles.

El código JavaScript se ejecuta en el navegador; no requiere Node.js en
el contenedor web.

### 4.2 Nginx

Imagen prevista: `nginx:1.27-alpine`.

Responsabilidades:

-   Servir `index.html`.
-   Leer la configuración `nginx.conf`.
-   Escuchar en el puerto interno 80.
-   Reenviar las peticiones `/api/...` al backend correspondiente.

Rutas y destinos:

  Ruta recibida        Destino interno
  -------------------- -----------------------
  `/api/node/`         `node-api:3000`
  `/api/python/`       `python-api:5000`
  `/api/powershell/`   `powershell-api:8083`
  `/api/java/`         `java-api:8084`

### 4.3 Node.js

Imagen prevista: `node:22-alpine`.

Archivos:

-   `server.js`: servidor HTTP.
-   `package.json`: metadatos del proyecto.

El servicio utiliza el módulo nativo `node:http`; no tiene dependencias
npm externas.

`package.json` configura el proyecto como módulo ES mediante
`"type": "module"`. Por tanto, el código utiliza `import`, no
`require()`.

Requisitos:

  Elemento               Valor
  ---------------------- ------------------
  Runtime                Node.js 22
  Puerto                 3000
  Dirección de escucha   `0.0.0.0`
  Salud                  `GET /health`
  Procesamiento          `POST /process`
  Proceso                `node server.js`

El healthcheck de Compose utiliza `fetch`, disponible de forma nativa en
Node.js 22.

### 4.4 Python

Imagen prevista: `python:3.12-slim`.

Archivos:

-   `app.py`: aplicación Flask.
-   `requirements.txt`: dependencias Python.

Contenido actual de `requirements.txt`:

``` text
Flask==3.1.0
```

Dependencias directas:

  Librería     Versión Uso
  ---------- --------- ---------------------------------
  Flask          3.1.0 Servidor web y gestión de rutas

Pip instalará también las dependencias transitivas requeridas por Flask.

El código utiliza módulos incluidos en Python:

-   `os`
-   `socket`
-   `datetime`
-   `timezone`

No se instalan por separado.

Requisitos:

  Elemento               Valor
  ---------------------- -----------------
  Python                 3.12
  Flask                  3.1.0
  Puerto                 5000
  Dirección de escucha   `0.0.0.0`
  Salud                  `GET /health`
  Procesamiento          `POST /process`
  Proceso                `python app.py`

Variables de entorno recomendadas por la configuración del proyecto:

-   `PYTHONDONTWRITEBYTECODE=1`: evita generar archivos `.pyc`.
-   `PYTHONUNBUFFERED=1`: evita el buffering de la salida estándar y
    facilita consultar logs.

### 4.5 PowerShell

Imagen prevista: `mcr.microsoft.com/powershell:7.4-ubuntu-22.04`.

Archivo:

-   `server.ps1`: servidor HTTP.

El servicio utiliza PowerShell 7 y la clase .NET
`System.Net.HttpListener`. No necesita módulos externos de PowerShell.

Elementos utilizados:

  Clase o comando             Uso
  --------------------------- -----------------------------
  `System.Net.HttpListener`   Servidor HTTP
  `System.IO.StreamReader`    Lectura del cuerpo HTTP
  `ConvertFrom-Json`          Conversión de JSON a objeto
  `ConvertTo-Json`            Conversión de objeto a JSON
  `System.Text.Encoding`      Codificación UTF-8
  `System.DateTime`           Fecha y hora

Requisitos:

  Elemento               Valor
  ---------------------- --------------------------------
  PowerShell             7.4
  Sistema base           Ubuntu 22.04
  Puerto                 8083
  Dirección de escucha   `http://+:8083/`
  Salud                  `GET /health`
  Procesamiento          `POST /process`
  Proceso                `pwsh` ejecutando `server.ps1`

No debe confundirse con Windows PowerShell 5.1. El código está pensado
para PowerShell 7 en Linux.

### 4.6 Java

Imágenes previstas:

-   Compilación: `eclipse-temurin:21-jdk`.
-   Ejecución: `eclipse-temurin:21-jre`.

Archivo:

-   `Main.java`.

No utiliza Maven, Gradle ni librerías externas. Usa clases incluidas en
Java:

  Paquete                    Uso
  -------------------------- -----------------------
  `com.sun.net.httpserver`   Servidor HTTP
  `java.net`                 Direcciones y puertos
  `java.nio.charset`         Codificación UTF-8
  `java.time`                Fecha y hora

Requisitos:

  Elemento               Valor
  ---------------------- -----------------
  Java                   21
  Compilador             `javac`
  Ejecutor               `java`
  Puerto                 8084
  Dirección de escucha   `0.0.0.0`
  Salud                  `GET /health`
  Procesamiento          `POST /process`

El enfoque recomendado para practicar es multi-stage build: compilar
`Main.java` en una etapa con JDK y copiar `Main.class` a una etapa final
con JRE.

## 5. Contrato HTTP común

Los cuatro backends exponen las mismas rutas:

  -----------------------------------------------------------------------
  Método                  Ruta                    Función
  ----------------------- ----------------------- -----------------------
  GET                     `/health`               Devuelve información de
                                                  salud del servicio

  POST                    `/process`              Recibe JSON y devuelve
                                                  el resultado del
                                                  procesamiento
  -----------------------------------------------------------------------

Ejemplo de cuerpo JSON:

``` json
{
  "name": "Kubernetes Lab",
  "operation": "Diagnóstico",
  "message": "Comprueba que el servicio está operativo",
  "clientTimestamp": "2026-12-14T..."
}
```

Cada backend devuelve una respuesta JSON que identifica el runtime, la
versión, el hostname del contenedor, los datos recibidos y la fecha de
procesamiento.

## 6. Docker Compose y red

El archivo `compose.yaml` define los cinco servicios y sus parámetros de
ejecución.

Puertos internos:

  Servicio           Puerto
  ---------------- --------
  web / Nginx            80
  node-api             3000
  python-api           5000
  powershell-api       8083
  java-api             8084

El puerto publicado hacia el host es `8080:80` para la web. Los backends
se comunican con Nginx por la red interna de Compose y no necesitan
publicar sus puertos en el host.

Los servicios tienen healthchecks para comprobar sus endpoints de salud.
`depends_on` puede establecer orden de arranque, pero no garantiza por
sí solo que un backend esté saludable salvo que se configure una
condición de salud adecuada.

La configuración actual solicita `linux/amd64` mediante
`platform: linux/amd64`, incluso si la construcción se realiza desde un
Mac Apple Silicon. Esto puede implicar emulación si el host es ARM64.

## 7. Resumen de versiones

  Componente         Imagen / versión
  ------------------ -------------------------------------------------
  Nginx              `nginx:1.27-alpine`
  Node.js            `node:22-alpine`
  Python             `python:3.12-slim`
  Flask              `3.1.0`
  PowerShell         `mcr.microsoft.com/powershell:7.4-ubuntu-22.04`
  Java compilación   `eclipse-temurin:21-jdk`
  Java ejecución     `eclipse-temurin:21-jre`

Estas versiones corresponden a la configuración del proyecto descrita en
esta wiki. Para reproducibilidad estricta en el tiempo, se pueden fijar
también los tags de parche o los digests de las imágenes.
