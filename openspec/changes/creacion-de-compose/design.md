## Context

El proyecto necesita un entorno local reproducible para PostgreSQL que no dependa de una instalacion nativa en macOS. La base debe ejecutarse en contenedor, pero seguir siendo accesible desde el host para usar clientes externos como DBeaver durante el diseno, validacion y prueba del esquema.

Actualmente `infra/` no contiene artefactos para levantar servicios locales. Esto hace necesario definir una convencion minima para infraestructura local, incluyendo Compose, variables de entorno y la forma de exponer el puerto del motor hacia el host.

Restricciones relevantes:
- El entorno de trabajo principal es macOS con Docker Desktop.
- La base debe ser accesible fuera de la red interna de Docker.
- Los artefactos resultantes deben vivir bajo `infra/`.

## Goals / Non-Goals

**Goals:**
- Proveer una definicion de Docker Compose para levantar una instancia local de PostgreSQL.
- Exponer PostgreSQL al host mediante un puerto publicado para permitir conexion desde DBeaver.
- Mantener la configuracion de infraestructura agrupada bajo `infra/`.
- Dejar una base clara para agregar posteriormente scripts, volumenes o inicializacion del esquema.

**Non-Goals:**
- Orquestar multiples servicios de aplicacion junto con la base de datos.
- Resolver despliegues productivos o endurecimiento completo de seguridad.
- Definir en este cambio una estrategia completa de backups, replicacion o alta disponibilidad.
- Sustituir la documentacion funcional o el modelo relacional ya definido en OpenSpec.

## Decisions

### Ubicar la infraestructura en `infra/`
Se almacenara el archivo `docker-compose.yml` y archivos relacionados bajo `infra/` para separar la infraestructura local de los documentos de diseno y de los artefactos OpenSpec.

Alternativas consideradas:
- Colocar Compose en la raiz del repositorio.
  Rechazada porque mezcla infraestructura con documentacion y escala peor si luego se agregan mas servicios.
- Guardarlo dentro de `docs/`.
  Rechazada porque el archivo deja de ser un artefacto operativo y pasa a convivir con documentacion solamente descriptiva.

### Ejecutar PostgreSQL como contenedor unico con volumen persistente
La primera version usara un servicio de PostgreSQL autocontenido, con volumen para persistencia local. Esto cubre el caso principal de desarrollo sin introducir complejidad innecesaria.

Alternativas consideradas:
- Crear una topologia con servicios auxiliares desde el inicio.
  Rechazada porque no responde a la necesidad actual, que es levantar solo la base.
- Usar un contenedor efimero sin volumen.
  Rechazada porque dificulta pruebas iterativas y obliga a recrear datos en cada reinicio.

### Publicar el puerto de PostgreSQL hacia el host
Compose debe mapear el puerto de PostgreSQL desde el contenedor hacia `localhost` del host para que herramientas macOS como DBeaver puedan conectarse sin entrar a la red de Docker.

Alternativas consideradas:
- Conectarse solo desde otros contenedores.
  Rechazada porque no satisface el requisito de usar DBeaver desde el host.
- Exponer la base con una configuracion de red especial de Docker en vez de `ports`.
  Rechazada porque añade complejidad innecesaria para el entorno local y no mejora el caso de uso principal.

### Parametrizar credenciales y nombre de base mediante variables de entorno
La configuracion debe usar variables de entorno para nombre de base, usuario, contrasena y puerto publicado. Esto evita valores rigidos y facilita adaptacion por desarrollador.

Alternativas consideradas:
- Hardcodear credenciales en el archivo Compose.
  Rechazada porque complica cambios locales y eleva el riesgo de reutilizar valores inseguros.

### Considerar explicitamente el contexto de macOS
La documentacion operativa debe asumir Docker Desktop sobre macOS y explicar que el acceso desde DBeaver se realiza contra `localhost:<puerto-publicado>`, no contra el nombre interno del servicio Docker.

Alternativas consideradas:
- Documentar un flujo agnostico sin detalles del host.
  Rechazada porque omite la principal fuente de confusion al conectar herramientas del sistema anfitrion.

## Risks / Trade-offs

- [Exponer el puerto al host aumenta la superficie de acceso local] -> Mitigacion: limitar el uso al entorno de desarrollo y documentar credenciales no productivas.
- [Persistir datos en volumen puede conservar estados inconsistentes entre pruebas] -> Mitigacion: documentar como reiniciar o recrear el volumen cuando se necesite un entorno limpio.
- [Las diferencias entre Docker Desktop en macOS y Linux pueden generar instrucciones ambiguas] -> Mitigacion: escribir la documentacion inicial enfocada en macOS y dejar explicitos los supuestos del host.
- [Una configuracion minima de Compose puede no cubrir futuras necesidades de inicializacion automatica] -> Mitigacion: disenar la estructura en `infra/` para permitir agregar scripts y archivos complementarios sin reorganizar el cambio.

## Migration Plan

1. Crear el archivo Compose bajo `infra/` con el servicio PostgreSQL y su volumen persistente.
2. Agregar variables de entorno o un archivo de ejemplo para parametrizar base, usuario, contrasena y puerto.
3. Documentar el comando de arranque y la conexion desde DBeaver usando `localhost`.
4. Verificar que el contenedor inicia correctamente y acepta conexiones desde el host macOS.

Rollback:
- Detener y eliminar el stack de Compose.
- Retirar los artefactos agregados en `infra/` si se abandona el enfoque.
- Eliminar el volumen local solo si se desea descartar por completo los datos creados durante pruebas.

## Open Questions

- Si el archivo principal debe llamarse `docker-compose.yml` o `compose.yml` segun la convencion que se quiera adoptar en `infra/`.

   se debe llamar docker-compose.yml  
- Si conviene incluir desde este cambio un archivo `.env.example` junto al Compose.
  si agregalo 
- Si el esquema SQL existente se montara automaticamente en una siguiente iteracion o se aplicara manualmente desde DBeaver u otra herramienta.
no , lo haremos manualmente , deja la base vacia .
