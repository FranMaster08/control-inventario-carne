## Purpose

Define the canonical sample-data loading requirements for the butcher shop PostgreSQL schema.

## Requirements

### Requirement: SQL seed output for butcher shop sample data
El cambio SHALL producir un archivo SQL llamado `inserst.sql` que cargue datos de prueba sobre el esquema PostgreSQL aprobado para la carnicería.

#### Scenario: Seed script is provided as a concrete deliverable
- **WHEN** se complete la implementación del cambio
- **THEN** deberá existir un archivo `inserst.sql` con las sentencias necesarias para poblar la base de datos

### Requirement: Referentially safe insertion order
El archivo `inserst.sql` MUST insertar los datos en un orden compatible con las relaciones del esquema, de forma que ninguna fila hija dependa de registros aún inexistentes.

#### Scenario: Parent records exist before child records
- **WHEN** se ejecute el script de carga desde una base creada con `postgresql-schema.sql`
- **THEN** las inserciones de catálogos, habilitaciones por sede y tablas transaccionales deberán ocurrir en una secuencia que respete todas las llaves foráneas y restricciones compuestas

### Requirement: Minimum operational data volume by branch
El conjunto de datos SHALL incluir al menos 10 sedes, al menos 10 unidades de medida, al menos 100 productos y al menos 1000 ventas completadas por cada sede.

#### Scenario: Required minimum volume is present
- **WHEN** se consulte el resultado de la carga
- **THEN** deberán existir como mínimo 10 registros en `branch`, 10 registros en `unit_of_measure`, 100 registros en `product` y 1000 registros en `sale` por cada sede cargada

### Requirement: Two-month transactional distribution
Las ventas generadas MUST quedar distribuidas en días variados dentro de un rango de dos meses para permitir validaciones analíticas mensuales y por sede.

#### Scenario: Sales span multiple days and months
- **WHEN** se analicen las fechas de `sale.sale_at`
- **THEN** las ventas deberán cubrir al menos dos meses calendario dentro de una ventana continua de dos meses y no podrán quedar concentradas en un único día o en una única fecha por sede

### Requirement: Realistic Spanish-language butcher shop business data
Los valores de negocio cargados SHALL estar en español y reflejar casos reales de una carnicería, incluyendo nombres de sedes, productos, proveedores y referencias operativas coherentes con compras por peso.

#### Scenario: Seed data resembles real butcher operations
- **WHEN** se revisen los datos cargados en catálogos y transacciones
- **THEN** los nombres y descripciones deberán representar cortes, proteínas, sedes y proveedores propios de una carnicería real en contexto hispanohablante

### Requirement: Complete sale flow per recorded purchase
Cada compra registrada en el dataset MUST representar una venta completa con su flujo operativo asociado, incluyendo el `ticket` origen, la `sale` correspondiente y al menos un `sale_payment`.

#### Scenario: Recorded purchase is traceable end to end
- **WHEN** exista una venta generada en `sale`
- **THEN** deberá poder trazarse a un único `ticket` válido de la misma sede y a uno o más registros en `sale_payment` cuyos montos soporten el total vendido
