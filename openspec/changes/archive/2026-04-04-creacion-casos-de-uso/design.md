## Context

El proyecto ya cuenta con una narrativa funcional del negocio en `docs/01-problema/carniceriaLogica.md`, un modelo relacional aprobado en `docs/02-diseno/relational-data-model.md`, un esquema PostgreSQL ejecutable en `docs/02-diseno/postgresql-schema.sql` y un entorno local de base de datos definido en `infra/docker-compose.yml`. La necesidad de este cambio no es rediseñar la base ni generar datos masivos, sino producir un guion SQL de prueba que demuestre de manera ordenada y trazable que el flujo operativo principal puede ejecutarse extremo a extremo sobre la estructura ya aprobada.

El caso de uso esperado debe cubrir el recorrido completo desde que el cliente solicita un producto hasta que se registra la venta, el pago y la representacion de una factura sencilla. Como el modelo actual incluye inventario de ingreso, transformaciones, tiquetes, ventas y pagos, el guion debe preparar primero el contexto minimo de catalogos y existencias para que el flujo comercial sea consistente con las restricciones de llaves foraneas, unicidad y trazabilidad por sede.

## Goals / Non-Goals

**Goals:**
- Definir un diseno de implementacion para un script SQL ubicado en `docs/03-casos-de-uso`.
- Asegurar que el guion reproduzca un flujo funcional completo y entendible sobre el esquema PostgreSQL ya definido.
- Establecer un orden de ejecucion que respete las dependencias relacionales entre catalogos, inventario, tiquetes, ventas y pagos.
- Mantener trazabilidad legible entre cada paso operativo y las filas creadas en base de datos.
- Permitir que el script pueda ejecutarse manualmente contra la base levantada con Docker sin requerir componentes externos adicionales.

**Non-Goals:**
- No redefinir tablas, restricciones ni relaciones del esquema PostgreSQL existente.
- No reemplazar el dataset de carga masiva ni competir con un seed de volumen analitico.
- No automatizar en esta fase pruebas de aplicacion, integracion o interfaces externas de bascula, lector de codigo de barras o facturacion electronica.
- No modelar multiples ventas en lote ni escenarios avanzados como devoluciones, descuentos o impuestos complejos.

## Decisions

### 1. Entregar un guion SQL documental y ejecutable

**Decision:** el resultado se implementara como un archivo SQL autocontenido dentro de `docs/03-casos-de-uso`, con comentarios que separen los pasos del caso de uso y con sentencias ejecutables en PostgreSQL.

**Rationale:** el usuario pidio un script donde se detalle el flujo desde la solicitud del cliente hasta la factura. Un archivo SQL comentado sirve al mismo tiempo como evidencia funcional, guia de lectura y medio de prueba manual sobre la base real.

**Alternatives considered:**
- Crear solo un documento Markdown descriptivo: se descarta porque no valida el modelo contra la base real.
- Crear un script shell que invoque varios SQL: se descarta porque aumenta complejidad y aleja el entregable del objetivo central.

### 2. Modelar un unico caso de uso extremo a extremo con contexto minimo previo

**Decision:** el script incluira dos capas. Primero, una preparacion minima de datos base necesarios para operar. Segundo, el caso de uso principal que recorre solicitud, pesaje, tiquete, venta, pago y consulta final tipo factura.

**Rationale:** el flujo comercial no puede ejecutarse de manera aislada porque `ticket`, `sale` y `sale_payment` dependen de catalogos, sede, unidades, producto e inventario disponible. Separar preparacion y flujo principal mantiene claridad y evita depender de datos externos preexistentes.

**Alternatives considered:**
- Asumir que la base ya tiene catalogos cargados: se descarta porque vuelve fragil y poco portable la prueba.
- Generar muchos casos de uso en el mismo archivo: se descarta por ahora para conservar enfoque y legibilidad.

### 3. Respetar la trazabilidad operativa real del modelo

**Decision:** el guion seguira el orden `branch` -> `unit_of_measure` -> `branch_unit_of_measure` -> `protein_type` -> `product` -> `payment_method` -> `inventory_receipt` -> `inventory_item` origen -> `inventory_transformation` -> `inventory_item` de salida comercializable -> `ticket` -> `sale` -> `sale_payment` -> `SELECT` final de factura.

**Rationale:** ese orden refleja tanto la logica de negocio como las dependencias del esquema. Tambien permite demostrar que la venta parte de inventario trazable y no de registros creados artificialmente en el ultimo paso.

**Alternatives considered:**
- Insertar directamente un `ticket` sin contexto de inventario: se descarta porque contradice el modelo relacional aprobado.
- Crear una `sale` sin pago asociado: se descarta porque el caso de uso solicitado debe llegar hasta la finalizacion de la transaccion.

### 4. Usar valores de negocio concretos y legibles

**Decision:** el caso de uso utilizara nombres reales del dominio, por ejemplo una sede, una proteina, un corte vendible, un numero de tiquete, un numero de venta y un metodo de pago facilmente reconocibles.

**Rationale:** el script debe ser demostrativo y entendible por lectura directa. Nombres neutrales pero propios del negocio facilitan relacionar cada paso con la narrativa de `carniceriaLogica.md`.

**Alternatives considered:**
- Usar solo codigos anonimos o datos sinteticos genericos: se descarta porque reduce claridad funcional.

### 5. Capturar dependencias con `INSERT ... RETURNING` y CTEs

**Decision:** la implementacion debe privilegiar `WITH ... INSERT ... RETURNING` o bloques equivalentes que recuperen identificadores generados para encadenar los pasos posteriores.

**Rationale:** el esquema usa claves `bigint` autogeneradas y varias relaciones compuestas por sede. Reusar IDs devueltos por PostgreSQL evita supuestos fragiles sobre secuencias, hace el guion mas portable y conserva la relacion exacta entre los registros del flujo.

**Alternatives considered:**
- Consultar IDs con `SELECT` por codigo despues de cada insercion: es viable, pero mas verboso y expuesto a ambiguedades si el script se ejecuta varias veces.
- Fijar IDs manuales: se descarta porque choca con el uso de identidades del esquema.

### 6. Mantener el guion idempotente de forma pragmatica

**Decision:** el script debe diseñarse para poder reejecutarse sin romper la base, mediante datos de prueba identificables y verificaciones previas o limpieza controlada del subconjunto creado por el propio caso de uso.

**Rationale:** el entorno Docker invita a repetir pruebas durante el desarrollo. Un guion que falla en la segunda ejecucion por unicidades de `branch_code`, `product_code`, `barcode`, `ticket_number` o `sale_number` pierde valor como artefacto de validacion.

**Alternatives considered:**
- Exigir base vacia en cada corrida: se descarta porque aumenta friccion.
- Hacer borrados amplios sobre tablas operativas: se descarta por riesgo de afectar otros datos de prueba.

## Risks / Trade-offs

- **[Riesgo]** El flujo de venta depende de un inventario comercializable previo y de un item origen coherente con las restricciones de clasificacion. **Mitigacion:** incluir en el script el ingreso y la transformacion minima que produzca el item `saleable` usado por el `ticket`.
- **[Riesgo]** La reejecucion puede fallar por restricciones unicas de codigos y numeraciones. **Mitigacion:** usar claves de negocio exclusivas para el caso de uso y prevalidaciones por codigo antes de insertar.
- **[Riesgo]** Un script demasiado largo puede volverse dificil de seguir. **Mitigacion:** segmentar por bloques comentados segun el flujo operativo y cerrar con consultas de verificacion legibles.
- **[Riesgo]** El artefacto puede desviarse hacia seed de datos generales. **Mitigacion:** limitar el alcance a un solo caso de uso principal y a los datos minimos para soportarlo.
- **[Riesgo]** La validacion de factura puede quedar solo implícita en los inserts. **Mitigacion:** terminar el script con un `SELECT` que proyecte los datos comerciales finales en formato de factura simple.

## Migration Plan

1. Crear el archivo SQL en `docs/03-casos-de-uso`.
2. Ejecutar previamente `docs/02-diseno/postgresql-schema.sql` sobre la base PostgreSQL disponible en Docker.
3. Ejecutar el guion del caso de uso con `psql` contra la misma base.
4. Validar que existan y queden relacionados los registros de inventario, tiquete, venta y pago esperados.
5. Si se requiere rollback, eliminar solo los registros identificados por los codigos exclusivos del caso de uso o recrear la base de pruebas desde el contenedor.

## Open Questions

- Conviene que el script maneje exactamente un caso de uso o varios casos secuenciales dentro del mismo archivo.
- Debe incluir tambien la consulta de lectura del tiquete en caja como `SELECT` intermedio antes de registrar la venta.
- La salida de factura final debe ser una consulta tabular normal o una proyeccion formateada especificamente para demostracion.
