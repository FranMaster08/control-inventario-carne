## Context

El proyecto ya cuenta con un modelo relacional canónico y con un esquema PostgreSQL que define catálogos, sedes, inventario, transformaciones, tiquetes, ventas y pagos para una carnicería. Sin embargo, todavía no existe un conjunto de datos de prueba que permita validar el comportamiento transaccional del modelo ni consultas analíticas sobre ventas e inventario.

El cambio debe producir dos archivos SQL:

- `inserst.sql`: script de inserciones para poblar la base de datos.
- `select.sql`: consultas analíticas para explotar los datos cargados.

El principal reto técnico es generar datos masivos pero coherentes con las restricciones del esquema: claves foráneas, unicidad por sede, relación uno a uno entre `ticket` y `sale`, unidades habilitadas por sede y flujo correcto entre ingreso de inventario, tiquete, venta y pago. Además, el contenido del negocio debe estar en español y reflejar casos reales de compras en una carnicería.

## Goals / Non-Goals

**Goals:**

- Definir una estrategia de generación de datos semilla determinística y reproducible para el esquema PostgreSQL existente.
- Garantizar el orden correcto de inserción para respetar dependencias relacionales entre catálogos, operación por sede e información transaccional.
- Cubrir los mínimos solicitados: al menos 10 sedes, al menos 10 unidades de medida, al menos 100 productos y al menos 1000 ventas por sede dentro de un rango variable de dos meses.
- Asegurar que los datos permitan ejecutar consultas analíticas útiles sobre proteína, ventas por sede y visibilidad de inventario.
- Fijar la ubicación y responsabilidad de los dos entregables SQL para que la implementación sea directa.

**Non-Goals:**

- No rediseñar el modelo relacional ni modificar el esquema base `postgresql-schema.sql`.
- No introducir nuevas tablas, columnas, índices ni funciones fuera del alcance de datos de prueba y consultas.
- No convertir este cambio en un proceso ETL genérico o en un generador parametrizable para cualquier negocio distinto a la carnicería descrita.
- No cubrir visualización, dashboards ni reporting fuera de las sentencias SQL solicitadas.

## Decisions

### Decisión: Mantener el esquema existente como fuente única de verdad

La implementación tomará como contrato el esquema definido en `docs/02-diseno/postgresql-schema.sql` y el modelo descrito en `docs/02-diseno/relational-data-model.md`. Esto evita introducir supuestos incompatibles con las restricciones reales.

Alternativas consideradas:

- Inferir el modelo solo desde el documento funcional.
  Rechazada porque podría omitir restricciones técnicas como claves compuestas, checks o unicidades.
- Ajustar el esquema para facilitar la carga.
  Rechazada porque el objetivo del cambio es poblar y consultar, no redefinir la base.

### Decisión: Generar primero catálogos y habilitaciones, luego transacciones

El archivo `inserst.sql` seguirá una secuencia estricta:

1. `branch`
2. `unit_of_measure`
3. `protein_type`
4. `payment_method`
5. `branch_unit_of_measure`
6. `product`
7. `inventory_receipt`
8. `inventory_item`
9. `ticket`
10. `sale`
11. `sale_payment`

Esta secuencia respeta las dependencias por claves foráneas y permite generar ventas completas por sede sin violar integridad referencial.

Alternativas consideradas:

- Mezclar inserciones por bloques funcionales sin orden global.
  Rechazada porque aumenta el riesgo de fallas por dependencias cruzadas.
- Deshabilitar restricciones temporalmente.
  Rechazada porque ocultaría errores del dataset y debilitaría la validación real del modelo.

### Decisión: Usar generación determinística con SQL set-based

La implementación favorecerá sentencias SQL basadas en conjuntos, CTEs y `generate_series` para producir volumen suficiente de datos sin escribir miles de inserciones manuales. El resultado debe ser reproducible y fácil de revisar.

Alternativas consideradas:

- Escribir todas las filas manualmente.
  Rechazada por ser costoso, propenso a errores y difícil de mantener.
- Generar datos con una herramienta externa.
  Rechazada porque el requerimiento pide archivos SQL de salida y conviene mantener el cambio autocontenido.

### Decisión: Usar nombres de negocio en español con objetos técnicos en inglés

Los nombres de tablas y columnas seguirán en inglés porque ya forman parte del esquema, pero los valores cargados en catálogos y transacciones estarán en español para reflejar una operación real de carnicería en Colombia o un contexto hispanohablante similar.

Alternativas consideradas:

- Cargar también catálogos de negocio en inglés.
  Rechazada porque no cumple con la expectativa del usuario sobre casos reales en español.

### Decisión: Ubicar los entregables junto a los artefactos de diseño SQL

Los archivos `docs/02-diseno/inserst.sql` y `docs/02-diseno/select.sql` serán los entregables de implementación de este cambio. Esto los deja junto al esquema base y facilita su descubrimiento.

Alternativas consideradas:

- Guardarlos en `infra/`.
  Rechazada porque allí viven artefactos de ejecución y ambiente, no documentación SQL funcional.
- Guardarlos dentro de `openspec/changes/`.
  Rechazada porque los artefactos de cambio documentan intención, pero no son la ubicación final natural de los scripts de uso.

## Risks / Trade-offs

- [Volumen alto de ventas] → Mitigación: usar generación por series y reglas determinísticas para producir al menos 10.000 ventas totales sin escritura manual.
- [Violación de unicidades por sede] → Mitigación: construir numeraciones derivadas por sede para `receipt_number`, `item_number`, `ticket_number` y `sale_number`.
- [Datos incoherentes entre ticket, venta y pago] → Mitigación: derivar `sale` desde `ticket` y `sale_payment` desde `sale`, manteniendo montos consistentes.
- [Inventario artificial poco realista] → Mitigación: combinar productos, pesos, proveedores y fechas con patrones de carnicería real, evitando nombres genéricos repetitivos.
- [Consultas sesgadas por falta de variedad temporal] → Mitigación: distribuir fechas en días variados dentro de una ventana de dos meses y no concentrar todo el volumen en pocas jornadas.

## Migration Plan

1. Crear `docs/02-diseno/inserst.sql` con el orden de inserción definido en este diseño.
2. Poblar primero catálogos globales y luego relaciones por sede.
3. Generar inventario base suficiente para soportar la emisión de tiquetes y ventas.
4. Generar `ticket`, `sale` y `sale_payment` con consistencia de montos y fechas.
5. Crear `docs/02-diseno/select.sql` con las consultas analíticas solicitadas.
6. Validar que los scripts ejecuten sin romper restricciones y que las consultas devuelvan resultados con el volumen esperado.

Rollback:

- El cambio no modifica el esquema; si se requiere revertir, basta con eliminar o reemplazar los archivos SQL generados.
- La carga de datos de prueba deberá ejecutarse en ambientes controlados. Si es necesario limpiar datos, se hará con un script separado o recreando la base a partir del esquema.

## Open Questions

- Se preservará el nombre solicitado `inserst.sql`, aunque parece un error tipográfico respecto a `inserts.sql`; por ahora se asume que debe respetarse literalmente.
- Se asume que las 1000 compras por sede corresponden a ventas completas registradas en `sale`, cada una con su `ticket` asociado y al menos un `sale_payment`.
