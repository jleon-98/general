# Docker: CMD vs ENTRYPOINT

## 1. CMD
Define el **comando por defecto** que ejecutará el contenedor.

- Si ejecutas `docker run` sin argumentos, utiliza el CMD.
- Si proporcionas argumentos en `docker run`, sustituyes el CMD completo.

```dockerfile
FROM ubuntu:24.04
CMD ["echo", "Hola mundo"]
```

```bash
docker run mi-imagen
# Ejecuta: echo "Hola mundo"

docker run mi-imagen ls /
# Ejecuta: ls /
```

## 2. ENTRYPOINT
Define el **ejecutable principal** del contenedor.

- El ejecutable queda establecido.
- Los argumentos que proporcionas en `docker run` se pasan a ese ejecutable.

```dockerfile
FROM ubuntu:24.04
ENTRYPOINT ["echo"]
```

```bash
docker run mi-imagen
# Ejecuta: echo

docker run mi-imagen "Hola mundo"
# Ejecuta: echo "Hola mundo"
```

## 3. ENTRYPOINT + CMD
Se utilizan conjuntamente:

- `ENTRYPOINT`: define el ejecutable.
- `CMD`: define los argumentos por defecto que recibe ese ejecutable.
- Los argumentos proporcionados en `docker run` sustituyen los argumentos de CMD, pero mantienen el ENTRYPOINT.

```dockerfile
FROM ubuntu:24.04
ENTRYPOINT ["python"]
CMD ["app.py"]
```

```bash
docker run mi-imagen
# Ejecuta: python app.py

docker run mi-imagen test.py
# Ejecuta: python test.py
```

## 4. Resumen

| Configuración | Función | Comportamiento de docker run |
|---|---|---|
| Solo CMD | Comando por defecto | Los argumentos sustituyen el comando completo |
| Solo ENTRYPOINT | Ejecutable fijo | Los argumentos se pasan al ejecutable |
| Ambos | Ejecutable + argumentos por defecto | Los argumentos sustituyen CMD, pero mantienen ENTRYPOINT |

## 5. Sobrescribir ENTRYPOINT

También puedes cambiar el ENTRYPOINT desde `docker run` utilizando `--entrypoint`:

```bash
docker run --entrypoint bash mi-imagen
```

Esto sustituye el ejecutable definido en el Dockerfile.

> **Regla para recordar:** CMD define qué se ejecuta por defecto. ENTRYPOINT define el ejecutable principal. Si utilizas ambos, CMD proporciona los argumentos predeterminados de ENTRYPOINT.

**Nota:** Estos ejemplos utilizan la forma exec (sintaxis JSON con corchetes). La forma shell tiene algunas diferencias de comportamiento.