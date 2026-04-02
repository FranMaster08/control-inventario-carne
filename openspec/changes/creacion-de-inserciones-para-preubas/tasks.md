## 1. Preparación del dataset base

- [ ] 1.1 Revisar `postgresql-schema.sql` y `relational-data-model.md` para mapear el orden definitivo de inserción y las restricciones que debe respetar `inserst.sql`
- [ ] 1.2 Definir los catálogos base en español para sedes, tipos de proteína, unidades de medida, métodos de pago, proveedores y nombres de productos
- [ ] 1.3 Diseñar la estrategia de numeración única por sede para `receipt_number`, `item_number`, `ticket_number` y `sale_number`

## 2. Implementación de `inserst.sql`

- [ ] 2.1 Crear `docs/02-diseno/inserst.sql` con las inserciones de catálogos globales y habilitación de unidades por sede
- [ ] 2.2 Poblar al menos 10 sedes, al menos 10 unidades de medida y al menos 100 productos con datos realistas en español
- [ ] 2.3 Generar el bloque transaccional de `inventory_receipt` e `inventory_item` respetando origen, clasificación y disponibilidad de inventario
- [ ] 2.4 Generar `ticket`, `sale` y `sale_payment` con al menos 1000 ventas por sede, fechas variadas dentro de dos meses y montos coherentes entre las tablas

## 3. Implementación de `select.sql`

- [ ] 3.1 Crear `docs/02-diseno/select.sql` con la consulta de ventas categorizadas por tipo de proteína por mes
- [ ] 3.2 Agregar la consulta de sedes que más vendieron e identificar qué producto se vendió más en el análisis resultante
- [ ] 3.3 Agregar la consulta de inventario existente por sede y categoría de proteína usando únicamente el modelo aprobado

## 4. Validación y ajuste final

- [ ] 4.1 Verificar que `inserst.sql` ejecute en una base creada desde `postgresql-schema.sql` sin violar llaves foráneas, checks ni unicidades
- [ ] 4.2 Verificar que `select.sql` retorne resultados consistentes con el volumen cargado y con las relaciones del modelo
- [ ] 4.3 Revisar que ambos archivos finales cumplan con los nombres solicitados, usen datos de negocio en español y queden listos para pruebas manuales
