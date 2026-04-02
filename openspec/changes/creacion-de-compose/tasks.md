## 1. Estructura de infraestructura local

- [ ] 1.1 Crear los artefactos base bajo `infra/` para el runtime local de PostgreSQL.
- [ ] 1.2 Agregar `infra/docker-compose.yml` con un servicio unico de PostgreSQL para desarrollo local.
- [ ] 1.3 Configurar un volumen persistente en Compose para conservar los datos entre reinicios.

## 2. Configuracion parametrizable

- [ ] 2.1 Parametrizar en Compose el nombre de la base, usuario, contrasena y puerto publicado mediante variables de entorno.
- [ ] 2.2 Agregar un archivo `infra/.env.example` con los valores requeridos por el runtime local.
- [ ] 2.3 Verificar que el servicio no dependa de valores hardcodeados para la configuracion principal de conexion.

## 3. Acceso desde macOS y DBeaver

- [ ] 3.1 Exponer el puerto de PostgreSQL al host usando `localhost` para acceso fuera de la red de Docker.
- [ ] 3.2 Confirmar que la configuracion resultante puede ser consumida desde DBeaver en macOS.
- [ ] 3.3 Validar que el flujo de conexion no requiera contenedores adicionales ni proxies locales.

## 4. Base vacia y documentacion operativa

- [ ] 4.1 Verificar que el contenedor inicie con una base vacia y sin ejecutar automaticamente el esquema SQL del proyecto.
- [ ] 4.2 Documentar en `infra/` como levantar el servicio con Docker Compose en macOS.
- [ ] 4.3 Documentar como conectarse desde DBeaver usando `localhost` y el puerto publicado.
- [ ] 4.4 Documentar como reiniciar el entorno o limpiar el volumen cuando se necesite una base local desde cero.
