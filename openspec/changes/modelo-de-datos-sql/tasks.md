## 1. Consolidación del modelo canónico

- [x] 1.1 Definir el conjunto final de entidades, atributos clave y relaciones del dominio para catálogo, sedes, unidades de medida, inventario, transformación, tiquetes, ventas y pagos
- [x] 1.2 Resolver y documentar los supuestos pendientes del diseño que afecten el modelo canónico, incluyendo alcance de unidades por sede, uso operativo de salidas `reusable` y estrategia de numeración de tiquetes y ventas
- [x] 1.3 Validar que el modelo canónico preserve la regla de un tiquete por venta y la trazabilidad por sede en todas las entidades operativas

## 2. Modelo relacional en Markdown

- [x] 2.1 Crear el archivo Markdown del modelo relacional con la descripción de cada entidad, sus atributos principales y claves de relación
- [x] 2.2 Documentar en el modelo relacional el flujo de transformación con múltiples salidas clasificadas como `saleable`, `reusable` y `waste`
- [x] 2.3 Revisar que el modelo relacional incluya explícitamente sedes, unidades de medida y la relación directa entre tiquete y venta

## 3. Diagrama entidad-relación en Mermaid

- [x] 3.1 Crear el diagrama entidad-relación en formato Mermaid a partir del modelo relacional aprobado
- [x] 3.2 Representar en el diagrama las cardinalidades de catálogo, inventario, transformación, tiquetes, ventas, pagos, unidades de medida y sedes
- [x] 3.3 Verificar que el diagrama no introduzca entidades o relaciones distintas a las definidas en el modelo relacional

## 4. Esquema SQL para PostgreSQL

- [x] 4.1 Crear el script SQL en PostgreSQL con tablas y restricciones para el modelo aprobado usando identificadores `bigint` y nombres descriptivos en `snake_case`
- [x] 4.2 Incorporar en todas las tablas los campos de auditoría requeridos y mecanismos de valor por defecto compatibles con PostgreSQL
- [x] 4.3 Implementar claves foráneas, restricciones e índices para sedes, unidades de medida, transformación con múltiples salidas y la unicidad de un tiquete por venta

## 5. Verificación de coherencia final

- [x] 5.1 Revisar que el modelo relacional, el diagrama Mermaid y el SQL cubran exactamente las mismas entidades y relaciones del dominio
- [x] 5.2 Validar que el SQL respete las reglas del proyecto sobre auditoría, borrado lógico, nombres en inglés y ausencia de tablas huérfanas
- [x] 5.3 Ajustar los tres entregables finales para que queden listos para revisión e implementación posterior
