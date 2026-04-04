## Why

El esquema actual de PostgreSQL define la estructura operativa de la carnicería, pero todavía no cuenta con un conjunto de datos realista que permita validar reportes, comportamiento por sede y análisis de ventas mes a mes. Este cambio se necesita ahora para habilitar pruebas repetibles con datos de negocio coherentes en español para sedes, productos, inventario, tiquetes, ventas y pagos.

## What Changes

- Agregar un artefacto SQL de datos semilla que cargue el esquema existente con información de ejemplo coherente para una carnicería, usando un orden de inserción seguro respecto a las relaciones.
- Exigir que el conjunto de datos incluya al menos 10 sedes, al menos 10 unidades de medida, al menos 100 productos y al menos 1000 ventas completadas por sede.
- Exigir que la actividad de ventas quede distribuida en días variados dentro de un rango de dos meses para poder validar reportes por mes y por sede.
- Exigir que los valores de ejemplo reflejen escenarios realistas de compra en una carnicería en español, incluyendo nombres de sedes, productos, proveedores y referencias de pago cuando aplique.
- Agregar un artefacto SQL de consultas con sentencias analíticas `SELECT` para ventas por tipo de proteína por mes, sedes con mejor desempeño y productos más vendidos, e inventario por categoría de proteína por sede.

## Capabilities

### New Capabilities
- `postgresql-sample-data`: Definir un conjunto de datos semilla determinístico para el esquema aprobado de la carnicería, preservando la integridad referencial y un flujo operativo realista entre sedes, inventario, tiquetes, ventas y pagos.
- `postgresql-analytical-queries`: Definir consultas SQL analíticas orientadas al negocio sobre el esquema aprobado de la carnicería para soportar análisis mensual de ventas por proteína, comparación de desempeño entre sedes y reportes de inventario por proteína a nivel de sede.

### Modified Capabilities
- Ninguna.

## Impact

- Se verán afectados como referencias de diseño `docs/02-diseno/postgresql-schema.sql` y `docs/02-diseno/relational-data-model.md`, ya que definen las entidades válidas, sus relaciones y el orden correcto de inserción.
- Se esperan nuevos artefactos de implementación para inserciones SQL de datos semilla y consultas de reporte.
- La validación de reportes dependerá de marcas de tiempo consistentes, distribución de datos por sede, cobertura suficiente del catálogo de productos y uso correcto de llaves foráneas en las tablas operativas.
