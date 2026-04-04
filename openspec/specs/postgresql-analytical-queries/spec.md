## Purpose

Define the canonical analytical SQL query requirements for butcher shop reporting over the approved PostgreSQL dataset.

## Requirements

### Requirement: SQL query output for analytical reporting
El cambio SHALL producir un archivo SQL llamado `select.sql` que contenga consultas analíticas ejecutables sobre los datos cargados en la base de datos de la carnicería.

#### Scenario: Query script is provided as a concrete deliverable
- **WHEN** se complete la implementación del cambio
- **THEN** deberá existir un archivo `select.sql` con sentencias `SELECT` orientadas al análisis del negocio

### Requirement: Monthly sales by protein type
El archivo `select.sql` MUST incluir una consulta que permita obtener ventas categorizadas por tipo de proteína y agrupadas por mes.

#### Scenario: Protein sales are aggregated monthly
- **WHEN** se ejecute la consulta de ventas por proteína
- **THEN** el resultado deberá mostrar al menos el mes, el tipo de proteína y las métricas agregadas necesarias para analizar el valor vendido o la cantidad de ventas

### Requirement: Branch sales ranking with top-selling products
El archivo `select.sql` SHALL incluir una consulta que permita identificar cuáles sedes vendieron más y qué productos fueron los más vendidos dentro de ese análisis.

#### Scenario: Branch and product performance can be ranked
- **WHEN** se ejecute la consulta de desempeño comercial
- **THEN** el resultado deberá permitir ordenar las sedes por ventas y asociar los productos con mayor salida comercial en cada contexto analizado

### Requirement: Branch inventory by protein category
El archivo `select.sql` MUST incluir una consulta que muestre el inventario existente por sede, categorizado por tipo de proteína.

#### Scenario: Inventory is visible by branch and protein
- **WHEN** se ejecute la consulta de inventario
- **THEN** el resultado deberá mostrar la sede, el tipo de proteína y una medida agregada del inventario disponible basada en los registros vigentes del modelo

### Requirement: Queries aligned with approved relational schema
Las consultas analíticas MUST basarse únicamente en las tablas, relaciones y campos definidos por el esquema PostgreSQL aprobado y por el modelo relacional canónico del proyecto.

#### Scenario: Analytical queries follow the approved model
- **WHEN** se revisen las sentencias incluidas en `select.sql`
- **THEN** no deberán depender de tablas, columnas ni relaciones fuera de las definidas en `postgresql-schema.sql` y `relational-data-model.md`
