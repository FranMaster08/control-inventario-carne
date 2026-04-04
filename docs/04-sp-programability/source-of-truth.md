# Fuente de verdad para SP de programabilidad

## Proposito

Este documento define la fuente de verdad para la futura capa de programabilidad SQL basada en stored procedures y funciones en PostgreSQL para el dominio de inventario y venta de la carniceria.

Su objetivo es dejar cerradas las decisiones base que luego serviran para redactar un `proposal` de OpenSpec y, despues, implementar la API SQL del sistema sin reinterpretar el modelo de datos cada vez.

## Fuentes de entrada

Este documento se apoya en las siguientes fuentes canonicas ya existentes:

- `docs/02-diseno/relational-data-model.md`
- `docs/02-diseno/postgresql-schema.sql`

Cuando exista conflicto entre este documento y el modelo relacional o el esquema SQL, prevalece el modelo relacional aprobado y el esquema fisico vigente. El futuro `proposal` debera resolver cualquier divergencia detectada antes de implementacion.

## Alcance

Este documento cubre unicamente:

- La estrategia de programabilidad SQL.
- El inventario de SP requeridos por entidad y por flujo.
- Las reglas de nombrado y segmentacion.
- El criterio de CRUD para catalogos y entidades operativas.
- Las validaciones de negocio que deben centralizarse en la base de datos.

Este documento no cubre:

- La implementacion de SP.
- Cambios directos al esquema fisico.
- Endpoints HTTP o contratos de API de aplicacion.
- Pantallas o UX operativa.

## Objetivo funcional

La capa de programabilidad debe exponer una API SQL consistente para:

- Cargar catalogos y maestros uno a uno.
- Cargar catalogos y maestros en lotes masivos controlados.
- Gestionar catalogos con operaciones CRUD compatibles con borrado logico.
- Ejecutar operaciones transaccionales de inventario, ticket, venta y pago.
- Proveer consultas operativas y comerciales reutilizables desde backend o reportes simples.

## Principios de diseno

### 1. Enfoque mixto

No todo el flujo del negocio debe vivir en un unico stored procedure.

La orquestacion de interfaces, bascula, caja, escaneo y confirmacion visual pertenece a la aplicacion. La base de datos debe concentrar las operaciones que requieren atomicidad, consistencia y control de concurrencia.

### 2. CRUD completo solo para catalogos y maestros controlados

Las entidades de catalogo y configuracion estable deben tener operaciones de alta, consulta, actualizacion y deshabilitacion.

Las entidades operativas como `ticket`, `sale`, `sale_payment`, `inventory_transformation` e `inventory_item` no deben exponerse como CRUD libre, sino como operaciones guiadas por reglas de negocio.

### 3. Sin borrado fisico como patron normal

El proyecto ya establece auditoria automatica y borrado logico con `is_enable`, por lo tanto:

- La operacion "delete" funcional se interpreta como deshabilitacion logica.
- Solo se aceptara borrado fisico en scripts administrativos o mantenimientos excepcionales fuera del alcance funcional.

### 4. Trazabilidad primero

Toda operacion programable debe respetar la trazabilidad del modelo:

- por sede
- por item de inventario
- por ticket
- por venta
- por pago

### 5. Reglas de negocio criticas en base de datos

Las validaciones que protegen consistencia deben centralizarse en SQL, especialmente cuando afectan:

- inventario disponible
- unicidad operativa
- relacion entre ticket y venta
- integridad de pagos
- coherencia por sede

### 6. Misma regla para carga unitaria y carga masiva

Las cargas masivas no deben convertirse en una ruta alterna sin validaciones.

Toda operacion batch debe:

- aplicar las mismas reglas funcionales que la operacion individual equivalente
- registrar resultados exitosos y errores por fila o por lote
- evitar duplicar logica de negocio en rutas separadas
- soportar idempotencia cuando el caso administrativo o de migracion lo requiera

## Convenciones de nombrado

Se define la siguiente convencion para toda la capa de programabilidad:

- Prefijo: `sp_`
- Idioma: ingles tecnico, alineado con tablas y columnas
- Formato: `snake_case`

Patrones:

- Crear: `sp_<entity>_create`
- Consultar por id: `sp_<entity>_get_by_id`
- Listar: `sp_<entity>_list`
- Actualizar: `sp_<entity>_update`
- Deshabilitar: `sp_<entity>_disable`

Para procesos de negocio:

- `sp_create_ticket_and_reserve_inventory`
- `sp_confirm_sale_and_register_payment`
- `sp_cancel_ticket_and_release_inventory`
- `sp_invoice_simple_get_by_sale_id`

## Criterio de uso de procedure vs function

Para este documento se usa el termino "SP" como paraguas funcional para la API SQL. Sin embargo, a nivel tecnico en PostgreSQL se recomienda:

- usar `FUNCTION` cuando la operacion deba retornar filas, ids, estados o estructuras utiles al backend
- usar `PROCEDURE` solo cuando el caso lo justifique claramente y no dependa de un valor de retorno funcional

La definicion final entre `FUNCTION` y `PROCEDURE` se hara en el `proposal`, pero el inventario funcional definido aqui no cambia.

## Segmentacion por dominio

La capa de programabilidad se divide en:

- catalogos globales
- configuracion por sede
- cargas administrativas masivas
- inventario
- venta y recaudo
- consultas comerciales

## Inventario de SP propuestos

### Tabla maestra de SP


| Dominio                | Entidad o flujo            | SP propuesto                               | Tipo funcional            | Incluye carga uno a uno | Proposito                                                     |
| ---------------------- | -------------------------- | ------------------------------------------ | ------------------------- | ----------------------- | ------------------------------------------------------------- |
| Catalogo               | `branch`                   | `sp_branch_create`                         | Create                    | Si                      | Crear una sede                                                |
| Catalogo               | `branch`                   | `sp_branch_get_by_id`                      | Read                      | No                      | Consultar una sede por identificador                          |
| Catalogo               | `branch`                   | `sp_branch_list`                           | Read                      | No                      | Listar sedes con filtros                                      |
| Catalogo               | `branch`                   | `sp_branch_update`                         | Update                    | No                      | Actualizar datos operativos de la sede                        |
| Catalogo               | `branch`                   | `sp_branch_disable`                        | Delete logico             | No                      | Deshabilitar una sede                                         |
| Carga masiva           | `branch`                   | `sp_branch_bulk_upsert`                    | Batch create update       | Si                      | Crear o actualizar sedes en lotes masivos controlados         |
| Catalogo               | `unit_of_measure`          | `sp_unit_of_measure_create`                | Create                    | Si                      | Crear una unidad de medida                                    |
| Catalogo               | `unit_of_measure`          | `sp_unit_of_measure_get_by_id`             | Read                      | No                      | Consultar una unidad de medida                                |
| Catalogo               | `unit_of_measure`          | `sp_unit_of_measure_list`                  | Read                      | No                      | Listar unidades de medida                                     |
| Catalogo               | `unit_of_measure`          | `sp_unit_of_measure_update`                | Update                    | No                      | Actualizar nombre, simbolo o conversion                       |
| Catalogo               | `unit_of_measure`          | `sp_unit_of_measure_disable`               | Delete logico             | No                      | Deshabilitar una unidad de medida                             |
| Carga masiva           | `unit_of_measure`          | `sp_unit_of_measure_bulk_upsert`           | Batch create update       | Si                      | Crear o actualizar unidades de medida en lotes masivos        |
| Catalogo               | `protein_type`             | `sp_protein_type_create`                   | Create                    | Si                      | Crear un tipo de proteina                                     |
| Catalogo               | `protein_type`             | `sp_protein_type_get_by_id`                | Read                      | No                      | Consultar un tipo de proteina                                 |
| Catalogo               | `protein_type`             | `sp_protein_type_list`                     | Read                      | No                      | Listar tipos de proteina                                      |
| Catalogo               | `protein_type`             | `sp_protein_type_update`                   | Update                    | No                      | Actualizar codigo o nombre                                    |
| Catalogo               | `protein_type`             | `sp_protein_type_disable`                  | Delete logico             | No                      | Deshabilitar el tipo de proteina                              |
| Carga masiva           | `protein_type`             | `sp_protein_type_bulk_upsert`              | Batch create update       | Si                      | Crear o actualizar tipos de proteina en lotes masivos         |
| Catalogo               | `payment_method`           | `sp_payment_method_create`                 | Create                    | Si                      | Crear un metodo de pago                                       |
| Catalogo               | `payment_method`           | `sp_payment_method_get_by_id`              | Read                      | No                      | Consultar un metodo de pago                                   |
| Catalogo               | `payment_method`           | `sp_payment_method_list`                   | Read                      | No                      | Listar metodos de pago                                        |
| Catalogo               | `payment_method`           | `sp_payment_method_update`                 | Update                    | No                      | Actualizar nombre o codigo                                    |
| Catalogo               | `payment_method`           | `sp_payment_method_disable`                | Delete logico             | No                      | Deshabilitar un metodo de pago                                |
| Carga masiva           | `payment_method`           | `sp_payment_method_bulk_upsert`            | Batch create update       | Si                      | Crear o actualizar metodos de pago en lotes masivos           |
| Catalogo comercial     | `product`                  | `sp_product_create`                        | Create                    | Si                      | Crear un producto comercializable                             |
| Catalogo comercial     | `product`                  | `sp_product_get_by_id`                     | Read                      | No                      | Consultar un producto                                         |
| Catalogo comercial     | `product`                  | `sp_product_list`                          | Read                      | No                      | Listar productos con filtros                                  |
| Catalogo comercial     | `product`                  | `sp_product_update`                        | Update                    | No                      | Actualizar atributos comerciales del producto                 |
| Catalogo comercial     | `product`                  | `sp_product_disable`                       | Delete logico             | No                      | Deshabilitar un producto                                      |
| Carga masiva           | `product`                  | `sp_product_bulk_upsert`                   | Batch create update       | Si                      | Crear o actualizar productos en lotes masivos                 |
| Configuracion por sede | `branch_unit_of_measure`   | `sp_branch_unit_of_measure_create`         | Create                    | Si                      | Habilitar una unidad de medida para una sede                  |
| Configuracion por sede | `branch_unit_of_measure`   | `sp_branch_unit_of_measure_get_by_id`      | Read                      | No                      | Consultar una relacion sede unidad                            |
| Configuracion por sede | `branch_unit_of_measure`   | `sp_branch_unit_of_measure_list`           | Read                      | No                      | Listar unidades habilitadas por sede                          |
| Configuracion por sede | `branch_unit_of_measure`   | `sp_branch_unit_of_measure_disable`        | Delete logico             | No                      | Deshabilitar una relacion sede unidad                         |
| Carga masiva           | `branch_unit_of_measure`   | `sp_branch_unit_of_measure_bulk_upsert`    | Batch create update       | Si                      | Habilitar relaciones sede unidad en lotes masivos             |
| Inventario             | `inventory_receipt`        | `sp_inventory_receipt_create`              | Create                    | Si                      | Registrar el ingreso de inventario                            |
| Inventario             | `inventory_receipt`        | `sp_inventory_receipt_get_by_id`           | Read                      | No                      | Consultar un ingreso                                          |
| Inventario             | `inventory_receipt`        | `sp_inventory_receipt_list`                | Read                      | No                      | Listar ingresos por sede y rango de fecha                     |
| Inventario             | `inventory_receipt`        | `sp_inventory_receipt_update`              | Update controlado         | No                      | Ajustar metadatos permitidos del ingreso                      |
| Inventario             | `inventory_receipt`        | `sp_inventory_receipt_disable`             | Delete logico             | No                      | Deshabilitar un ingreso cuando la regla lo permita            |
| Carga masiva           | `inventory_receipt`        | `sp_inventory_receipt_bulk_create`         | Batch create              | Si                      | Registrar ingresos de inventario desde cargas administrativas |
| Inventario             | `inventory_item`           | `sp_inventory_item_create`                 | Create controlado         | Si                      | Crear un item de inventario inicial o derivado                |
| Inventario             | `inventory_item`           | `sp_inventory_item_get_by_id`              | Read                      | No                      | Consultar un item de inventario                               |
| Inventario             | `inventory_item`           | `sp_inventory_item_list`                   | Read                      | No                      | Listar items por sede, producto, clasificacion y estado       |
| Inventario             | `inventory_item`           | `sp_inventory_item_update`                 | Update restringido        | No                      | Ajustar solo campos permitidos del item                       |
| Inventario             | `inventory_item`           | `sp_inventory_item_disable`                | Delete logico             | No                      | Deshabilitar un item sin borrar historial                     |
| Carga masiva           | `inventory_item`           | `sp_inventory_item_bulk_create`            | Batch create              | Si                      | Crear items de inventario en lote para cargas iniciales       |
| Inventario             | `inventory_transformation` | `sp_inventory_transformation_create`       | Proceso transaccional     | No                      | Registrar una transformacion y sus efectos operativos         |
| Inventario             | `inventory_transformation` | `sp_inventory_transformation_get_by_id`    | Read                      | No                      | Consultar una transformacion                                  |
| Inventario             | `inventory_transformation` | `sp_inventory_transformation_list`         | Read                      | No                      | Listar transformaciones                                       |
| Inventario             | `inventory_transformation` | `sp_inventory_transformation_update_notes` | Update acotado            | No                      | Ajustar notas o metadatos no estructurales                    |
| Inventario             | `inventory_transformation` | `sp_inventory_transformation_disable`      | Delete logico excepcional | No                      | Deshabilitar una transformacion solo si no rompe trazabilidad |
| Venta                  | `ticket`                   | `sp_ticket_create`                         | Proceso transaccional     | No                      | Crear ticket con snapshot comercial                           |
| Venta                  | `ticket`                   | `sp_ticket_get_by_id`                      | Read                      | No                      | Consultar ticket por id                                       |
| Venta                  | `ticket`                   | `sp_ticket_get_by_barcode`                 | Read                      | No                      | Consultar ticket por codigo de barras                         |
| Venta                  | `ticket`                   | `sp_ticket_list`                           | Read                      | No                      | Listar tickets por filtros operativos                         |
| Venta                  | `ticket`                   | `sp_ticket_cancel`                         | Proceso operacional       | No                      | Cancelar ticket bajo reglas del negocio                       |
| Venta                  | `sale`                     | `sp_sale_create_from_ticket`               | Proceso transaccional     | No                      | Confirmar una venta desde un ticket                           |
| Venta                  | `sale`                     | `sp_sale_get_by_id`                        | Read                      | No                      | Consultar una venta                                           |
| Venta                  | `sale`                     | `sp_sale_list`                             | Read                      | No                      | Listar ventas                                                 |
| Venta                  | `sale`                     | `sp_sale_void`                             | Proceso operacional       | No                      | Anular una venta segun politicas de negocio                   |
| Pago                   | `sale_payment`             | `sp_sale_payment_create`                   | Proceso transaccional     | No                      | Registrar un pago sobre una venta                             |
| Pago                   | `sale_payment`             | `sp_sale_payment_get_by_id`                | Read                      | No                      | Consultar un pago                                             |
| Pago                   | `sale_payment`             | `sp_sale_payment_list_by_sale`             | Read                      | No                      | Listar pagos asociados a una venta                            |
| Pago                   | `sale_payment`             | `sp_sale_payment_void`                     | Proceso operacional       | No                      | Anular o reversar un pago cuando aplique                      |
| Flujo integrado        | venta simple               | `sp_create_ticket_and_reserve_inventory`   | Proceso transaccional     | No                      | Crear ticket y reservar o descontar inventario                |
| Flujo integrado        | venta simple               | `sp_confirm_sale_and_register_payment`     | Proceso transaccional     | No                      | Confirmar venta y registrar pago en una sola unidad logica    |
| Flujo integrado        | venta simple               | `sp_cancel_ticket_and_release_inventory`   | Proceso transaccional     | No                      | Cancelar ticket y liberar inventario reservado                |
| Consulta comercial     | factura simple             | `sp_invoice_simple_get_by_sale_id`         | Read                      | No                      | Retornar la vista comercial de factura simple por venta       |
| Consulta comercial     | factura simple             | `sp_invoice_simple_get_by_ticket_id`       | Read                      | No                      | Retornar la vista comercial de factura simple por ticket      |


## Carga de catalogos uno a uno

La carga uno a uno de catalogos se resuelve reutilizando las operaciones `create` de cada entidad maestra. No se define un SP separado de "seed" para carga individual porque eso duplicaria reglas y validaciones.

Aplica para:

- `sp_branch_create`
- `sp_unit_of_measure_create`
- `sp_protein_type_create`
- `sp_payment_method_create`
- `sp_product_create`
- `sp_branch_unit_of_measure_create`

En consecuencia, la carga manual o administrativa de catalogos debe entrar por los mismos puntos de entrada funcionales que el alta normal del sistema.

## Cargas masivas controladas

Ademas de la carga uno a uno, la capa de programabilidad debe permitir cargas masivas controladas para catalogos, configuraciones por sede y escenarios administrativos de inicializacion o migracion.

### Objetivo de la carga masiva

Las cargas masivas deben servir para:

- inicializacion de ambientes
- migracion de datos desde fuentes previas
- actualizacion administrada de catalogos
- habilitacion masiva de configuraciones por sede
- carga inicial de inventario cuando el negocio lo requiera

### SP batch definidos

Los siguientes SP quedan aprobados a nivel documental para carga masiva:

- `sp_branch_bulk_upsert`
- `sp_unit_of_measure_bulk_upsert`
- `sp_protein_type_bulk_upsert`
- `sp_payment_method_bulk_upsert`
- `sp_product_bulk_upsert`
- `sp_branch_unit_of_measure_bulk_upsert`
- `sp_inventory_receipt_bulk_create`
- `sp_inventory_item_bulk_create`

### Regla funcional para operaciones batch

Las operaciones batch deben cumplir al menos con estas condiciones:

- aceptar multiples registros en una sola invocacion
- aplicar la misma validacion que el alta o actualizacion individual
- procesar de forma transaccional por lote completo o por sublote, segun se defina en el `proposal`
- retornar un resumen con cantidad de insertados, actualizados, rechazados y errores detectados
- permitir rastrear la causa de error por cada fila rechazada

### Politica de upsert vs create

La estrategia base por tipo de entidad sera:

- catalogos y maestros: `bulk_upsert`
- relaciones de configuracion por sede: `bulk_upsert`
- inventario de inicializacion o migracion: `bulk_create`

El `proposal` debera definir si alguna carga batch adicional requiere una estrategia distinta.

## Clasificacion de entidades segun estrategia CRUD


| Entidad                    | Estrategia             | Justificacion                                                             |
| -------------------------- | ---------------------- | ------------------------------------------------------------------------- |
| `branch`                   | CRUD con delete logico | Es un maestro operativo estable                                           |
| `unit_of_measure`          | CRUD con delete logico | Es catalogo global y controlado                                           |
| `protein_type`             | CRUD con delete logico | Es catalogo global y controlado                                           |
| `payment_method`           | CRUD con delete logico | Es catalogo global y controlado                                           |
| `product`                  | CRUD con delete logico | Es maestro comercial                                                      |
| `branch_unit_of_measure`   | CRUD parcial           | La relacion se habilita o deshabilita, casi nunca se edita                |
| `inventory_receipt`        | CRUD parcial           | Tiene trazabilidad operativa y no debe modificarse libremente             |
| `inventory_item`           | CRUD restringido       | Representa stock trazable y no debe exponerse como entidad editable libre |
| `inventory_transformation` | Proceso de negocio     | Debe proteger consumos, salidas y consistencia de pesos                   |
| `ticket`                   | Proceso de negocio     | Captura snapshot y depende del flujo comercial                            |
| `sale`                     | Proceso de negocio     | Se crea desde ticket y no desde CRUD libre                                |
| `sale_payment`             | Proceso de negocio     | Debe seguir reglas contables y de recaudo                                 |


## Reglas minimas por dominio

### Catalogos

Todos los SP de catalogo deben:

- validar unicidad de codigos y nombres cuando aplique
- respetar `is_enable`
- retornar el identificador generado o el registro resultante
- evitar borrado fisico

Todos los SP batch de catalogo deben ademas:

- resolver duplicados internos dentro del lote
- usar claves naturales como codigo funcional cuando aplique
- definir si el registro existente se actualiza, se ignora o se reporta como conflicto

### Configuracion por sede

Los SP de `branch_unit_of_measure` deben:

- validar existencia de la sede
- validar existencia de la unidad
- impedir duplicados por `branch_id + unit_of_measure_id`
- usar deshabilitacion logica en lugar de borrado fisico

### Inventario

Los SP operativos de inventario deben:

- validar que la sede y el item correspondan entre si
- proteger pesos con validaciones consistentes
- impedir consumo por encima del disponible
- mantener coherencia entre `initial_weight`, `available_weight` y `stock_status`
- respetar la clasificacion `received`, `saleable`, `reusable` y `waste`

En escenarios de carga masiva de inventario, los SP batch deben:

- estar restringidos a cargas iniciales, migraciones o procesos administrativos autorizados
- prohibir el uso para alterar arbitrariamente inventario operativo en curso
- validar consistencia entre origen, clasificacion y estado del item

### Ticket

Los SP de ticket deben:

- validar que el item vendido sea compatible con la sede
- validar que la unidad de medida este habilitada para la sede
- preservar snapshot de nombre, precio, peso y total
- impedir duplicidad de `barcode`
- impedir numeracion duplicada por sede

### Venta y pago

Los SP de venta y pago deben:

- respetar la relacion uno a uno entre `ticket` y `sale`
- validar que la venta pertenezca a la misma sede del ticket
- validar montos no negativos o positivos segun corresponda
- validar coherencia entre total de venta y pagos registrados
- proteger contra doble confirmacion del mismo ticket

## Reglas de transaccionalidad recomendadas

Las siguientes operaciones deben implementarse como unidades transaccionales:

- creacion de ticket con reserva o descuento de inventario
- confirmacion de venta con registro de pago
- cancelacion de ticket con liberacion de inventario
- transformacion de inventario con creacion de salidas hijas

No se recomienda una sola transaccion que abarque desde el pesaje hasta el pago final si existen pasos humanos intermedios entre mostrador y caja.

## Dependencias del modelo actual que impactan el proposal

El modelo actual es suficiente para identificar la capa de programabilidad, pero el futuro `proposal` debe revisar si es necesario formalizar algunos conceptos adicionales para evitar ambiguedades operativas.

Temas a revisar:

- estado del `ticket`, por ejemplo `pending`, `paid`, `cancelled`, `expired`
- estrategia exacta de reserva vs descuento inmediato de inventario al emitir ticket
- criterio para reversar o liberar inventario cuando un ticket no se cobra
- validacion de suma de pagos contra `sale.total_amount`
- politicas de anulacion de venta y de pago

Estos puntos no bloquean este documento, pero si deben quedar resueltos en el `proposal`.

## Orden sugerido de implementacion futura

El futuro `proposal` deberia priorizar este orden:

1. Catalogos globales y configuracion por sede.
2. Consultas `list` y `get_by_id` para maestros.
3. Operaciones base de inventario de ingreso y consulta.
4. Transformacion de inventario.
5. Ticket, venta y pago.
6. Consulta de factura simple.

## Criterio de aceptacion documental

Se considera que la futura iniciativa de programabilidad esta correctamente definida a nivel documental cuando:

- exista una lista cerrada de SP por entidad y por flujo
- exista una lista cerrada de SP unitarios y batch para cargas masivas controladas
- se diferencie CRUD de procesos transaccionales
- se establezca que el delete funcional es logico y no fisico
- se refleje la carga uno a uno de catalogos a traves de operaciones `create`
- se refleje la carga masiva a traves de operaciones `bulk_upsert` o `bulk_create`
- se identifiquen las dependencias del modelo que deberan resolverse en el `proposal`

## Decision consolidada

La fuente de verdad para la futura capa de programabilidad queda definida asi:

- usar SP como API SQL del dominio
- implementar CRUD principalmente en catalogos y maestros controlados
- permitir cargas masivas controladas para catalogos, configuracion por sede e inventario administrativo
- usar procesos transaccionales para inventario, ticket, venta y pago
- reutilizar los `create` para carga uno a uno de catalogos
- usar operaciones batch para cargas masivas con validaciones equivalentes a las unitarias
- evitar CRUD libre para entidades operativas
- dejar para el futuro `proposal` la resolucion formal de estados y politicas de anulacion o reversa

