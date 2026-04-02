# PostgreSQL local con Docker Compose

Esta carpeta contiene la infraestructura minima para levantar una base de datos PostgreSQL local para desarrollo en macOS usando Docker Desktop.

## Archivos

- `docker-compose.yml`: define el servicio de PostgreSQL y el volumen persistente.
- `.env.example`: ejemplo de variables para nombre de base, usuario, contrasena y puerto publicado.

## Uso en macOS

1. Crear un archivo `.env` en esta misma carpeta tomando como referencia `.env.example`.
2. Desde `infra/`, levantar el servicio:

   ```sh
   docker compose up -d
   ```

3. Verificar el estado del contenedor:

   ```sh
   docker compose ps
   ```

4. Detener el servicio cuando ya no se necesite:

   ```sh
   docker compose down
   ```

## Conexion desde DBeaver

Usa estos valores como referencia al crear la conexion:

- Host: `localhost`
- Port: el valor de `POSTGRES_PORT`
- Database: el valor de `POSTGRES_DB`
- Username: el valor de `POSTGRES_USER`
- Password: el valor de `POSTGRES_PASSWORD`

No debes usar el nombre interno del servicio Docker para conectarte desde DBeaver en macOS; la conexion correcta es a traves de `localhost`.

## Estado inicial de la base

La base se crea vacia. Este Compose no monta scripts de inicializacion ni ejecuta automaticamente el esquema SQL del proyecto. La carga del esquema debe hacerse manualmente desde DBeaver o desde otra herramienta cliente.

## Reinicio y limpieza

- Reiniciar manteniendo los datos:

  ```sh
  docker compose down
  docker compose up -d
  ```

- Eliminar contenedor y volumen para volver a una base vacia:

  ```sh
  docker compose down -v
  docker compose up -d
  ```
