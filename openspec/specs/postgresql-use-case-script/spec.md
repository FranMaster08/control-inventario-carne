## Purpose

Define the canonical requirements for executable SQL use-case scripts that demonstrate approved butcher shop workflows on the PostgreSQL schema.

## Requirements

### Requirement: SQL use-case script deliverable for butcher shop flow
El cambio SHALL producir un archivo SQL ejecutable dentro de `docs/03-casos-de-uso` que documente y materialice un caso de uso completo de venta por peso sobre el esquema PostgreSQL aprobado.

#### Scenario: SQL use-case file is delivered in the requested location
- **WHEN** se complete la implementación del cambio
- **THEN** deberá existir un archivo `.sql` dentro de `docs/03-casos-de-uso` con comentarios y sentencias que representen el flujo operacional solicitado

### Requirement: End-to-end operational flow from customer request to invoice
El script SQL MUST reproducir el flujo extremo a extremo descrito en `docs/01-problema/carniceriaLogica.md`, cubriendo como mínimo la solicitud del cliente, la preparación del producto para pesaje, la emisión del `ticket`, la lectura comercial del `ticket`, el registro de la `sale`, el registro del `sale_payment` y una salida final equivalente a factura sencilla.

#### Scenario: Customer request is resolved into a completed sale flow
- **WHEN** se ejecute el script sobre una base compatible con `docs/02-diseno/postgresql-schema.sql`
- **THEN** el flujo debe dejar evidencia trazable de todos los pasos principales desde la solicitud del cliente hasta la factura simple

### Requirement: Relationally valid setup and insertion order
El script SQL MUST preparar los datos mínimos previos y ejecutar las inserciones en un orden compatible con las relaciones del modelo, de forma que `ticket`, `sale` y `sale_payment` solo se creen después de existir la sede, la unidad de medida, el producto, el inventario y las demás dependencias necesarias.

#### Scenario: Inserts respect foreign keys and operational dependencies
- **WHEN** el script se ejecute sobre una base recién creada con el esquema PostgreSQL aprobado
- **THEN** no deberá requerir datos manuales previos fuera del propio caso de uso y las inserciones deberán respetar todas las llaves foráneas, restricciones compuestas y validaciones de clasificación del inventario

### Requirement: Inventory-backed ticket generation
El flujo del script MUST generar el `ticket` a partir de un `inventory_item` comercializable y trazable, originado de un ingreso o transformación coherente con el modelo relacional aprobado.

#### Scenario: Ticket references valid saleable inventory
- **WHEN** se cree el `ticket` del caso de uso
- **THEN** este deberá quedar asociado a un `inventory_item` válido de la misma sede, con un producto y una unidad de medida habilitados para la operación

### Requirement: Sale and payment remain traceable to the source ticket
La venta registrada por el script SHALL mantener la trazabilidad uno a uno entre `ticket` y `sale`, y MUST registrar al menos un `sale_payment` cuyo monto soporte el total vendido.

#### Scenario: Completed checkout is traceable end to end
- **WHEN** se consulte la venta generada por el script
- **THEN** deberá poder trazarse a un único `ticket` válido y a uno o más pagos asociados que cubran el total de la transacción

### Requirement: Final query presents simple invoice data
El script SQL MUST terminar con una consulta de validación que proyecte los datos comerciales finales del caso de uso en un formato entendible como factura sencilla, incluyendo al menos producto, precio unitario, cantidad, total y total a pagar.

#### Scenario: Invoice view is produced after payment registration
- **WHEN** finalice la ejecución del flujo SQL
- **THEN** deberá existir una consulta final que muestre los datos principales de la factura simple correspondiente a la venta generada
