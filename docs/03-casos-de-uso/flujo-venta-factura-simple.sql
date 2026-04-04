-- Caso de uso SQL: flujo completo desde la solicitud del cliente
-- hasta la generacion de una factura simple para una carniceria.
--
-- Referencias:
-- - docs/01-problema/carniceriaLogica.md
-- - docs/02-diseno/postgresql-schema.sql
-- - infra/docker-compose.yml
--
-- Precondiciones:
-- 1. La base de datos PostgreSQL ya debe existir y aceptar conexiones.
-- 2. El esquema de docs/02-diseno/postgresql-schema.sql debe ejecutarse antes.
-- 3. Se recomienda ejecutar con psql usando ON_ERROR_STOP=1.
--
-- Ejemplo:
-- psql -v ON_ERROR_STOP=1 -U inventario_user -d inventario -f docs/03-casos-de-uso/flujo-venta-factura-simple.sql

BEGIN;

-- ============================================================
-- 0. Limpieza controlada del subconjunto creado por este caso
-- ============================================================

DELETE FROM sale_payment
WHERE sale_id IN (
    SELECT s.sale_id
    FROM sale s
    JOIN branch b
        ON b.branch_id = s.branch_id
    WHERE b.branch_code = 'CU-SUC-001'
      AND s.sale_number = 'SAL-CU-0001'
);

DELETE FROM sale
WHERE branch_id IN (
    SELECT branch_id
    FROM branch
    WHERE branch_code = 'CU-SUC-001'
)
  AND sale_number = 'SAL-CU-0001';

DELETE FROM ticket
WHERE branch_id IN (
    SELECT branch_id
    FROM branch
    WHERE branch_code = 'CU-SUC-001'
)
  AND ticket_number = 'TKT-CU-0001';

DELETE FROM inventory_item
WHERE branch_id IN (
    SELECT branch_id
    FROM branch
    WHERE branch_code = 'CU-SUC-001'
)
  AND item_number IN ('ITEM-CU-SAL-0001', 'ITEM-CU-WST-0001');

DELETE FROM inventory_transformation
WHERE branch_id IN (
    SELECT branch_id
    FROM branch
    WHERE branch_code = 'CU-SUC-001'
)
  AND transformation_number = 'TRF-CU-0001';

DELETE FROM inventory_item
WHERE branch_id IN (
    SELECT branch_id
    FROM branch
    WHERE branch_code = 'CU-SUC-001'
)
  AND item_number = 'ITEM-CU-RCV-0001';

DELETE FROM inventory_receipt
WHERE branch_id IN (
    SELECT branch_id
    FROM branch
    WHERE branch_code = 'CU-SUC-001'
)
  AND receipt_number = 'RCPT-CU-0001';

DELETE FROM product
WHERE product_code = 'MOLIDA-CU-001';

DELETE FROM payment_method
WHERE payment_method_code = 'cash_cu_001';

DELETE FROM protein_type
WHERE protein_code = 'beef_cu_001';

DELETE FROM branch_unit_of_measure
WHERE branch_id IN (
    SELECT branch_id
    FROM branch
    WHERE branch_code = 'CU-SUC-001'
)
  AND unit_of_measure_id IN (
    SELECT unit_of_measure_id
    FROM unit_of_measure
    WHERE unit_code = 'lb_cu_001'
);

DELETE FROM unit_of_measure
WHERE unit_code = 'lb_cu_001';

DELETE FROM branch
WHERE branch_code = 'CU-SUC-001';

-- ============================================================
-- 1. Preparacion minima de catalogos y datos base
-- ============================================================

DO $$
DECLARE
    v_branch_id bigint;
    v_unit_of_measure_id bigint;
    v_protein_type_id bigint;
    v_product_id bigint;
    v_payment_method_id bigint;
    v_inventory_receipt_id bigint;
    v_received_item_id bigint;
    v_transformation_id bigint;
    v_saleable_item_id bigint;
    v_ticket_id bigint;
    v_sale_id bigint;
    v_requested_weight numeric(14,3) := 1.200;
    v_unit_price numeric(14,2) := 45000.00;
    v_total_amount numeric(14,2);
BEGIN
    v_total_amount := ROUND(v_requested_weight * v_unit_price, 2);

    -- 1.1 Sede del caso de uso
    INSERT INTO branch (
        branch_code,
        branch_name,
        address,
        phone_number
    )
    VALUES (
        'CU-SUC-001',
        'Carniceria Barrio Centro',
        'Calle 10 # 15-25',
        '3001234567'
    )
    RETURNING branch_id INTO v_branch_id;

    -- 1.2 Unidad de medida operativa
    INSERT INTO unit_of_measure (
        unit_code,
        unit_name,
        symbol,
        weight_in_grams
    )
    VALUES (
        'lb_cu_001',
        'Libra caso de uso',
        'lb-cu',
        453.592
    )
    RETURNING unit_of_measure_id INTO v_unit_of_measure_id;

    INSERT INTO branch_unit_of_measure (
        branch_id,
        unit_of_measure_id
    )
    VALUES (
        v_branch_id,
        v_unit_of_measure_id
    );

    -- 1.3 Catalogos comerciales minimos
    INSERT INTO protein_type (
        protein_code,
        protein_name
    )
    VALUES (
        'beef_cu_001',
        'Res caso de uso'
    )
    RETURNING protein_type_id INTO v_protein_type_id;

    INSERT INTO product (
        protein_type_id,
        unit_of_measure_id,
        product_code,
        product_name,
        current_unit_price,
        is_weighable
    )
    VALUES (
        v_protein_type_id,
        v_unit_of_measure_id,
        'MOLIDA-CU-001',
        'Carne molida',
        v_unit_price,
        TRUE
    )
    RETURNING product_id INTO v_product_id;

    INSERT INTO payment_method (
        payment_method_code,
        payment_method_name
    )
    VALUES (
        'cash_cu_001',
        'Efectivo caso de uso'
    )
    RETURNING payment_method_id INTO v_payment_method_id;

    -- 1.4 Ingreso inicial de inventario
    INSERT INTO inventory_receipt (
        branch_id,
        receipt_number,
        supplier_name,
        received_at,
        notes
    )
    VALUES (
        v_branch_id,
        'RCPT-CU-0001',
        'Proveedor Ganadero Central',
        TIMESTAMP '2026-04-04 07:30:00',
        'Ingreso inicial para documentar el caso de uso comercial.'
    )
    RETURNING inventory_receipt_id INTO v_inventory_receipt_id;

    INSERT INTO inventory_item (
        branch_id,
        product_id,
        unit_of_measure_id,
        inventory_receipt_id,
        parent_transformation_id,
        item_number,
        item_classification,
        initial_weight,
        available_weight,
        unit_cost,
        stock_status
    )
    VALUES (
        v_branch_id,
        v_product_id,
        v_unit_of_measure_id,
        v_inventory_receipt_id,
        NULL,
        'ITEM-CU-RCV-0001',
        'received',
        20.000,
        20.000,
        28000.00,
        'available'
    )
    RETURNING inventory_item_id INTO v_received_item_id;

    -- 1.5 Transformacion minima desde pieza grande a corte vendible
    INSERT INTO inventory_transformation (
        branch_id,
        source_inventory_item_id,
        transformation_number,
        consumed_weight,
        performed_at,
        notes
    )
    VALUES (
        v_branch_id,
        v_received_item_id,
        'TRF-CU-0001',
        15.000,
        TIMESTAMP '2026-04-04 08:15:00',
        'Desposte minimo para obtener carne molida lista para la venta.'
    )
    RETURNING inventory_transformation_id INTO v_transformation_id;

    INSERT INTO inventory_item (
        branch_id,
        product_id,
        unit_of_measure_id,
        inventory_receipt_id,
        parent_transformation_id,
        item_number,
        item_classification,
        initial_weight,
        available_weight,
        unit_cost,
        stock_status
    )
    VALUES (
        v_branch_id,
        v_product_id,
        v_unit_of_measure_id,
        NULL,
        v_transformation_id,
        'ITEM-CU-SAL-0001',
        'saleable',
        12.000,
        12.000,
        30000.00,
        'available'
    )
    RETURNING inventory_item_id INTO v_saleable_item_id;

    INSERT INTO inventory_item (
        branch_id,
        product_id,
        unit_of_measure_id,
        inventory_receipt_id,
        parent_transformation_id,
        item_number,
        item_classification,
        initial_weight,
        available_weight,
        unit_cost,
        stock_status
    )
    VALUES (
        v_branch_id,
        v_product_id,
        v_unit_of_measure_id,
        NULL,
        v_transformation_id,
        'ITEM-CU-WST-0001',
        'waste',
        3.000,
        0.000,
        0.00,
        'closed'
    );

    -- 1.6 Solicitud del cliente: 1.2 libras de carne molida
    -- 1.7 Pesaje y generacion del ticket
    INSERT INTO ticket (
        branch_id,
        inventory_item_id,
        product_id,
        unit_of_measure_id,
        ticket_number,
        barcode,
        product_name_snapshot,
        unit_price_snapshot,
        weight_snapshot,
        total_snapshot,
        printed_at
    )
    VALUES (
        v_branch_id,
        v_saleable_item_id,
        v_product_id,
        v_unit_of_measure_id,
        'TKT-CU-0001',
        'BC-CU-0001',
        'Carne molida',
        v_unit_price,
        v_requested_weight,
        v_total_amount,
        TIMESTAMP '2026-04-04 08:45:00'
    )
    RETURNING ticket_id INTO v_ticket_id;

    -- 1.8 Ajuste del inventario disponible despues del pesaje para venta
    UPDATE inventory_item
    SET available_weight = available_weight - v_requested_weight
    WHERE branch_id = v_branch_id
      AND inventory_item_id = v_saleable_item_id;

    -- 1.9 Registro de venta y pago en caja
    INSERT INTO sale (
        branch_id,
        ticket_id,
        sale_number,
        sale_at,
        subtotal_amount,
        total_amount
    )
    VALUES (
        v_branch_id,
        v_ticket_id,
        'SAL-CU-0001',
        TIMESTAMP '2026-04-04 09:00:00',
        v_total_amount,
        v_total_amount
    )
    RETURNING sale_id INTO v_sale_id;

    INSERT INTO sale_payment (
        sale_id,
        payment_method_id,
        branch_id,
        payment_reference,
        paid_amount,
        paid_at
    )
    VALUES (
        v_sale_id,
        v_payment_method_id,
        v_branch_id,
        'PAY-CU-0001',
        v_total_amount,
        TIMESTAMP '2026-04-04 09:02:00'
    );
END
$$;

COMMIT;

-- ============================================================
-- 2. Lectura comercial del ticket en caja
-- ============================================================

SELECT
    b.branch_name,
    t.ticket_number,
    t.barcode,
    t.product_name_snapshot AS product_name,
    t.unit_price_snapshot AS unit_price,
    u.symbol AS unit_symbol,
    t.weight_snapshot AS requested_weight,
    t.total_snapshot AS line_total,
    t.printed_at
FROM ticket t
JOIN branch b
    ON b.branch_id = t.branch_id
JOIN unit_of_measure u
    ON u.unit_of_measure_id = t.unit_of_measure_id
WHERE b.branch_code = 'CU-SUC-001'
  AND t.ticket_number = 'TKT-CU-0001';

-- ============================================================
-- 3. Factura simple resultante del caso de uso
-- ============================================================

SELECT
    b.branch_name,
    s.sale_number,
    t.ticket_number,
    t.product_name_snapshot AS product_name,
    t.unit_price_snapshot AS unit_price,
    u.symbol AS unit_symbol,
    t.weight_snapshot AS quantity,
    t.total_snapshot AS product_total,
    s.total_amount AS total_to_pay,
    pm.payment_method_name,
    sp.payment_reference,
    s.sale_at
FROM sale s
JOIN ticket t
    ON t.branch_id = s.branch_id
   AND t.ticket_id = s.ticket_id
JOIN sale_payment sp
    ON sp.branch_id = s.branch_id
   AND sp.sale_id = s.sale_id
JOIN payment_method pm
    ON pm.payment_method_id = sp.payment_method_id
JOIN branch b
    ON b.branch_id = s.branch_id
JOIN unit_of_measure u
    ON u.unit_of_measure_id = t.unit_of_measure_id
WHERE b.branch_code = 'CU-SUC-001'
  AND s.sale_number = 'SAL-CU-0001';
