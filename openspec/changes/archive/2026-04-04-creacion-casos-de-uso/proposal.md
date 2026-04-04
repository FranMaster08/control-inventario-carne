## Why

La documentacion funcional ya describe el flujo operativo de la carniceria y el proyecto ya cuenta con un modelo relacional, un esquema PostgreSQL y un entorno Docker desplegable. Falta un guion SQL de prueba, entendible y ejecutable, que recorra de forma trazable el caso de uso completo desde la solicitud del cliente hasta la generacion de la factura para validar que el diseno soporta la operacion real.

## What Changes

- Definir un entregable SQL orientado a casos de uso que ejecute, sobre la base PostgreSQL existente, un flujo completo de venta por peso desde la preparacion del inventario hasta la facturacion simple.
- Especificar que el guion documente y materialice los pasos operativos clave descritos en `docs/01-problema/carniceriaLogica.md`, incluyendo solicitud del cliente, pesaje, emision del tiquete, registro de venta y pago.
- Establecer que el artefacto quede ubicado en `docs/03-casos-de-uso` para servir como evidencia funcional y tecnica del flujo extremo a extremo.
- Alinear la ejecucion del guion con el esquema definido en `docs/02-diseno/postgresql-schema.sql` y con el runtime PostgreSQL descrito en `infra/docker-compose.yml`.

## Capabilities

### New Capabilities
- `postgresql-use-case-script`: define los requisitos para un script SQL de casos de uso que reproduzca y documente un flujo operacional completo sobre la base de datos ya aprobada.

### Modified Capabilities
- None.

## Impact

- Nuevos artefactos OpenSpec para documentar el comportamiento esperado del script SQL de casos de uso.
- Documentacion operativa bajo `docs/03-casos-de-uso` con un guion ejecutable y trazable.
- Validacion funcional del esquema PostgreSQL existente y de su despliegue local en Docker.
- Base mas clara para futuras pruebas manuales, demostraciones y verificacion del flujo desde tiquete hasta factura.
