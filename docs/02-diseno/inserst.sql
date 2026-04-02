-- Script de datos semilla para la base de datos de la carniceria.
-- Este archivo asume una base vacia creada previamente con postgresql-schema.sql.
-- El nombre `inserst.sql` se conserva segun el requerimiento del cambio.

BEGIN;

-- 1. Sedes
INSERT INTO branch (
    branch_id,
    branch_code,
    branch_name,
    address,
    phone_number
)
VALUES
    (1, 'BR-001', 'Sede Centro', 'Calle 10 # 8-15, Centro', '3001000001'),
    (2, 'BR-002', 'Sede Norte', 'Carrera 15 # 92-40, Norte', '3001000002'),
    (3, 'BR-003', 'Sede Sur', 'Avenida 68 # 24-12, Sur', '3001000003'),
    (4, 'BR-004', 'Sede Oriente', 'Calle 44 # 27-08, Oriente', '3001000004'),
    (5, 'BR-005', 'Sede Occidente', 'Avenida 80 # 52-21, Occidente', '3001000005'),
    (6, 'BR-006', 'Sede Prado', 'Carrera 50 # 61-33, Prado', '3001000006'),
    (7, 'BR-007', 'Sede Laureles', 'Circular 73 # 39-20, Laureles', '3001000007'),
    (8, 'BR-008', 'Sede Kennedy', 'Transversal 78 # 39-55, Kennedy', '3001000008'),
    (9, 'BR-009', 'Sede San Javier', 'Calle 45 # 98-12, San Javier', '3001000009'),
    (10, 'BR-010', 'Sede Envigado', 'Carrera 43A # 30 Sur-15, Envigado', '3001000010');

-- 2. Unidades de medida
INSERT INTO unit_of_measure (
    unit_of_measure_id,
    unit_code,
    unit_name,
    symbol,
    weight_in_grams
)
VALUES
    (1, 'lb', 'Libra', 'lb', 453.592),
    (2, 'kg', 'Kilogramo', 'kg', 1000.000),
    (3, 'g', 'Gramo', 'g', 1.000),
    (4, 'oz', 'Onza', 'oz', 28.350),
    (5, 'arroba', 'Arroba', '@', 12500.000),
    (6, 'quintal', 'Quintal', 'qq', 50000.000),
    (7, 'media-libra', 'Media libra', 'mlb', 226.796),
    (8, 'cuarto-libra', 'Cuarto de libra', 'qlb', 113.398),
    (9, 'hg', 'Hectogramo', 'hg', 100.000),
    (10, 'tonelada', 'Tonelada', 't', 1000000.000);

-- 3. Tipos de proteina
INSERT INTO protein_type (
    protein_type_id,
    protein_code,
    protein_name
)
VALUES
    (1, 'beef', 'Res'),
    (2, 'pork', 'Cerdo'),
    (3, 'chicken', 'Pollo'),
    (4, 'fish', 'Pescado');

-- 4. Metodos de pago
INSERT INTO payment_method (
    payment_method_id,
    payment_method_code,
    payment_method_name
)
VALUES
    (1, 'cash', 'Efectivo'),
    (2, 'transfer', 'Transferencia'),
    (3, 'qr', 'QR'),
    (4, 'debit_card', 'Tarjeta debito'),
    (5, 'credit_card', 'Tarjeta credito');

-- 5. Todas las unidades quedan habilitadas para todas las sedes
INSERT INTO branch_unit_of_measure (
    branch_unit_of_measure_id,
    branch_id,
    unit_of_measure_id
)
SELECT
    ((b.branch_id - 1) * 10) + u.unit_of_measure_id AS branch_unit_of_measure_id,
    b.branch_id,
    u.unit_of_measure_id
FROM branch b
CROSS JOIN unit_of_measure u
ORDER BY b.branch_id, u.unit_of_measure_id;

-- 6. Catalogo de productos realista en espanol
WITH product_seed (
    product_id,
    protein_type_id,
    unit_of_measure_id,
    product_code,
    product_name,
    current_unit_price
) AS (
    VALUES
        (1, 1, 1, 'RES-001', 'Bistec de res', 50000.00),
        (2, 1, 1, 'RES-002', 'Carne molida de res', 45000.00),
        (3, 1, 1, 'RES-003', 'Lomo fino de res', 62000.00),
        (4, 1, 1, 'RES-004', 'Costilla de res', 48000.00),
        (5, 1, 1, 'RES-005', 'Falda de res', 42000.00),
        (6, 1, 1, 'RES-006', 'Chuleta de res', 52000.00),
        (7, 1, 1, 'RES-007', 'Espaldilla de res', 47000.00),
        (8, 1, 1, 'RES-008', 'Tapa de cuadril de res', 55000.00),
        (9, 1, 1, 'RES-009', 'Entrana de res', 58000.00),
        (10, 1, 1, 'RES-010', 'Colita de cuadril de res', 56000.00),
        (11, 1, 1, 'RES-011', 'Sobrebarriga de res', 46000.00),
        (12, 1, 1, 'RES-012', 'Morrillo de res', 44000.00),
        (13, 1, 1, 'RES-013', 'Muchacho redondo de res', 51000.00),
        (14, 1, 1, 'RES-014', 'Muchacho cuadrado de res', 49500.00),
        (15, 1, 1, 'RES-015', 'Punta de anca de res', 59000.00),
        (16, 1, 1, 'RES-016', 'Solomo extranjero de res', 57500.00),
        (17, 1, 1, 'RES-017', 'Solomo nacional de res', 54500.00),
        (18, 1, 1, 'RES-018', 'Paletero de res', 43000.00),
        (19, 1, 1, 'RES-019', 'Lagarto de res', 41000.00),
        (20, 1, 2, 'RES-020', 'Higado de res', 24000.00),
        (21, 1, 2, 'RES-021', 'Mondongo de res', 22000.00),
        (22, 1, 2, 'RES-022', 'Cola de res', 35000.00),
        (23, 1, 2, 'RES-023', 'Hueso carnudo de res', 18000.00),
        (24, 1, 2, 'RES-024', 'Grasa de res para proceso', 12000.00),
        (25, 1, 2, 'RES-025', 'Recorte de res para merma', 5000.00),
        (26, 2, 1, 'CER-001', 'Lomo de cerdo', 32000.00),
        (27, 2, 1, 'CER-002', 'Chuleta de cerdo', 30000.00),
        (28, 2, 1, 'CER-003', 'Costilla de cerdo', 34000.00),
        (29, 2, 1, 'CER-004', 'Pierna de cerdo', 28000.00),
        (30, 2, 1, 'CER-005', 'Paleta de cerdo', 27000.00),
        (31, 2, 1, 'CER-006', 'Panceta de cerdo', 36000.00),
        (32, 2, 1, 'CER-007', 'Jamon fresco de cerdo', 29500.00),
        (33, 2, 1, 'CER-008', 'Tocino de cerdo', 33000.00),
        (34, 2, 1, 'CER-009', 'Carre de cerdo', 39000.00),
        (35, 2, 1, 'CER-010', 'Solomillo de cerdo', 41000.00),
        (36, 2, 1, 'CER-011', 'Pecho de cerdo', 29000.00),
        (37, 2, 1, 'CER-012', 'Costilla baby de cerdo', 42000.00),
        (38, 2, 1, 'CER-013', 'Bondiola de cerdo', 36500.00),
        (39, 2, 1, 'CER-014', 'Pernil de cerdo', 31000.00),
        (40, 2, 1, 'CER-015', 'Costilla cargada de cerdo', 34500.00),
        (41, 2, 1, 'CER-016', 'Cabeza de lomo de cerdo', 35500.00),
        (42, 2, 1, 'CER-017', 'Lomo vetado de cerdo', 37000.00),
        (43, 2, 1, 'CER-018', 'Costilla especial de cerdo', 38000.00),
        (44, 2, 1, 'CER-019', 'Chicharron carnudo', 26000.00),
        (45, 2, 2, 'CER-020', 'Higado de cerdo', 17000.00),
        (46, 2, 2, 'CER-021', 'Oreja de cerdo', 14500.00),
        (47, 2, 2, 'CER-022', 'Manitas de cerdo', 15500.00),
        (48, 2, 2, 'CER-023', 'Hueso carnudo de cerdo', 13000.00),
        (49, 2, 2, 'CER-024', 'Grasa de cerdo para proceso', 9000.00),
        (50, 2, 2, 'CER-025', 'Recorte de cerdo para merma', 4000.00),
        (51, 3, 1, 'POL-001', 'Pechuga de pollo', 16000.00),
        (52, 3, 1, 'POL-002', 'Filete de pechuga de pollo', 18000.00),
        (53, 3, 1, 'POL-003', 'Muslo de pollo', 12500.00),
        (54, 3, 1, 'POL-004', 'Pierna de pollo', 12000.00),
        (55, 3, 1, 'POL-005', 'Ala de pollo', 11000.00),
        (56, 3, 1, 'POL-006', 'Contramuslo de pollo', 13500.00),
        (57, 3, 2, 'POL-007', 'Pollo entero', 10500.00),
        (58, 3, 1, 'POL-008', 'Pollo deshuesado en tiras', 17500.00),
        (59, 3, 1, 'POL-009', 'Medialuna de pechuga', 15500.00),
        (60, 3, 2, 'POL-010', 'Carcasa de pollo', 8000.00),
        (61, 3, 2, 'POL-011', 'Menudencias de pollo', 7000.00),
        (62, 3, 2, 'POL-012', 'Higado de pollo', 8500.00),
        (63, 3, 2, 'POL-013', 'Molleja de pollo', 9200.00),
        (64, 3, 1, 'POL-014', 'Pechuga con hueso', 14500.00),
        (65, 3, 1, 'POL-015', 'Suprema de pollo', 17000.00),
        (66, 3, 2, 'POL-016', 'Pollo para sudado', 11200.00),
        (67, 3, 2, 'POL-017', 'Pollo troceado', 11800.00),
        (68, 3, 1, 'POL-018', 'Picada de pollo', 9800.00),
        (69, 3, 1, 'POL-019', 'Puntas de ala de pollo', 9300.00),
        (70, 3, 2, 'POL-020', 'Rabadilla de pollo', 7600.00),
        (71, 3, 2, 'POL-021', 'Cuello de pollo', 6800.00),
        (72, 3, 2, 'POL-022', 'Hueso de pollo para caldo', 6000.00),
        (73, 3, 2, 'POL-023', 'Grasa de pollo para proceso', 5200.00),
        (74, 3, 2, 'POL-024', 'Recorte de pollo aprovechable', 6500.00),
        (75, 3, 2, 'POL-025', 'Recorte de pollo para merma', 3000.00),
        (76, 4, 1, 'PES-001', 'Filete de tilapia', 26000.00),
        (77, 4, 1, 'PES-002', 'Filete de merluza', 28000.00),
        (78, 4, 1, 'PES-003', 'Filete de salmon', 49000.00),
        (79, 4, 2, 'PES-004', 'Mojarra entera', 21000.00),
        (80, 4, 2, 'PES-005', 'Pargo entero', 33000.00),
        (81, 4, 1, 'PES-006', 'Atun fresco', 36000.00),
        (82, 4, 2, 'PES-007', 'Bacalao fresco', 31000.00),
        (83, 4, 2, 'PES-008', 'Sardina fresca', 18000.00),
        (84, 4, 2, 'PES-009', 'Trucha entera', 29000.00),
        (85, 4, 1, 'PES-010', 'Bagre en rodajas', 24000.00),
        (86, 4, 2, 'PES-011', 'Corvina entera', 34000.00),
        (87, 4, 2, 'PES-012', 'Robalo entero', 37000.00),
        (88, 4, 1, 'PES-013', 'Sierra en posta', 25500.00),
        (89, 4, 1, 'PES-014', 'Cazon en posta', 26500.00),
        (90, 4, 1, 'PES-015', 'Filete de basa', 22000.00),
        (91, 4, 1, 'PES-016', 'Filete de robalo', 41000.00),
        (92, 4, 1, 'PES-017', 'Filete de corvina', 38500.00),
        (93, 4, 2, 'PES-018', 'Cabeza de pescado para caldo', 12000.00),
        (94, 4, 2, 'PES-019', 'Espinazo de pescado', 9500.00),
        (95, 4, 1, 'PES-020', 'Posta de salmon', 52000.00),
        (96, 4, 2, 'PES-021', 'Mojarra limpia', 23000.00),
        (97, 4, 2, 'PES-022', 'Trucha mariposa', 30500.00),
        (98, 4, 2, 'PES-023', 'Cola de pescado para proceso', 11000.00),
        (99, 4, 2, 'PES-024', 'Recorte de pescado aprovechable', 9000.00),
        (100, 4, 2, 'PES-025', 'Recorte de pescado para merma', 3500.00)
)
INSERT INTO product (
    product_id,
    protein_type_id,
    unit_of_measure_id,
    product_code,
    product_name,
    current_unit_price
)
SELECT
    product_id,
    protein_type_id,
    unit_of_measure_id,
    product_code,
    product_name,
    current_unit_price
FROM product_seed
ORDER BY product_id;

-- 7. Ingresos de inventario: 100 por sede
INSERT INTO inventory_receipt (
    inventory_receipt_id,
    branch_id,
    receipt_number,
    supplier_name,
    received_at,
    notes
)
SELECT
    ((b.branch_id - 1) * 100) + r.receipt_seq AS inventory_receipt_id,
    b.branch_id,
    'RCPT-B' || LPAD(b.branch_id::text, 2, '0') || '-' || LPAD(r.receipt_seq::text, 4, '0') AS receipt_number,
    CASE ((r.receipt_seq - 1) % 10) + 1
        WHEN 1 THEN 'Frigorifico San Miguel'
        WHEN 2 THEN 'Distribuidora La 80'
        WHEN 3 THEN 'Ganados del Valle'
        WHEN 4 THEN 'Cortes Premium del Norte'
        WHEN 5 THEN 'Proveedor Campesino del Sur'
        WHEN 6 THEN 'Carnes La Central'
        WHEN 7 THEN 'Avicola El Cedro'
        WHEN 8 THEN 'Pesquera del Pacifico'
        WHEN 9 THEN 'Aliados de Cerdo Andino'
        ELSE 'Abastecimientos Plaza Mayor'
    END AS supplier_name,
    TIMESTAMP '2026-01-01 05:00:00'
        + (((b.branch_id * 11) + (r.receipt_seq * 3)) % 59) * INTERVAL '1 day'
        + ((b.branch_id + r.receipt_seq) % 6) * INTERVAL '1 hour'
        + ((r.receipt_seq * 7) % 50) * INTERVAL '1 minute' AS received_at,
    'Ingreso programado para abastecer cortes frescos de mostrador' AS notes
FROM branch b
CROSS JOIN GENERATE_SERIES(1, 100) AS r(receipt_seq)
ORDER BY b.branch_id, r.receipt_seq;

-- 8. Items recibidos que luego se transforman
WITH source_seed AS (
    SELECT
        b.branch_id,
        r.receipt_seq,
        ((r.receipt_seq - 1) / 25) + 1 AS protein_group,
        100000 + ((b.branch_id - 1) * 100) + r.receipt_seq AS inventory_item_id,
        ((b.branch_id - 1) * 100) + r.receipt_seq AS inventory_receipt_id
    FROM branch b
    CROSS JOIN GENERATE_SERIES(1, 100) AS r(receipt_seq)
)
INSERT INTO inventory_item (
    inventory_item_id,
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
SELECT
    s.inventory_item_id,
    s.branch_id,
    ((s.protein_group - 1) * 25) + (((s.receipt_seq - 1) % 5) + 1) AS product_id,
    p.unit_of_measure_id,
    s.inventory_receipt_id,
    NULL,
    'ITEM-REC-B' || LPAD(s.branch_id::text, 2, '0') || '-' || LPAD(s.receipt_seq::text, 4, '0') AS item_number,
    'received',
    CASE s.protein_group
        WHEN 1 THEN (34 + ((s.receipt_seq + s.branch_id) % 10) * 1.3)::numeric(14,3)
        WHEN 2 THEN (30 + ((s.receipt_seq + s.branch_id) % 10) * 1.1)::numeric(14,3)
        WHEN 3 THEN (22 + ((s.receipt_seq + s.branch_id) % 8) * 0.9)::numeric(14,3)
        ELSE (20 + ((s.receipt_seq + s.branch_id) % 8) * 0.8)::numeric(14,3)
    END AS initial_weight,
    0::numeric(14,3) AS available_weight,
    ROUND(p.current_unit_price * 0.58, 2) AS unit_cost,
    'consumed' AS stock_status
FROM source_seed s
JOIN product p
    ON p.product_id = ((s.protein_group - 1) * 25) + (((s.receipt_seq - 1) % 5) + 1)
ORDER BY s.branch_id, s.receipt_seq;

-- 9. Transformaciones: 100 por sede, una por cada item recibido
WITH transformation_seed AS (
    SELECT
        b.branch_id,
        r.receipt_seq,
        ((r.receipt_seq - 1) / 25) + 1 AS protein_group
    FROM branch b
    CROSS JOIN GENERATE_SERIES(1, 100) AS r(receipt_seq)
)
INSERT INTO inventory_transformation (
    inventory_transformation_id,
    branch_id,
    source_inventory_item_id,
    transformation_number,
    consumed_weight,
    performed_at,
    notes
)
SELECT
    200000 + ((t.branch_id - 1) * 100) + t.receipt_seq AS inventory_transformation_id,
    t.branch_id,
    100000 + ((t.branch_id - 1) * 100) + t.receipt_seq AS source_inventory_item_id,
    'TRF-B' || LPAD(t.branch_id::text, 2, '0') || '-' || LPAD(t.receipt_seq::text, 4, '0') AS transformation_number,
    CASE t.protein_group
        WHEN 1 THEN (34 + ((t.receipt_seq + t.branch_id) % 10) * 1.3)::numeric(14,3)
        WHEN 2 THEN (30 + ((t.receipt_seq + t.branch_id) % 10) * 1.1)::numeric(14,3)
        WHEN 3 THEN (22 + ((t.receipt_seq + t.branch_id) % 8) * 0.9)::numeric(14,3)
        ELSE (20 + ((t.receipt_seq + t.branch_id) % 8) * 0.8)::numeric(14,3)
    END AS consumed_weight,
    ir.received_at + INTERVAL '2 hours' + ((t.receipt_seq + t.branch_id) % 4) * INTERVAL '15 minutes' AS performed_at,
    'Desposte para surtir mostrador y separar subproductos aprovechables' AS notes
FROM transformation_seed t
JOIN inventory_receipt ir
    ON ir.inventory_receipt_id = ((t.branch_id - 1) * 100) + t.receipt_seq
ORDER BY t.branch_id, t.receipt_seq;

-- 10. Items hijos de las transformaciones: 10 vendibles, 1 reusable y 1 waste por transformacion
WITH child_seed AS (
    SELECT
        b.branch_id,
        r.receipt_seq,
        c.child_seq,
        ((r.receipt_seq - 1) / 25) + 1 AS protein_group,
        CASE
            WHEN c.child_seq <= 10 THEN (( ((r.receipt_seq - 1) / 25) ) * 25) + ((((r.receipt_seq - 1) * 10 + c.child_seq - 1) % 25) + 1)
            WHEN c.child_seq = 11 THEN (((((r.receipt_seq - 1) / 25) + 1) - 1) * 25) + 24
            ELSE (((((r.receipt_seq - 1) / 25) + 1) - 1) * 25) + 25
        END AS product_id
    FROM branch b
    CROSS JOIN GENERATE_SERIES(1, 100) AS r(receipt_seq)
    CROSS JOIN GENERATE_SERIES(1, 12) AS c(child_seq)
)
INSERT INTO inventory_item (
    inventory_item_id,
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
SELECT
    300000 + ((cs.branch_id - 1) * 1200) + ((cs.receipt_seq - 1) * 12) + cs.child_seq AS inventory_item_id,
    cs.branch_id,
    cs.product_id,
    p.unit_of_measure_id,
    NULL,
    200000 + ((cs.branch_id - 1) * 100) + cs.receipt_seq AS parent_transformation_id,
    CASE
        WHEN cs.child_seq <= 10 THEN 'ITEM-SAL-B' || LPAD(cs.branch_id::text, 2, '0') || '-' || LPAD((((cs.receipt_seq - 1) * 10) + cs.child_seq)::text, 6, '0')
        WHEN cs.child_seq = 11 THEN 'ITEM-REU-B' || LPAD(cs.branch_id::text, 2, '0') || '-' || LPAD(cs.receipt_seq::text, 4, '0')
        ELSE 'ITEM-WST-B' || LPAD(cs.branch_id::text, 2, '0') || '-' || LPAD(cs.receipt_seq::text, 4, '0')
    END AS item_number,
    CASE
        WHEN cs.child_seq <= 10 THEN 'saleable'
        WHEN cs.child_seq = 11 THEN 'reusable'
        ELSE 'waste'
    END AS item_classification,
    CASE
        WHEN cs.child_seq <= 10 THEN
            CASE cs.protein_group
                WHEN 1 THEN ROUND((1.60 + (((cs.receipt_seq + cs.child_seq) % 8) * 0.22) + ((cs.branch_id - 1) * 0.02))::numeric, 3)
                WHEN 2 THEN ROUND((1.40 + (((cs.receipt_seq + cs.child_seq) % 8) * 0.18) + ((cs.branch_id - 1) * 0.02))::numeric, 3)
                WHEN 3 THEN ROUND((1.10 + (((cs.receipt_seq + cs.child_seq) % 8) * 0.12) + ((cs.branch_id - 1) * 0.02))::numeric, 3)
                ELSE ROUND((0.90 + (((cs.receipt_seq + cs.child_seq) % 8) * 0.14) + ((cs.branch_id - 1) * 0.02))::numeric, 3)
            END
        WHEN cs.child_seq = 11 THEN
            CASE cs.protein_group
                WHEN 1 THEN (3.200 + ((cs.branch_id - 1) * 0.03))::numeric(14,3)
                WHEN 2 THEN (2.700 + ((cs.branch_id - 1) * 0.03))::numeric(14,3)
                WHEN 3 THEN (1.800 + ((cs.branch_id - 1) * 0.03))::numeric(14,3)
                ELSE (1.600 + ((cs.branch_id - 1) * 0.03))::numeric(14,3)
            END
        ELSE
            CASE cs.protein_group
                WHEN 1 THEN 1.400::numeric(14,3)
                WHEN 2 THEN 1.200::numeric(14,3)
                WHEN 3 THEN 0.900::numeric(14,3)
                ELSE 0.800::numeric(14,3)
            END
    END AS initial_weight,
    CASE
        WHEN cs.child_seq <= 10 THEN
            CASE cs.protein_group
                WHEN 1 THEN ROUND((1.60 + (((cs.receipt_seq + cs.child_seq) % 8) * 0.22) + ((cs.branch_id - 1) * 0.02))::numeric, 3)
                WHEN 2 THEN ROUND((1.40 + (((cs.receipt_seq + cs.child_seq) % 8) * 0.18) + ((cs.branch_id - 1) * 0.02))::numeric, 3)
                WHEN 3 THEN ROUND((1.10 + (((cs.receipt_seq + cs.child_seq) % 8) * 0.12) + ((cs.branch_id - 1) * 0.02))::numeric, 3)
                ELSE ROUND((0.90 + (((cs.receipt_seq + cs.child_seq) % 8) * 0.14) + ((cs.branch_id - 1) * 0.02))::numeric, 3)
            END
        WHEN cs.child_seq = 11 THEN
            CASE cs.protein_group
                WHEN 1 THEN (3.200 + ((cs.branch_id - 1) * 0.03))::numeric(14,3)
                WHEN 2 THEN (2.700 + ((cs.branch_id - 1) * 0.03))::numeric(14,3)
                WHEN 3 THEN (1.800 + ((cs.branch_id - 1) * 0.03))::numeric(14,3)
                ELSE (1.600 + ((cs.branch_id - 1) * 0.03))::numeric(14,3)
            END
        ELSE
            0::numeric(14,3)
    END AS available_weight,
    ROUND(p.current_unit_price * CASE WHEN cs.child_seq <= 10 THEN 0.62 ELSE 0.30 END, 2) AS unit_cost,
    CASE
        WHEN cs.child_seq <= 10 THEN 'available'
        WHEN cs.child_seq = 11 THEN 'available'
        ELSE 'closed'
    END AS stock_status
FROM child_seed cs
JOIN product p
    ON p.product_id = cs.product_id
ORDER BY cs.branch_id, cs.receipt_seq, cs.child_seq;

-- 11. Tiquetes: 1000 por sede
WITH ticket_seed AS (
    SELECT
        b.branch_id,
        r.receipt_seq,
        s.saleable_seq,
        (((r.receipt_seq - 1) / 25) + 1) AS protein_group,
        ((r.receipt_seq - 1) * 10) + s.saleable_seq AS sale_index,
        (((((r.receipt_seq - 1) / 25) + 1) - 1) * 25) + ((((r.receipt_seq - 1) * 10 + s.saleable_seq - 1) % 25) + 1) AS product_id
    FROM branch b
    CROSS JOIN GENERATE_SERIES(1, 100) AS r(receipt_seq)
    CROSS JOIN GENERATE_SERIES(1, 10) AS s(saleable_seq)
)
INSERT INTO ticket (
    ticket_id,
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
SELECT
    500000 + ((ts.branch_id - 1) * 1000) + ts.sale_index AS ticket_id,
    ts.branch_id,
    300000 + ((ts.branch_id - 1) * 1200) + ((ts.receipt_seq - 1) * 12) + ts.saleable_seq AS inventory_item_id,
    ts.product_id,
    p.unit_of_measure_id,
    'TKT-B' || LPAD(ts.branch_id::text, 2, '0') || '-' || LPAD(ts.sale_index::text, 6, '0') AS ticket_number,
    'BC-B' || LPAD(ts.branch_id::text, 2, '0') || '-' || LPAD(ts.sale_index::text, 6, '0') AS barcode,
    p.product_name AS product_name_snapshot,
    p.current_unit_price AS unit_price_snapshot,
    ii.initial_weight AS weight_snapshot,
    ROUND(ii.initial_weight * p.current_unit_price, 2) AS total_snapshot,
    TIMESTAMP '2026-01-01 00:00:00'
        + ((ts.sale_index + (ts.branch_id * 5)) % 59) * INTERVAL '1 day'
        + (7 + ((ts.sale_index + ts.branch_id) % 10)) * INTERVAL '1 hour'
        + ((ts.sale_index * 7) % 45) * INTERVAL '1 minute' AS printed_at
FROM ticket_seed ts
JOIN product p
    ON p.product_id = ts.product_id
JOIN inventory_item ii
    ON ii.inventory_item_id = 300000 + ((ts.branch_id - 1) * 1200) + ((ts.receipt_seq - 1) * 12) + ts.saleable_seq
   AND ii.branch_id = ts.branch_id
ORDER BY ts.branch_id, ts.sale_index;

-- 12. Ventas: una por cada tiquete
INSERT INTO sale (
    sale_id,
    branch_id,
    ticket_id,
    sale_number,
    sale_at,
    subtotal_amount,
    total_amount
)
SELECT
    600000 + ((t.branch_id - 1) * 1000) + CAST(RIGHT(t.ticket_number, 6) AS integer) AS sale_id,
    t.branch_id,
    t.ticket_id,
    'SAL-B' || LPAD(t.branch_id::text, 2, '0') || '-' || RIGHT(t.ticket_number, 6) AS sale_number,
    t.printed_at + (((t.branch_id + CAST(RIGHT(t.ticket_number, 6) AS integer)) % 9) + 2) * INTERVAL '1 minute' AS sale_at,
    t.total_snapshot AS subtotal_amount,
    t.total_snapshot AS total_amount
FROM ticket t
ORDER BY t.branch_id, t.ticket_id;

-- 13. Pagos: al menos un pago por cada venta
INSERT INTO sale_payment (
    sale_payment_id,
    sale_id,
    payment_method_id,
    branch_id,
    payment_reference,
    paid_amount,
    paid_at
)
SELECT
    700000 + ((s.branch_id - 1) * 1000) + CAST(RIGHT(s.sale_number, 6) AS integer) AS sale_payment_id,
    s.sale_id,
    (((CAST(RIGHT(s.sale_number, 6) AS integer) + s.branch_id - 1) % 5) + 1) AS payment_method_id,
    s.branch_id,
    CASE (((CAST(RIGHT(s.sale_number, 6) AS integer) + s.branch_id - 1) % 5) + 1)
        WHEN 1 THEN NULL
        WHEN 2 THEN 'TRF-B' || LPAD(s.branch_id::text, 2, '0') || '-' || RIGHT(s.sale_number, 6)
        WHEN 3 THEN 'QR-B' || LPAD(s.branch_id::text, 2, '0') || '-' || RIGHT(s.sale_number, 6)
        WHEN 4 THEN 'DB-B' || LPAD(s.branch_id::text, 2, '0') || '-' || RIGHT(s.sale_number, 6)
        ELSE 'TC-B' || LPAD(s.branch_id::text, 2, '0') || '-' || RIGHT(s.sale_number, 6)
    END AS payment_reference,
    s.total_amount AS paid_amount,
    s.sale_at + INTERVAL '2 minutes' AS paid_at
FROM sale s
ORDER BY s.branch_id, s.sale_id;

-- 14. Ajuste de secuencias de identidad para permitir nuevas inserciones posteriores
SELECT setval('branch_branch_id_seq', (SELECT MAX(branch_id) FROM branch), true);
SELECT setval('unit_of_measure_unit_of_measure_id_seq', (SELECT MAX(unit_of_measure_id) FROM unit_of_measure), true);
SELECT setval('protein_type_protein_type_id_seq', (SELECT MAX(protein_type_id) FROM protein_type), true);
SELECT setval('payment_method_payment_method_id_seq', (SELECT MAX(payment_method_id) FROM payment_method), true);
SELECT setval('branch_unit_of_measure_branch_unit_of_measure_id_seq', (SELECT MAX(branch_unit_of_measure_id) FROM branch_unit_of_measure), true);
SELECT setval('product_product_id_seq', (SELECT MAX(product_id) FROM product), true);
SELECT setval('inventory_receipt_inventory_receipt_id_seq', (SELECT MAX(inventory_receipt_id) FROM inventory_receipt), true);
SELECT setval('inventory_item_inventory_item_id_seq', (SELECT MAX(inventory_item_id) FROM inventory_item), true);
SELECT setval('inventory_transformation_inventory_transformation_id_seq', (SELECT MAX(inventory_transformation_id) FROM inventory_transformation), true);
SELECT setval('ticket_ticket_id_seq', (SELECT MAX(ticket_id) FROM ticket), true);
SELECT setval('sale_sale_id_seq', (SELECT MAX(sale_id) FROM sale), true);
SELECT setval('sale_payment_sale_payment_id_seq', (SELECT MAX(sale_payment_id) FROM sale_payment), true);

COMMIT;
