## Why

La operación descrita en `carniceriaLogica.md` necesita un modelo de datos formal que traduzca la venta por peso, la transformación de inventario y el flujo de tiquetes/caja a una estructura persistente y consistente. Definir este modelo ahora permite alinear análisis, diseño y futura implementación sobre una base única, verificable y orientada a PostgreSQL.

## What Changes

- Crear un modelo relacional documentado en Markdown a partir de la lógica operativa de la carnicería.
- Definir un diagrama entidad-relación en formato Mermaid que represente entidades, atributos clave y relaciones del dominio.
- Especificar un esquema SQL orientado a PostgreSQL con tablas, claves primarias, claves foráneas, auditoría y nombres consistentes.
- Incorporar el flujo de negocio de productos por peso, tiquetes, ventas, pagos, inventario de ingreso y transformación de cortes dentro del alcance del modelo de datos.

## Capabilities

### New Capabilities
- `relational-data-model`: Documenta en Markdown las entidades, atributos, reglas y relaciones necesarias para soportar la operación de la carnicería.
- `entity-relationship-diagram`: Define un diagrama Mermaid del dominio con cardinalidades y dependencias entre catálogo, inventario, tiquetes, ventas y pagos.
- `postgresql-schema-definition`: Establece la estructura SQL para PostgreSQL siguiendo convenciones de nombres, auditoría y relaciones del modelo relacional.

### Modified Capabilities
- Ninguna.

## Impact

- Afecta la definición funcional derivada de `carniceriaLogica.md`.
- Crea la base para futuros artefactos `design`, `specs` y `tasks` del cambio `modelo-de-datos-sql`.
- Servirá como contrato para una implementación posterior de base de datos y backend sobre PostgreSQL.
