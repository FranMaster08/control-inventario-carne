## Why

El proyecto necesita una forma reproducible de levantar PostgreSQL localmente sin depender de una instalacion manual en macOS. Tambien hace falta que la base expuesta desde Docker pueda ser consumida desde herramientas del host, como DBeaver, para facilitar diseno, validacion y pruebas del esquema.

## What Changes

- Definir una capacidad nueva para ejecutar PostgreSQL mediante Docker Compose como entorno local del proyecto.
- Establecer que la instancia de PostgreSQL debe publicar su puerto hacia el host para permitir conexiones desde fuera de la red de Docker.
- Documentar consideraciones operativas especificas de macOS cuando Docker Desktop actua como capa de ejecucion del contenedor.
- Delimitar que los artefactos tecnicos e infraestructura derivados de este cambio deben ubicarse bajo `infra/`.

## Capabilities

### New Capabilities
- `postgresql-compose-runtime`: Define la infraestructura minima para levantar PostgreSQL con Docker Compose, exponerlo al host y permitir acceso desde clientes externos como DBeaver en macOS.

### Modified Capabilities
- Ninguna.

## Impact

- Carpeta `infra/` para los artefactos de Compose y configuracion relacionada.
- Flujo local de desarrollo y validacion de base de datos en macOS.
- Conexion de clientes externos al contenedor, incluyendo DBeaver.
- Dependencia operativa de Docker Compose / Docker Desktop para ejecutar PostgreSQL localmente.
