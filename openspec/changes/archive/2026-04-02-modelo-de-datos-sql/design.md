## Context

La lógica de negocio descrita para la carnicería combina tres necesidades que deben convivir en el mismo modelo de datos: catálogo de productos por tipo de proteína y corte, inventario con transformación desde piezas grandes hacia cortes comercializables, y flujo de venta rápida basado en tiquetes y cobro en caja. El cambio busca producir tres salidas consistentes entre sí: modelo relacional en Markdown, diagrama entidad-relación en Mermaid y esquema SQL orientado a PostgreSQL.

El dominio tiene además restricciones explícitas para tablas SQL: uso de `bigint` en identificadores, nombres en `snake_case`, auditoría automática (`created_at`, `updated_at`, `deleted_at`, `created_user`, `updated_user`, `is_enable`), y preferencia por deshabilitado lógico sobre borrado físico. Estas restricciones deben reflejarse desde el diseño, no solo en el script SQL.

## Goals / Non-Goals

**Goals:**
- Definir una estructura de datos única que pueda expresarse sin contradicciones en documentación relacional, diagrama Mermaid y SQL PostgreSQL.
- Representar el ciclo completo del negocio: catálogo, ingreso de inventario, transformación de cortes, emisión de tiquetes, venta y pago.
- Modelar pesos, precios y totales con precisión suficiente para operación comercial.
- Diseñar relaciones y nombres de objetos compatibles con futuras consultas operativas y reportes básicos.

**Non-Goals:**
- Implementar integraciones físicas con básculas, impresoras o lectores de código de barras.
- Diseñar facturación electrónica, contabilidad formal o reportes tributarios.
- Resolver algoritmos avanzados de costeo, rendimiento o optimización de merma.
- Definir interfaces de usuario, endpoints o lógica de backend fuera del alcance del modelo de datos.

## Decisions

### 1. Separar catálogo maestro de entidades transaccionales

Se modelará el catálogo en entidades independientes de la operación diaria, para evitar duplicidad y permitir evolución de precios y cortes sin alterar documentos históricos. El catálogo debe cubrir al menos proteínas, cortes y productos comercializables.

Alternativas consideradas:
- Usar una sola tabla de productos con campos de texto para proteína y corte. Se descarta porque dificulta integridad referencial y mantenimiento del catálogo.
- Codificar el catálogo directamente dentro del sistema de tiquetes. Se descarta porque mezcla configuración con transacciones.

### 2. Modelar inventario como flujo de entradas y transformaciones

El inventario no debe limitarse a existencias finales; necesita registrar cómo una pieza de ingreso se convierte en cortes vendibles y cómo aparece la merma. Por ello, el diseño relacional debe incluir entidades de ingreso de inventario, detalle de inventario y transformación o despiece, con relación explícita entre insumo y cada salida resultante.

La transformación debe soportar múltiples salidas clasificadas como `saleable`, `reusable` y `waste`. De esta forma, la merma real se identifica como la suma de salidas `waste`, mientras que hueso, grasa u otros subproductos aprovechables pueden seguir existiendo como inventario útil o comercializable.

Alternativas consideradas:
- Mantener solo una tabla de stock actual por producto. Se descarta porque no explica trazabilidad ni permite registrar transformación.
- Registrar la merma como nota descriptiva. Se descarta porque impide cálculo y análisis posterior.

### 3. Tratar el tiquete como snapshot transaccional previo a la venta

El tiquete generado por báscula debe conservar producto, peso, precio unitario, total y código de barras como una instantánea inmutable del momento de pesaje. La venta en caja debe referenciar ese tiquete para evitar que cambios posteriores de precio afecten el cobro histórico.

Alternativas consideradas:
- Recalcular la venta directamente desde el catálogo al momento de pago. Se descarta porque puede romper la coherencia entre tiquete impreso y cobro.
- Omitir el tiquete y registrar solo la factura. Se descarta porque el flujo operativo del negocio depende del paso previo por báscula.

### 4. Separar venta, detalle de venta y pago

La operación requiere distinguir el documento comercial y el mecanismo de pago. En esta versión, el tiquete emitido por báscula actúa como detalle comercial implícito de la venta, por lo que el diseño contempla una entidad cabecera de venta o factura sencilla y una entidad de pago con tipo de medio de pago, sin incorporar una tabla adicional de detalle de venta. Cada comprobante de venta debe corresponder a un único tiquete, priorizando simplicidad operativa y trazabilidad directa entre pesaje y cobro.

Alternativas consideradas:
- Guardar el pago dentro de la misma tabla de venta. Se descarta porque limita múltiples pagos o extensiones futuras.
- Usar solo detalle de venta sin cabecera. Se descarta porque dificulta cierre, numeración y agregación por transacción.

### 5. Estandarizar pesos, unidades y montos con tipos numéricos de PostgreSQL

Para PostgreSQL se usarán tipos `numeric` en pesos, precios y totales, evitando `float` por errores de redondeo. El diseño asumirá precisión decimal para peso y dinero, y la unidad de medida no quedará como texto libre: se normalizará mediante una tabla de unidades de medida que permita escoger la unidad operativa aplicable, como libra o kilogramo.

Alternativas consideradas:
- Usar `double precision`. Se descarta por riesgo de imprecisión acumulada.
- Guardar montos como enteros en centavos y pesos en gramos. Es viable, pero hace menos legible el modelo funcional inicial y añade complejidad innecesaria para esta fase.

### 6. Soportar múltiples sedes en el modelo operativo

El modelo debe considerar múltiples sedes desde su diseño base. Las entidades operativas de inventario, tiquetes, ventas y pagos deberán referenciar una sede para separar existencia, operación diaria y trazabilidad por ubicación.

Alternativas consideradas:
- Asumir una única sede en la primera versión. Se descarta porque obligaría a rehacer relaciones clave cuando se expanda la operación.
- Manejar la sede como texto opcional en documentos transaccionales. Se descarta porque debilita integridad referencial y reporting.

### 7. Incorporar auditoría y borrado lógico en todas las tablas

Todas las tablas del esquema PostgreSQL deben compartir campos de auditoría y `is_enable`, siguiendo la regla del proyecto. Esto asegura trazabilidad y consistencia desde el modelo relacional hasta el SQL final.

Alternativas consideradas:
- Aplicar auditoría solo a tablas transaccionales. Se descarta porque rompe uniformidad y dificulta gobierno de datos.
- Usar borrado físico para catálogos o tablas puente. Se descarta por la regla explícita del proyecto.

## Risks / Trade-offs

- [El dominio aún no define con exactitud todas las entidades operativas] -> Mitigación: dejar abiertas decisiones menores de granularidad mientras se fijan primero las relaciones principales.
- [Modelar transformación de inventario puede sobredimensionar una primera versión] -> Mitigación: mantener una estructura mínima trazable, sin entrar en costeo avanzado.
- [La coexistencia de documento relacional, Mermaid y SQL puede divergir] -> Mitigación: usar el modelo relacional como fuente primaria y derivar desde allí el diagrama y el SQL.
- [Los precios del documento fuente son referenciales y no necesariamente finales] -> Mitigación: diseñar precios como datos parametrizables, no como constantes del esquema.

## Migration Plan

1. Definir los requisitos de cada capacidad en los delta specs.
2. Consolidar el modelo relacional canónico y validar que cubra catálogo, inventario, tiquetes, ventas y pagos.
3. Derivar el diagrama entidad-relación en Mermaid desde el modelo relacional validado.
4. Traducir el modelo aprobado a SQL PostgreSQL con claves, restricciones, índices y auditoría.
5. Validar coherencia entre los tres artefactos antes de pasar a implementación.

No se requiere estrategia de rollback en esta fase porque aún no se aplican migraciones sobre una base existente.

## Resolved Decisions

No quedan preguntas abiertas para esta fase. Las decisiones cerradas para el modelo son:

- La tabla `unit_of_measure` es global, y cada sede restringe su uso operativo mediante `branch_unit_of_measure`.
- Los subproductos `reusable` quedan disponibles tanto para venta directa como para transformación posterior.
- La numeración de tiquetes y ventas es independiente por sede.