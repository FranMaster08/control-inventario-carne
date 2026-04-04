## 1. Preparar el artefacto del caso de uso

- [x] 1.1 Crear el directorio `docs/03-casos-de-uso` si aún no existe y definir el nombre del archivo SQL del caso de uso.
- [x] 1.2 Redactar el encabezado del script con el propósito del caso de uso, precondiciones de ejecución y referencias a `docs/01-problema/carniceriaLogica.md`, `docs/02-diseno/postgresql-schema.sql` e `infra/docker-compose.yml`.
- [x] 1.3 Definir identificadores de negocio exclusivos para la sede, producto, tiquete, venta y pago del caso de uso, de forma que el script pueda reejecutarse sin colisiones innecesarias.

## 2. Construir la preparación mínima de datos

- [x] 2.1 Implementar las inserciones o validaciones previas para `branch`, `unit_of_measure`, `branch_unit_of_measure`, `protein_type`, `product` y `payment_method`.
- [x] 2.2 Implementar el ingreso base de inventario mediante `inventory_receipt` y el `inventory_item` origen necesario para el flujo.
- [x] 2.3 Implementar la transformación mínima que produzca el `inventory_item` comercializable que será usado para generar el `ticket`.

## 3. Implementar el flujo comercial extremo a extremo

- [x] 3.1 Insertar el `ticket` usando un `inventory_item` vendible válido y conservar los snapshots comerciales requeridos.
- [x] 3.2 Agregar la consulta intermedia que represente la lectura del `ticket` en caja antes de registrar la venta.
- [x] 3.3 Insertar la `sale` y al menos un `sale_payment` enlazados al `ticket`, asegurando trazabilidad uno a uno y montos coherentes con el total vendido.

## 4. Verificar y documentar el resultado

- [x] 4.1 Agregar la consulta final que proyecte la información de la factura sencilla con producto, precio unitario, cantidad, total y total a pagar.
- [x] 4.2 Ejecutar primero `docs/02-diseno/postgresql-schema.sql` y luego el nuevo script sobre la base PostgreSQL levantada con Docker para comprobar que el flujo corre completo.
- [x] 4.3 Ajustar comentarios, orden de sentencias y validaciones finales para que el archivo quede claro como evidencia funcional y técnica del caso de uso.
