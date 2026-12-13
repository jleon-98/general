# MultiStack Docker Lab

Proyecto original para practicar Docker Compose, runtimes distintos y, después, Kubernetes/Kagent.

Contenedores:
- `web`: HTML/CSS/JavaScript servido por Nginx.
- `node-api`: Node.js.
- `python-api`: Python + Flask.
- `powershell-api`: PowerShell 7 + HttpListener.
- `java-api`: Java 21 + JDK HttpServer.

## Ejecutar en Mac
Requiere Docker Desktop y Docker Compose v2.

```bash
docker compose up --build -d
docker compose ps
```

Abre http://localhost:8080. El formulario permite enviar un payload a cada backend y muestra la respuesta JSON. El panel consulta la salud de cada servicio.

Las imágenes se construyen como `linux/amd64` para coincidir con los nodos amd64 de tu laboratorio. En Apple Silicon se utilizará emulación.

## Inspección
```bash
docker compose logs -f
docker compose exec node-api node --version
docker compose exec python-api python --version
docker compose exec powershell-api pwsh -NoLogo -Command '$PSVersionTable.PSVersion'
docker compose exec java-api java -version
```

## Endpoints vía Nginx
- `GET /api/{node,python,powershell,java}/health`
- `POST /api/{node,python,powershell,java}/process`

## Operaciones
```bash
docker compose restart python-api
docker compose stop powershell-api
docker compose start powershell-api
docker compose down
```

No despliega nada en tu clúster automáticamente. El proyecto queda preparado para separar cada servicio en Deployments/Services de Kubernetes.

## Licencia
Código original del proyecto bajo MIT. Las imágenes base y dependencias conservan sus licencias propias. No se ha copiado una plantilla HTML de terceros.
