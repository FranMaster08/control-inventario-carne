# Documentacion de stored procedures del proyecto

## 1. Que es este paquete

Este directorio contiene la primera version de la API SQL del proyecto para la capa de programabilidad de inventario y venta.

La idea es simple: en lugar de escribir `INSERT`, `UPDATE`, `DELETE` y consultas manuales cada vez que una aplicacion quiera operar el negocio, se exponen funciones de PostgreSQL con reglas claras y repetibles.

En esta documentacion se usa el nombre "stored procedures" porque asi lo pide la iniciativa documental y porque asi se describe en la fuente de verdad. Sin embargo, tecnicamente el archivo `02-stores-procedures.sql` implementa **funciones PostgreSQL** (`FUNCTION`) para que cada operacion pueda devolver un resultado util en formato `jsonb`.

## 2. Archivos exportados

En `infra/sp` se exportan tres archivos:


| Archivo                    | Proposito                                                                                          |
| -------------------------- | -------------------------------------------------------------------------------------------------- |
| `01-documentacion.md`      | Explica en espanol, de forma detallada, que hace cada SP, como usarlo y como probarlo.             |
| `02-stores-procedures.sql` | Crea la API SQL completa documentada en la fuente de verdad.                                       |
| `03-casos-de-uso.sql`      | Ejecuta pruebas funcionales y un flujo integral para comprobar que los SP responden correctamente. |


## 3. Antes de ejecutar nada

Necesitas tener tres cosas listas:

1. PostgreSQL operativo.
2. El esquema base del proyecto ya creado.
3. Las funciones de este paquete cargadas en la base.

Orden recomendado:

```bash
psql -v ON_ERROR_STOP=1 -U inventario_user -d inventario -f docs/02-diseno/postgresql-schema.sql
psql -v ON_ERROR_STOP=1 -U inventario_user -d inventario -f infra/sp/02-stores-procedures.sql
psql -v ON_ERROR_STOP=1 -U inventario_user -d inventario -f infra/sp/03-casos-de-uso.sql
```

Si trabajas con Docker en este proyecto, el contenedor esperado es `inventario-postgres`.

## 4. Como leer esta API SQL

Cada SP de este paquete sigue estas ideas:

1. **No borra fisicamente datos** como regla general. Cuando la operacion funcional equivale a eliminar, lo que hace es deshabilitar con `is_enable = false` y llenar `deleted_at`.
2. **Valida consistencia de negocio** antes de cambiar datos.
3. **Devuelve JSON** para que el backend, una tarea administrativa o una prueba puedan leer un resultado claro.
4. **Diferencia catalogos y operaciones transaccionales**:
  - Los catalogos usan `create`, `get_by_id`, `list`, `update`, `disable`.
  - Los procesos de negocio usan funciones mas especializadas como ticket, venta, pago o transformacion.
5. **Las operaciones batch** reciben arreglos JSON y devuelven un resumen con insertados, actualizados, errores y detalles por fila.

## 5. Convenciones generales

### 5.1 Prefijo y nombres

Todos los SP usan:

- prefijo `sp_`
- idioma ingles tecnico
- `snake_case`

Ejemplos:

- `sp_branch_create`
- `sp_inventory_item_list`
- `sp_confirm_sale_and_register_payment`

### 5.2 Que devuelve cada funcion

Hay dos patrones principales:


| Patron                | Que devuelve                                                                                                                          |
| --------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| Operaciones unitarias | Un `jsonb` con el registro creado, consultado, actualizado o deshabilitado.                                                           |
| Operaciones `list`    | Un conjunto de filas `jsonb`, una por cada registro.                                                                                  |
| Operaciones batch     | Un `jsonb` con resumen: `processed_count`, `inserted_count`, `updated_count`, `error_count` y `details`.                              |
| Flujos integrados     | Un `jsonb` compuesto con varios nodos, por ejemplo `sale` y `payment`, o `transformation`, `source_inventory_item_after` y `outputs`. |


### 5.3 Como ejecutar ejemplos individuales

Ejemplo simple:

```sql
SELECT sp_branch_create(
    'BR-001',
    'Sede centro',
    'Calle 10 # 15-25',
    '3001234567'
);
```

Ejemplo para una funcion `list`:

```sql
SELECT *
FROM sp_branch_list(NULL, NULL, FALSE);
```

Ejemplo batch:

```sql
SELECT sp_branch_bulk_upsert(
    jsonb_build_array(
        jsonb_build_object(
            'branch_code', 'BR-001',
            'branch_name', 'Sede centro',
            'address', 'Calle 10 # 15-25',
            'phone_number', '3001234567'
        ),
        jsonb_build_object(
            'branch_code', 'BR-002',
            'branch_name', 'Sede norte',
            'address', 'Carrera 20 # 30-40',
            'phone_number', '3007654321'
        )
    )
);
```

## 6. Tabla indice de todos los SP

La siguiente tabla funciona como indice general. Si alguien no conoce el sistema, aqui puede ubicar rapidamente que usar y para que sirve.


| Grupo                  | SP                                         | Que hace                                                   | Tipo de resultado | Uso principal                    |
| ---------------------- | ------------------------------------------ | ---------------------------------------------------------- | ----------------- | -------------------------------- |
| Catalogo               | `sp_branch_create`                         | Crea una sede.                                             | `jsonb`           | Alta de sede.                    |
| Catalogo               | `sp_branch_get_by_id`                      | Consulta una sede por id.                                  | `jsonb`           | Lectura puntual.                 |
| Catalogo               | `sp_branch_list`                           | Lista sedes por filtros.                                   | `setof jsonb`     | Consultas operativas.            |
| Catalogo               | `sp_branch_update`                         | Actualiza nombre y datos basicos de sede.                  | `jsonb`           | Mantenimiento.                   |
| Catalogo               | `sp_branch_disable`                        | Deshabilita una sede si no tiene operacion activa.         | `jsonb`           | Baja logica.                     |
| Batch                  | `sp_branch_bulk_upsert`                    | Inserta o actualiza sedes desde JSON.                      | `jsonb`           | Carga administrativa masiva.     |
| Catalogo               | `sp_unit_of_measure_create`                | Crea una unidad de medida.                                 | `jsonb`           | Alta de catalogo.                |
| Catalogo               | `sp_unit_of_measure_get_by_id`             | Consulta unidad por id.                                    | `jsonb`           | Lectura puntual.                 |
| Catalogo               | `sp_unit_of_measure_list`                  | Lista unidades de medida.                                  | `setof jsonb`     | Consulta de catalogo.            |
| Catalogo               | `sp_unit_of_measure_update`                | Actualiza nombre, simbolo y conversion.                    | `jsonb`           | Mantenimiento.                   |
| Catalogo               | `sp_unit_of_measure_disable`               | Deshabilita unidad sin uso operativo.                      | `jsonb`           | Baja logica.                     |
| Batch                  | `sp_unit_of_measure_bulk_upsert`           | Inserta o actualiza unidades masivamente.                  | `jsonb`           | Migracion o seed controlado.     |
| Catalogo               | `sp_protein_type_create`                   | Crea un tipo de proteina.                                  | `jsonb`           | Alta de catalogo.                |
| Catalogo               | `sp_protein_type_get_by_id`                | Consulta un tipo de proteina.                              | `jsonb`           | Lectura puntual.                 |
| Catalogo               | `sp_protein_type_list`                     | Lista tipos de proteina.                                   | `setof jsonb`     | Consulta general.                |
| Catalogo               | `sp_protein_type_update`                   | Actualiza el nombre del tipo de proteina.                  | `jsonb`           | Mantenimiento.                   |
| Catalogo               | `sp_protein_type_disable`                  | Deshabilita una proteina sin productos activos.            | `jsonb`           | Baja logica.                     |
| Batch                  | `sp_protein_type_bulk_upsert`              | Inserta o actualiza tipos de proteina.                     | `jsonb`           | Carga masiva.                    |
| Catalogo               | `sp_payment_method_create`                 | Crea un metodo de pago.                                    | `jsonb`           | Alta de catalogo.                |
| Catalogo               | `sp_payment_method_get_by_id`              | Consulta un metodo de pago.                                | `jsonb`           | Lectura puntual.                 |
| Catalogo               | `sp_payment_method_list`                   | Lista metodos de pago.                                     | `setof jsonb`     | Consulta general.                |
| Catalogo               | `sp_payment_method_update`                 | Actualiza el nombre del metodo de pago.                    | `jsonb`           | Mantenimiento.                   |
| Catalogo               | `sp_payment_method_disable`                | Deshabilita metodo sin pagos activos.                      | `jsonb`           | Baja logica.                     |
| Batch                  | `sp_payment_method_bulk_upsert`            | Inserta o actualiza metodos de pago.                       | `jsonb`           | Carga masiva.                    |
| Catalogo comercial     | `sp_product_create`                        | Crea un producto.                                          | `jsonb`           | Alta comercial.                  |
| Catalogo comercial     | `sp_product_get_by_id`                     | Consulta un producto con datos relacionados.               | `jsonb`           | Lectura puntual.                 |
| Catalogo comercial     | `sp_product_list`                          | Lista productos por filtros.                               | `setof jsonb`     | Consulta general.                |
| Catalogo comercial     | `sp_product_update`                        | Actualiza nombre, precio y si es pesable.                  | `jsonb`           | Mantenimiento comercial.         |
| Catalogo comercial     | `sp_product_disable`                       | Deshabilita producto sin uso activo.                       | `jsonb`           | Baja logica.                     |
| Batch                  | `sp_product_bulk_upsert`                   | Inserta o actualiza productos.                             | `jsonb`           | Carga masiva comercial.          |
| Configuracion por sede | `sp_branch_unit_of_measure_create`         | Habilita una unidad para una sede.                         | `jsonb`           | Parametrizacion por sede.        |
| Configuracion por sede | `sp_branch_unit_of_measure_get_by_id`      | Consulta una relacion sede-unidad.                         | `jsonb`           | Lectura puntual.                 |
| Configuracion por sede | `sp_branch_unit_of_measure_list`           | Lista relaciones activas o historicas.                     | `setof jsonb`     | Auditoria y operacion.           |
| Configuracion por sede | `sp_branch_unit_of_measure_disable`        | Deshabilita una relacion sin uso operativo.                | `jsonb`           | Baja logica.                     |
| Batch                  | `sp_branch_unit_of_measure_bulk_upsert`    | Inserta o reactiva relaciones sede-unidad.                 | `jsonb`           | Carga masiva.                    |
| Inventario             | `sp_inventory_receipt_create`              | Crea un ingreso de inventario.                             | `jsonb`           | Recepcion de mercancia.          |
| Inventario             | `sp_inventory_receipt_get_by_id`           | Consulta un ingreso.                                       | `jsonb`           | Lectura puntual.                 |
| Inventario             | `sp_inventory_receipt_list`                | Lista ingresos por sede y fechas.                          | `setof jsonb`     | Consulta operativa.              |
| Inventario             | `sp_inventory_receipt_update`              | Ajusta proveedor, fecha o notas.                           | `jsonb`           | Correccion controlada.           |
| Inventario             | `sp_inventory_receipt_disable`             | Deshabilita un ingreso sin items activos.                  | `jsonb`           | Baja logica excepcional.         |
| Batch                  | `sp_inventory_receipt_bulk_create`         | Crea ingresos masivos.                                     | `jsonb`           | Inicializacion o migracion.      |
| Inventario             | `sp_inventory_item_create`                 | Crea un item recibido o derivado.                          | `jsonb`           | Alta controlada de stock.        |
| Inventario             | `sp_inventory_item_get_by_id`              | Consulta un item.                                          | `jsonb`           | Lectura puntual.                 |
| Inventario             | `sp_inventory_item_list`                   | Lista items por sede, producto, clasificacion o estado.    | `setof jsonb`     | Consulta de stock.               |
| Inventario             | `sp_inventory_item_update`                 | Ajusta peso disponible, costo o estado.                    | `jsonb`           | Ajuste controlado.               |
| Inventario             | `sp_inventory_item_disable`                | Deshabilita item sin operaciones activas.                  | `jsonb`           | Baja logica.                     |
| Batch                  | `sp_inventory_item_bulk_create`            | Crea items en lote.                                        | `jsonb`           | Carga inicial.                   |
| Inventario             | `sp_inventory_transformation_create`       | Consume un item origen y crea salidas clasificadas.        | `jsonb`           | Desposte o transformacion.       |
| Inventario             | `sp_inventory_transformation_get_by_id`    | Consulta una transformacion.                               | `jsonb`           | Lectura puntual.                 |
| Inventario             | `sp_inventory_transformation_list`         | Lista transformaciones.                                    | `setof jsonb`     | Seguimiento operativo.           |
| Inventario             | `sp_inventory_transformation_update_notes` | Actualiza notas de la transformacion.                      | `jsonb`           | Mantenimiento menor.             |
| Inventario             | `sp_inventory_transformation_disable`      | Deshabilita transformacion sin salidas activas ni tickets. | `jsonb`           | Excepcion controlada.            |
| Venta                  | `sp_ticket_create`                         | Crea ticket y descuenta inventario del item usado.         | `jsonb`           | Emision manual de ticket.        |
| Venta                  | `sp_ticket_get_by_id`                      | Consulta ticket por id.                                    | `jsonb`           | Lectura puntual.                 |
| Venta                  | `sp_ticket_get_by_barcode`                 | Consulta ticket por codigo de barras.                      | `jsonb`           | Caja o escaneo.                  |
| Venta                  | `sp_ticket_list`                           | Lista tickets.                                             | `setof jsonb`     | Consulta operativa.              |
| Venta                  | `sp_ticket_cancel`                         | Cancela ticket y devuelve peso al inventario.              | `jsonb`           | Reversa antes de venta.          |
| Venta                  | `sp_sale_create_from_ticket`               | Crea una venta desde un ticket.                            | `jsonb`           | Confirmacion comercial.          |
| Venta                  | `sp_sale_get_by_id`                        | Consulta venta por id.                                     | `jsonb`           | Lectura puntual.                 |
| Venta                  | `sp_sale_list`                             | Lista ventas.                                              | `setof jsonb`     | Operacion y control.             |
| Venta                  | `sp_sale_void`                             | Anula una venta sin pagos activos.                         | `jsonb`           | Reversa administrativa.          |
| Pago                   | `sp_sale_payment_create`                   | Registra un pago validando que no exceda la venta.         | `jsonb`           | Recaudo.                         |
| Pago                   | `sp_sale_payment_get_by_id`                | Consulta un pago.                                          | `jsonb`           | Lectura puntual.                 |
| Pago                   | `sp_sale_payment_list_by_sale`             | Lista pagos de una venta.                                  | `setof jsonb`     | Cuadre y seguimiento.            |
| Pago                   | `sp_sale_payment_void`                     | Deshabilita un pago.                                       | `jsonb`           | Reversa administrativa.          |
| Flujo integrado        | `sp_create_ticket_and_reserve_inventory`   | Alias funcional para crear ticket y descontar inventario.  | `jsonb`           | Flujo completo de mostrador.     |
| Flujo integrado        | `sp_confirm_sale_and_register_payment`     | Crea la venta y registra el pago en una sola llamada.      | `jsonb`           | Flujo completo de caja.          |
| Flujo integrado        | `sp_cancel_ticket_and_release_inventory`   | Alias funcional para cancelar ticket y devolver peso.      | `jsonb`           | Reversa de ticket.               |
| Consulta comercial     | `sp_invoice_simple_get_by_sale_id`         | Devuelve factura simple por venta.                         | `jsonb`           | Impresion o visualizacion.       |
| Consulta comercial     | `sp_invoice_simple_get_by_ticket_id`       | Devuelve factura simple a partir del ticket.               | `jsonb`           | Consulta desde codigo de ticket. |


## 7. Explicacion detallada por dominio

### 7.1 Catalogos base

Los catalogos base son la informacion relativamente estable del sistema. Aqui entran sedes, unidades de medida, tipos de proteina y metodos de pago.

Estas funciones existen para que la aplicacion no haga validaciones dispersas. En lugar de dejar que cualquier modulo escriba directo sobre las tablas, cada alta o cambio importante pasa por un mismo punto de entrada.

#### Que validan

- Que los datos obligatorios no vengan vacios.
- Que no se rompan las restricciones unicas ya definidas en la base.
- Que no se deshabilite un registro que todavia tenga uso operativo.

#### Como funcionan los batch

Los batch como `sp_branch_bulk_upsert` o `sp_unit_of_measure_bulk_upsert` reciben un arreglo JSON. Cada elemento del arreglo intenta insertarse o actualizarse:

- Si el codigo no existe, inserta.
- Si el codigo ya existe, actualiza.
- Si una fila falla, se reporta en `details` con el mensaje de error.

Eso permite cargas administrativas sin perder trazabilidad de que paso con cada fila.

#### Ejemplo funcional

```sql
SELECT sp_payment_method_bulk_upsert(
    jsonb_build_array(
        jsonb_build_object(
            'payment_method_code', 'cash',
            'payment_method_name', 'Efectivo'
        ),
        jsonb_build_object(
            'payment_method_code', 'card',
            'payment_method_name', 'Tarjeta'
        )
    )
);
```

### 7.2 Configuracion por sede

`branch_unit_of_measure` resuelve una pregunta importante del negocio: una unidad de medida puede existir globalmente, pero no necesariamente estar habilitada en todas las sedes.

Por eso se separa:

- una cosa es crear la unidad en el catalogo global
- otra cosa es autorizar su uso operativo en una sede concreta

#### Que validan

- Que la sede exista.
- Que la unidad exista.
- Que la relacion no se duplique.
- Que no se deshabilite una relacion que este siendo usada por inventario o tickets activos.

#### Ejemplo funcional

```sql
SELECT sp_branch_unit_of_measure_create(1, 2);
SELECT *
FROM sp_branch_unit_of_measure_list(1, FALSE);
```

### 7.3 Inventario: ingresos e items

Aqui se divide el problema en dos capas:

1. `inventory_receipt` representa el evento de ingreso.
2. `inventory_item` representa la existencia concreta y trazable que luego puede transformarse o venderse.

Esto es importante porque un ingreso documental y un item operativo no son exactamente lo mismo. Un ingreso puede originar uno o mas items, y cada item mantiene su propia trazabilidad.

#### Reglas importantes del item

- El item debe pertenecer a una sede valida.
- El producto debe existir y estar habilitado.
- La unidad del item debe coincidir con la unidad del producto.
- La unidad debe estar habilitada para la sede.
- Un item debe nacer desde un ingreso o desde una transformacion, nunca desde ambos a la vez.
- Si nace desde `inventory_receipt`, debe ser `received`.
- Si nace desde `inventory_transformation`, debe ser `saleable`, `reusable` o `waste`.
- `available_weight` no puede ser negativo ni superar `initial_weight`.

#### Ejemplo funcional

```sql
SELECT sp_inventory_receipt_create(
    1,
    'RCPT-001',
    'Proveedor local',
    CURRENT_TIMESTAMP,
    'Ingreso manual'
);

SELECT sp_inventory_item_create(
    1,
    1,
    1,
    1,
    NULL,
    'ITEM-001',
    'received',
    20.000,
    20.000,
    28000.00,
    'available'
);
```

### 7.4 Transformacion de inventario

Esta es una de las piezas mas importantes del modelo.

Una transformacion toma un item origen y consume una parte de su peso. A partir de ese consumo crea nuevos items de salida. Las salidas pueden ser:

- `saleable`
- `reusable`
- `waste`

#### Que valida

- Que el item origen exista, pertenezca a la sede y este habilitado.
- Que el item origen tenga peso suficiente.
- Que exista al menos una salida.
- Que la suma del peso inicial de las salidas sea exactamente igual al peso consumido.
- Que las salidas derivadas usen una clasificacion valida.

#### Que hace internamente

1. Inserta el registro de `inventory_transformation`.
2. Reduce `available_weight` del item origen.
3. Si el origen queda en cero, cambia el estado a `consumed`.
4. Crea cada item de salida llamando internamente a `sp_inventory_item_create`.

#### Ejemplo funcional

```sql
SELECT sp_inventory_transformation_create(
    1,
    10,
    'TRF-001',
    15.000,
    jsonb_build_array(
        jsonb_build_object(
            'item_number', 'ITEM-SAL-001',
            'item_classification', 'saleable',
            'initial_weight', 12.000,
            'available_weight', 12.000,
            'unit_cost', 30000.00,
            'stock_status', 'available'
        ),
        jsonb_build_object(
            'item_number', 'ITEM-WST-001',
            'item_classification', 'waste',
            'initial_weight', 3.000,
            'available_weight', 0.000,
            'unit_cost', 0.00,
            'stock_status', 'closed'
        )
    )
);
```

### 7.5 Ticket

El ticket representa el momento en que ya se tiene el producto pesado y valorado para el cliente.

No es una venta todavia. Es una evidencia comercial intermedia con:

- producto
- unidad
- peso
- precio
- total
- codigo de barras

#### Que valida

- Que el item exista y pertenezca a la sede.
- Que el producto del ticket coincida con el del item.
- Que la unidad del ticket coincida con la del item.
- Que haya peso disponible suficiente.
- Que la unidad este habilitada para la sede.
- Que el peso sea positivo.

#### Efecto importante

Al crear el ticket, la funcion descuenta el peso del inventario disponible. En este script ese comportamiento representa la "reserva o descuento inmediato" documentado para el flujo.

Si el ticket se cancela con `sp_ticket_cancel`, el peso vuelve al item de inventario.

#### Ejemplo funcional

```sql
SELECT sp_ticket_create(
    1,
    20,
    5,
    2,
    'TKT-001',
    'BC-001',
    'Carne molida',
    45000.00,
    1.200,
    54000.00,
    CURRENT_TIMESTAMP
);
```

### 7.6 Venta

La venta nace desde un ticket. Esto protege la regla de trazabilidad de que no deberia existir una venta suelta sin el respaldo del proceso comercial previo.

#### Reglas importantes

- Cada ticket puede tener como maximo una venta.
- La venta se crea desde una sede y ticket coherentes.
- La venta puede anularse solo si no tiene pagos activos.

#### Ejemplo funcional

```sql
SELECT sp_sale_create_from_ticket(
    1,
    30,
    'SAL-001',
    CURRENT_TIMESTAMP,
    54000.00,
    54000.00
);
```

### 7.7 Pago

El pago se registra sobre una venta.

#### Validaciones importantes

- La venta debe existir y pertenecer a la sede indicada.
- El metodo de pago debe existir.
- El valor pagado debe ser positivo.
- La suma de pagos no puede superar `sale.total_amount`.

#### Ejemplo funcional

```sql
SELECT sp_sale_payment_create(
    1,
    1,
    1,
    'PAY-001',
    54000.00,
    CURRENT_TIMESTAMP
);
```

### 7.8 Flujos integrados

Hay tres SP que facilitan trabajar por flujo y no solo por tabla:

#### `sp_create_ticket_and_reserve_inventory`

Es la forma orientada al negocio de emitir un ticket y descontar inventario. Internamente reutiliza `sp_ticket_create`.

#### `sp_confirm_sale_and_register_payment`

Hace dos cosas en una sola llamada:

1. crea la venta desde el ticket
2. registra el pago

Eso es util cuando la caja quiere confirmar de una vez una venta y su recaudo.

#### `sp_cancel_ticket_and_release_inventory`

Es la forma orientada al negocio de cancelar el ticket y devolver el peso al inventario.

#### Ejemplo funcional

```sql
SELECT sp_confirm_sale_and_register_payment(
    1,
    30,
    'SAL-002',
    1,
    'PAY-002',
    CURRENT_TIMESTAMP,
    CURRENT_TIMESTAMP,
    54000.00,
    54000.00,
    54000.00
);
```

### 7.9 Consulta comercial de factura simple

La factura simple no crea datos nuevos. Lo que hace es construir una vista de lectura amigable para caja, backend o impresion sencilla.

Puedes consultarla desde:

- `sp_invoice_simple_get_by_sale_id`
- `sp_invoice_simple_get_by_ticket_id`

La respuesta incluye:

- nombre de la sede
- numero de venta
- numero de ticket
- producto
- precio unitario
- unidad
- cantidad
- total
- pagos asociados

#### Ejemplo funcional

```sql
SELECT jsonb_pretty(sp_invoice_simple_get_by_sale_id(1));
SELECT jsonb_pretty(sp_invoice_simple_get_by_ticket_id(30));
```

## 8. Ejemplo funcional completo

El ejemplo funcional mas importante no esta solo en esta documentacion: esta implementado de forma ejecutable en `infra/sp/03-casos-de-uso.sql`.

Ese archivo:

1. limpia datos previos del escenario de prueba
2. ejecuta todos los SP al menos una vez
3. registra cada respuesta en una tabla temporal de log
4. construye un flujo completo de inventario, ticket, venta y pago
5. deja consultas finales de factura simple para revisar el resultado comercial

## 9. Flujo completo explicado paso a paso

Para alguien que no conoce el dominio, el flujo principal que demuestra el caso de uso es este:

1. Se crea una sede.
2. Se crean catalogos base: unidad de medida, proteina, metodo de pago y producto.
3. Se habilita la unidad para la sede.
4. Se registra un ingreso de inventario.
5. Se crea un item recibido de inventario.
6. Se transforma parte de ese item en salidas vendibles, reutilizables y desperdicio.
7. Se crea un ticket desde el item vendible.
8. Se confirma la venta desde el ticket.
9. Se registra el pago.
10. Se consulta la factura simple resultante.

Eso es exactamente lo que una API SQL de negocio debe facilitar: operaciones seguras, repetibles y trazables.

## 10. Recomendaciones de uso

- Usa siempre primero el esquema base y luego este paquete.
- Para poblamientos administrativos, prefiere los SP batch en lugar de `INSERT` manuales.
- Para operaciones de negocio, usa los SP integrados cuando quieras proteger mejor el flujo.
- No mezcles escrituras manuales con estos SP si buscas una trazabilidad consistente.

## 11. Limitaciones actuales

Aunque esta exportacion cubre la fuente de verdad documental, hay decisiones que el mismo documento original deja abiertas para una version futura mas refinada:

- estados formales del ticket
- politica exacta de reserva vs descuento inmediato
- reglas mas profundas de anulacion de venta y pago
- politicas avanzadas de concurrencia

Por eso esta implementacion debe verse como una base coherente y funcional, no como el punto final absoluto del dominio.

## 12. Como validar rapidamente que todo funciona

La validacion minima recomendada es:

```bash
psql -v ON_ERROR_STOP=1 -U inventario_user -d inventario -f infra/sp/02-stores-procedures.sql
psql -v ON_ERROR_STOP=1 -U inventario_user -d inventario -f infra/sp/03-casos-de-uso.sql
```

Si el segundo script termina bien, deberias ver:

- un log de ejecucion con cada funcion invocada
- las respuestas JSON de cada paso
- la factura simple final del flujo principal

Con eso ya tienes una comprobacion funcional real, no solo teorica.