## Modelo relacional canonico

Este documento define el modelo de datos base para la carniceria. Es la fuente de verdad para el diagrama entidad-relacion en Mermaid y para el esquema SQL orientado a PostgreSQL.

## Supuestos resueltos

- Las unidades de medida se administran en un catalogo global `unit_of_measure`.
- Cada sede habilita las unidades que usa en operacion mediante la relacion `branch_unit_of_measure`.
- Las salidas `reusable` se registran como inventario util y pueden destinarse tanto a venta directa como a una transformacion posterior.
- La numeracion de tiquetes y ventas es independiente por sede. La unicidad operativa se garantiza con `branch_id + ticket_number` y `branch_id + sale_number`.
- Cada venta corresponde a un unico tiquete. En esta version el tiquete funciona como detalle comercial de la venta, por lo que no se modela una tabla adicional de lineas de venta.

## Dominios funcionales

### Catalogo

- `protein_type`: clasifica la proteina comercial, por ejemplo beef, pork, chicken o fish.
- `product`: define el producto comercializable o inventariable, enlazado a una proteina y con precio unitario vigente.
- `unit_of_measure`: define las unidades de peso permitidas, por ejemplo pound o kilogram.

### Operacion por sede

- `branch`: representa cada sede fisica de la carniceria.
- `branch_unit_of_measure`: habilita las unidades de medida disponibles en cada sede.

### Inventario

- `inventory_receipt`: cabecera de ingreso de inventario por sede.
- `inventory_item`: unidad inventariable trazable. Puede originarse en un ingreso o en una transformacion.
- `inventory_transformation`: evento de despiece o transformacion que consume una cantidad de un `inventory_item` fuente y genera multiples `inventory_item` de salida.

### Venta y recaudo

- `ticket`: snapshot emitido por bascula o maquina de tiquetes, con codigo de barras, peso, precio y total.
- `sale`: comprobante de venta simplificado asociado a un unico tiquete.
- `payment_method`: catalogo de medios de pago.
- `sale_payment`: pago aplicado a una venta.

## Entidades y atributos clave

### `branch`

- PK: `branch_id`
- Atributos: `branch_name`, `branch_code`, `address`, `phone_number`
- Reglas:
  - `branch_code` debe ser unico.
  - Toda entidad operativa debe referenciar una sede.

### `unit_of_measure`

- PK: `unit_of_measure_id`
- Atributos: `unit_name`, `unit_code`, `symbol`, `weight_in_grams`
- Reglas:
  - `unit_code` y `symbol` deben ser unicos.
  - Permite estandarizar conversiones sin guardar la unidad como texto libre.

### `branch_unit_of_measure`

- PK: `branch_unit_of_measure_id`
- FK: `branch_id -> branch`, `unit_of_measure_id -> unit_of_measure`
- Reglas:
  - Define que unidades estan habilitadas en cada sede.
  - La combinacion `branch_id + unit_of_measure_id` debe ser unica.
  - Los registros operativos ponderados, como `inventory_item` y `ticket`, solo pueden usar unidades habilitadas para su sede.

### `protein_type`

- PK: `protein_type_id`
- Atributos: `protein_name`, `protein_code`
- Reglas:
  - Catalogo global para clasificar productos.

### `product`

- PK: `product_id`
- FK: `protein_type_id -> protein_type`, `unit_of_measure_id -> unit_of_measure`
- Atributos: `product_name`, `product_code`, `current_unit_price`, `is_weighable`
- Reglas:
  - `product_code` debe ser unico.
  - Todo producto debe indicar su unidad operativa principal.
  - El precio vigente del catalogo puede cambiar, pero no altera snapshots historicos en `ticket`.

### `inventory_receipt`

- PK: `inventory_receipt_id`
- FK: `branch_id -> branch`
- Atributos: `receipt_number`, `supplier_name`, `received_at`, `notes`
- Reglas:
  - La numeracion es unica por sede.
  - Representa el ingreso inicial de piezas grandes o cortes primarios.

### `inventory_item`

- PK: `inventory_item_id`
- FK: `branch_id -> branch`, `product_id -> product`, `unit_of_measure_id -> unit_of_measure`
- FK opcionales de origen: `inventory_receipt_id -> inventory_receipt`, `parent_transformation_id -> inventory_transformation`
- Atributos:
  - `item_number`
  - `item_classification` con valores `received`, `saleable`, `reusable`, `waste`
  - `initial_weight`
  - `available_weight`
  - `unit_cost`
  - `stock_status` con valores `available`, `consumed`, `closed`
- Reglas:
  - Todo item pertenece a una sede.
  - Un item se origina en un ingreso o en una transformacion.
  - Los items `reusable` pueden venderse o transformarse de nuevo.
  - Los items `waste` se registran para trazabilidad, pero no forman parte de inventario disponible para venta.

### `inventory_transformation`

- PK: `inventory_transformation_id`
- FK: `branch_id -> branch`, `source_inventory_item_id -> inventory_item`
- Atributos: `transformation_number`, `consumed_weight`, `performed_at`, `notes`
- Reglas:
  - Una transformacion ocurre dentro de una sede y consume peso de un item origen.
  - Una transformacion puede generar multiples `inventory_item` de salida mediante `parent_transformation_id`.
  - La suma de salidas clasificadas como `waste` representa la merma real del evento.

### `ticket`

- PK: `ticket_id`
- FK: `branch_id -> branch`, `inventory_item_id -> inventory_item`, `product_id -> product`, `unit_of_measure_id -> unit_of_measure`
- Atributos:
  - `ticket_number`
  - `barcode`
  - `product_name_snapshot`
  - `unit_price_snapshot`
  - `weight_snapshot`
  - `total_snapshot`
  - `printed_at`
- Reglas:
  - `barcode` es globalmente unico.
  - `ticket_number` es unico por sede.
  - El tiquete conserva los valores comerciales usados al pesar, aunque luego cambie el catalogo.

### `sale`

- PK: `sale_id`
- FK: `branch_id -> branch`, `ticket_id -> ticket`
- Atributos: `sale_number`, `sale_at`, `subtotal_amount`, `total_amount`
- Reglas:
  - `ticket_id` debe ser unico en `sale` para asegurar un tiquete por venta.
  - `sale_number` es unico por sede.
  - La sede de la venta debe coincidir con la del tiquete asociado.

### `payment_method`

- PK: `payment_method_id`
- Atributos: `payment_method_name`, `payment_method_code`
- Reglas:
  - Catalogo global para efectivo, transfer, qr u otros medios.

### `sale_payment`

- PK: `sale_payment_id`
- FK: `sale_id -> sale`, `payment_method_id -> payment_method`, `branch_id -> branch`
- Atributos: `payment_reference`, `paid_amount`, `paid_at`
- Reglas:
  - Una venta puede tener uno o varios pagos.
  - El pago conserva trazabilidad por sede y por metodo.

## Relaciones principales

- `branch` 1:N `inventory_receipt`
- `branch` 1:N `inventory_item`
- `branch` 1:N `inventory_transformation`
- `branch` 1:N `ticket`
- `branch` 1:N `sale`
- `branch` 1:N `sale_payment`
- `branch` 1:N `branch_unit_of_measure`
- `branch_unit_of_measure` 1:N `inventory_item` como habilitacion operativa de unidad por sede
- `branch_unit_of_measure` 1:N `ticket` como habilitacion operativa de unidad por sede
- `unit_of_measure` 1:N `product`
- `unit_of_measure` 1:N `inventory_item`
- `unit_of_measure` 1:N `ticket`
- `unit_of_measure` 1:N `branch_unit_of_measure`
- `protein_type` 1:N `product`
- `inventory_receipt` 1:N `inventory_item`
- `inventory_item` 1:N `inventory_transformation` mediante `source_inventory_item_id`
- `inventory_transformation` 1:N `inventory_item` mediante `parent_transformation_id`
- `inventory_item` 1:N `ticket`
- `ticket` 1:1 `sale`
- `sale` 1:N `sale_payment`
- `payment_method` 1:N `sale_payment`

## Flujo de transformacion

1. Una sede registra un `inventory_receipt`.
2. El ingreso crea uno o mas `inventory_item` con clasificacion `received`.
3. Un `inventory_transformation` consume una cantidad de un `inventory_item` origen.
4. La transformacion genera multiples `inventory_item` hijos:
   - `saleable`: cortes listos para venta
   - `reusable`: subproductos aprovechables para venta o nueva transformacion
   - `waste`: merma real
5. Un `ticket` se emite sobre un `inventory_item` comercializable y conserva el snapshot de peso y precio.
6. Una `sale` referencia exactamente un `ticket`.
7. Uno o varios `sale_payment` registran el recaudo final.

## Validaciones de coherencia

- El modelo incluye explicitamente sedes, unidades de medida y la relacion directa entre tiquete y venta.
- La trazabilidad operativa por sede existe en inventario, transformacion, tiquetes, ventas y pagos.
- La merma y los subproductos reutilizables quedan diferenciados por `item_classification`.
- Ninguna tabla queda aislada del resto del dominio relacional.
