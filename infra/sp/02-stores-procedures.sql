-- ============================================================================
-- API SQL de programabilidad para inventario y venta
-- Basado en docs/04-sp-programability/source-of-truth.md
-- Requiere haber ejecutado primero docs/02-diseno/postgresql-schema.sql
-- ============================================================================

CREATE OR REPLACE FUNCTION sp_internal_require(
    p_condition boolean,
    p_message text
)
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT COALESCE(p_condition, FALSE) THEN
        RAISE EXCEPTION '%', p_message;
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION sp_internal_disable_row(
    p_table_name text,
    p_primary_key_name text,
    p_primary_key_value bigint
)
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
    EXECUTE format(
        'UPDATE %I
         SET is_enable = FALSE,
             deleted_at = COALESCE(deleted_at, CURRENT_TIMESTAMP)
         WHERE %I = $1
           AND is_enable = TRUE',
        p_table_name,
        p_primary_key_name
    )
    USING p_primary_key_value;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_create(
    p_branch_code varchar(50),
    p_branch_name varchar(150),
    p_address varchar(255) DEFAULT NULL,
    p_phone_number varchar(50) DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_branch_id bigint;
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(btrim(COALESCE(p_branch_code, '')) <> '', 'branch_code es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_branch_name, '')) <> '', 'branch_name es obligatorio.');

    INSERT INTO branch (
        branch_code,
        branch_name,
        address,
        phone_number
    )
    VALUES (
        btrim(p_branch_code),
        btrim(p_branch_name),
        NULLIF(btrim(p_address), ''),
        NULLIF(btrim(p_phone_number), '')
    )
    RETURNING branch_id INTO v_branch_id;

    SELECT to_jsonb(b) INTO v_result
    FROM branch b
    WHERE b.branch_id = v_branch_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_get_by_id(
    p_branch_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(b) INTO v_result
    FROM branch b
    WHERE b.branch_id = p_branch_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_list(
    p_branch_code varchar(50) DEFAULT NULL,
    p_branch_name varchar(150) DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            b.branch_id,
            b.branch_code,
            b.branch_name,
            b.address,
            b.phone_number,
            b.is_enable,
            b.created_at,
            b.updated_at
        FROM branch b
        WHERE (p_include_disabled OR b.is_enable = TRUE)
          AND (p_branch_code IS NULL OR b.branch_code ILIKE '%' || p_branch_code || '%')
          AND (p_branch_name IS NULL OR b.branch_name ILIKE '%' || p_branch_name || '%')
        ORDER BY b.branch_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_update(
    p_branch_id bigint,
    p_branch_name varchar(150),
    p_address varchar(255) DEFAULT NULL,
    p_phone_number varchar(50) DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(p_branch_id IS NOT NULL, 'branch_id es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_branch_name, '')) <> '', 'branch_name es obligatorio.');

    UPDATE branch
    SET branch_name = btrim(p_branch_name),
        address = NULLIF(btrim(p_address), ''),
        phone_number = NULLIF(btrim(p_phone_number), '')
    WHERE branch_id = p_branch_id;

    PERFORM sp_internal_require(FOUND, 'No existe la sede indicada.');

    SELECT to_jsonb(b) INTO v_result
    FROM branch b
    WHERE b.branch_id = p_branch_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_disable(
    p_branch_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM branch
        WHERE branch_id = p_branch_id
          AND is_enable = TRUE
    ), 'No existe una sede habilitada con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1 FROM inventory_receipt WHERE branch_id = p_branch_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM inventory_item WHERE branch_id = p_branch_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM ticket WHERE branch_id = p_branch_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM sale WHERE branch_id = p_branch_id AND is_enable = TRUE
        LIMIT 1
    ), 'No se puede deshabilitar la sede porque aun tiene datos operativos activos.');

    PERFORM sp_internal_disable_row('branch', 'branch_id', p_branch_id);

    SELECT to_jsonb(b) INTO v_result
    FROM branch b
    WHERE b.branch_id = p_branch_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_bulk_upsert(
    p_payload jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item jsonb;
    v_existing_id bigint;
    v_inserted_count integer := 0;
    v_updated_count integer := 0;
    v_error_count integer := 0;
    v_details jsonb := '[]'::jsonb;
BEGIN
    PERFORM sp_internal_require(jsonb_typeof(p_payload) = 'array', 'El payload de branch debe ser un arreglo JSON.');

    FOR v_item IN
        SELECT value
        FROM jsonb_array_elements(p_payload)
    LOOP
        BEGIN
            SELECT b.branch_id
            INTO v_existing_id
            FROM branch b
            WHERE b.branch_code = v_item->>'branch_code';

            IF v_existing_id IS NULL THEN
                PERFORM sp_branch_create(
                    v_item->>'branch_code',
                    v_item->>'branch_name',
                    v_item->>'address',
                    v_item->>'phone_number'
                );
                v_inserted_count := v_inserted_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'branch_code', v_item->>'branch_code',
                    'status', 'inserted'
                ));
            ELSE
                PERFORM sp_branch_update(
                    v_existing_id,
                    COALESCE(v_item->>'branch_name', (SELECT branch_name FROM branch WHERE branch_id = v_existing_id)),
                    COALESCE(v_item->>'address', (SELECT address FROM branch WHERE branch_id = v_existing_id)),
                    COALESCE(v_item->>'phone_number', (SELECT phone_number FROM branch WHERE branch_id = v_existing_id))
                );
                v_updated_count := v_updated_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'branch_code', v_item->>'branch_code',
                    'status', 'updated'
                ));
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'branch_code', v_item->>'branch_code',
                    'status', 'error',
                    'error_message', SQLERRM
                ));
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'processed_count', jsonb_array_length(p_payload),
        'inserted_count', v_inserted_count,
        'updated_count', v_updated_count,
        'error_count', v_error_count,
        'details', v_details
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_unit_of_measure_create(
    p_unit_code varchar(30),
    p_unit_name varchar(100),
    p_symbol varchar(20),
    p_weight_in_grams numeric(12,3)
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_unit_of_measure_id bigint;
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(btrim(COALESCE(p_unit_code, '')) <> '', 'unit_code es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_unit_name, '')) <> '', 'unit_name es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_symbol, '')) <> '', 'symbol es obligatorio.');
    PERFORM sp_internal_require(COALESCE(p_weight_in_grams, 0) > 0, 'weight_in_grams debe ser mayor que cero.');

    INSERT INTO unit_of_measure (
        unit_code,
        unit_name,
        symbol,
        weight_in_grams
    )
    VALUES (
        btrim(p_unit_code),
        btrim(p_unit_name),
        btrim(p_symbol),
        p_weight_in_grams
    )
    RETURNING unit_of_measure_id INTO v_unit_of_measure_id;

    SELECT to_jsonb(u) INTO v_result
    FROM unit_of_measure u
    WHERE u.unit_of_measure_id = v_unit_of_measure_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_unit_of_measure_get_by_id(
    p_unit_of_measure_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(u) INTO v_result
    FROM unit_of_measure u
    WHERE u.unit_of_measure_id = p_unit_of_measure_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_unit_of_measure_list(
    p_unit_code varchar(30) DEFAULT NULL,
    p_search_text varchar(100) DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            u.unit_of_measure_id,
            u.unit_code,
            u.unit_name,
            u.symbol,
            u.weight_in_grams,
            u.is_enable
        FROM unit_of_measure u
        WHERE (p_include_disabled OR u.is_enable = TRUE)
          AND (p_unit_code IS NULL OR u.unit_code ILIKE '%' || p_unit_code || '%')
          AND (
                p_search_text IS NULL
                OR u.unit_name ILIKE '%' || p_search_text || '%'
                OR u.symbol ILIKE '%' || p_search_text || '%'
          )
        ORDER BY u.unit_of_measure_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_unit_of_measure_update(
    p_unit_of_measure_id bigint,
    p_unit_name varchar(100),
    p_symbol varchar(20),
    p_weight_in_grams numeric(12,3)
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(btrim(COALESCE(p_unit_name, '')) <> '', 'unit_name es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_symbol, '')) <> '', 'symbol es obligatorio.');
    PERFORM sp_internal_require(COALESCE(p_weight_in_grams, 0) > 0, 'weight_in_grams debe ser mayor que cero.');

    UPDATE unit_of_measure
    SET unit_name = btrim(p_unit_name),
        symbol = btrim(p_symbol),
        weight_in_grams = p_weight_in_grams
    WHERE unit_of_measure_id = p_unit_of_measure_id;

    PERFORM sp_internal_require(FOUND, 'No existe la unidad de medida indicada.');

    SELECT to_jsonb(u) INTO v_result
    FROM unit_of_measure u
    WHERE u.unit_of_measure_id = p_unit_of_measure_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_unit_of_measure_disable(
    p_unit_of_measure_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM unit_of_measure
        WHERE unit_of_measure_id = p_unit_of_measure_id
          AND is_enable = TRUE
    ), 'No existe una unidad de medida habilitada con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1 FROM branch_unit_of_measure WHERE unit_of_measure_id = p_unit_of_measure_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM product WHERE unit_of_measure_id = p_unit_of_measure_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM inventory_item WHERE unit_of_measure_id = p_unit_of_measure_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM ticket WHERE unit_of_measure_id = p_unit_of_measure_id AND is_enable = TRUE
        LIMIT 1
    ), 'No se puede deshabilitar la unidad de medida porque aun esta en uso.');

    PERFORM sp_internal_disable_row('unit_of_measure', 'unit_of_measure_id', p_unit_of_measure_id);

    SELECT to_jsonb(u) INTO v_result
    FROM unit_of_measure u
    WHERE u.unit_of_measure_id = p_unit_of_measure_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_unit_of_measure_bulk_upsert(
    p_payload jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item jsonb;
    v_existing_id bigint;
    v_inserted_count integer := 0;
    v_updated_count integer := 0;
    v_error_count integer := 0;
    v_details jsonb := '[]'::jsonb;
BEGIN
    PERFORM sp_internal_require(jsonb_typeof(p_payload) = 'array', 'El payload de unit_of_measure debe ser un arreglo JSON.');

    FOR v_item IN
        SELECT value
        FROM jsonb_array_elements(p_payload)
    LOOP
        BEGIN
            SELECT u.unit_of_measure_id
            INTO v_existing_id
            FROM unit_of_measure u
            WHERE u.unit_code = v_item->>'unit_code';

            IF v_existing_id IS NULL THEN
                PERFORM sp_unit_of_measure_create(
                    v_item->>'unit_code',
                    v_item->>'unit_name',
                    v_item->>'symbol',
                    (v_item->>'weight_in_grams')::numeric
                );
                v_inserted_count := v_inserted_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'unit_code', v_item->>'unit_code',
                    'status', 'inserted'
                ));
            ELSE
                PERFORM sp_unit_of_measure_update(
                    v_existing_id,
                    COALESCE(v_item->>'unit_name', (SELECT unit_name FROM unit_of_measure WHERE unit_of_measure_id = v_existing_id)),
                    COALESCE(v_item->>'symbol', (SELECT symbol FROM unit_of_measure WHERE unit_of_measure_id = v_existing_id)),
                    COALESCE((v_item->>'weight_in_grams')::numeric, (SELECT weight_in_grams FROM unit_of_measure WHERE unit_of_measure_id = v_existing_id))
                );
                v_updated_count := v_updated_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'unit_code', v_item->>'unit_code',
                    'status', 'updated'
                ));
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'unit_code', v_item->>'unit_code',
                    'status', 'error',
                    'error_message', SQLERRM
                ));
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'processed_count', jsonb_array_length(p_payload),
        'inserted_count', v_inserted_count,
        'updated_count', v_updated_count,
        'error_count', v_error_count,
        'details', v_details
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_protein_type_create(
    p_protein_code varchar(30),
    p_protein_name varchar(100)
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_protein_type_id bigint;
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(btrim(COALESCE(p_protein_code, '')) <> '', 'protein_code es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_protein_name, '')) <> '', 'protein_name es obligatorio.');

    INSERT INTO protein_type (
        protein_code,
        protein_name
    )
    VALUES (
        btrim(p_protein_code),
        btrim(p_protein_name)
    )
    RETURNING protein_type_id INTO v_protein_type_id;

    SELECT to_jsonb(p) INTO v_result
    FROM protein_type p
    WHERE p.protein_type_id = v_protein_type_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_protein_type_get_by_id(
    p_protein_type_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(p) INTO v_result
    FROM protein_type p
    WHERE p.protein_type_id = p_protein_type_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_protein_type_list(
    p_protein_code varchar(30) DEFAULT NULL,
    p_search_text varchar(100) DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            p.protein_type_id,
            p.protein_code,
            p.protein_name,
            p.is_enable
        FROM protein_type p
        WHERE (p_include_disabled OR p.is_enable = TRUE)
          AND (p_protein_code IS NULL OR p.protein_code ILIKE '%' || p_protein_code || '%')
          AND (p_search_text IS NULL OR p.protein_name ILIKE '%' || p_search_text || '%')
        ORDER BY p.protein_type_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_protein_type_update(
    p_protein_type_id bigint,
    p_protein_name varchar(100)
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(btrim(COALESCE(p_protein_name, '')) <> '', 'protein_name es obligatorio.');

    UPDATE protein_type
    SET protein_name = btrim(p_protein_name)
    WHERE protein_type_id = p_protein_type_id;

    PERFORM sp_internal_require(FOUND, 'No existe el tipo de proteina indicado.');

    SELECT to_jsonb(p) INTO v_result
    FROM protein_type p
    WHERE p.protein_type_id = p_protein_type_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_protein_type_disable(
    p_protein_type_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM protein_type
        WHERE protein_type_id = p_protein_type_id
          AND is_enable = TRUE
    ), 'No existe un tipo de proteina habilitado con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1
        FROM product
        WHERE protein_type_id = p_protein_type_id
          AND is_enable = TRUE
    ), 'No se puede deshabilitar el tipo de proteina porque aun tiene productos activos.');

    PERFORM sp_internal_disable_row('protein_type', 'protein_type_id', p_protein_type_id);

    SELECT to_jsonb(p) INTO v_result
    FROM protein_type p
    WHERE p.protein_type_id = p_protein_type_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_protein_type_bulk_upsert(
    p_payload jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item jsonb;
    v_existing_id bigint;
    v_inserted_count integer := 0;
    v_updated_count integer := 0;
    v_error_count integer := 0;
    v_details jsonb := '[]'::jsonb;
BEGIN
    PERFORM sp_internal_require(jsonb_typeof(p_payload) = 'array', 'El payload de protein_type debe ser un arreglo JSON.');

    FOR v_item IN
        SELECT value
        FROM jsonb_array_elements(p_payload)
    LOOP
        BEGIN
            SELECT p.protein_type_id
            INTO v_existing_id
            FROM protein_type p
            WHERE p.protein_code = v_item->>'protein_code';

            IF v_existing_id IS NULL THEN
                PERFORM sp_protein_type_create(
                    v_item->>'protein_code',
                    v_item->>'protein_name'
                );
                v_inserted_count := v_inserted_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'protein_code', v_item->>'protein_code',
                    'status', 'inserted'
                ));
            ELSE
                PERFORM sp_protein_type_update(
                    v_existing_id,
                    COALESCE(v_item->>'protein_name', (SELECT protein_name FROM protein_type WHERE protein_type_id = v_existing_id))
                );
                v_updated_count := v_updated_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'protein_code', v_item->>'protein_code',
                    'status', 'updated'
                ));
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'protein_code', v_item->>'protein_code',
                    'status', 'error',
                    'error_message', SQLERRM
                ));
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'processed_count', jsonb_array_length(p_payload),
        'inserted_count', v_inserted_count,
        'updated_count', v_updated_count,
        'error_count', v_error_count,
        'details', v_details
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_payment_method_create(
    p_payment_method_code varchar(30),
    p_payment_method_name varchar(100)
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_payment_method_id bigint;
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(btrim(COALESCE(p_payment_method_code, '')) <> '', 'payment_method_code es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_payment_method_name, '')) <> '', 'payment_method_name es obligatorio.');

    INSERT INTO payment_method (
        payment_method_code,
        payment_method_name
    )
    VALUES (
        btrim(p_payment_method_code),
        btrim(p_payment_method_name)
    )
    RETURNING payment_method_id INTO v_payment_method_id;

    SELECT to_jsonb(pm) INTO v_result
    FROM payment_method pm
    WHERE pm.payment_method_id = v_payment_method_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_payment_method_get_by_id(
    p_payment_method_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(pm) INTO v_result
    FROM payment_method pm
    WHERE pm.payment_method_id = p_payment_method_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_payment_method_list(
    p_payment_method_code varchar(30) DEFAULT NULL,
    p_search_text varchar(100) DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            pm.payment_method_id,
            pm.payment_method_code,
            pm.payment_method_name,
            pm.is_enable
        FROM payment_method pm
        WHERE (p_include_disabled OR pm.is_enable = TRUE)
          AND (p_payment_method_code IS NULL OR pm.payment_method_code ILIKE '%' || p_payment_method_code || '%')
          AND (p_search_text IS NULL OR pm.payment_method_name ILIKE '%' || p_search_text || '%')
        ORDER BY pm.payment_method_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_payment_method_update(
    p_payment_method_id bigint,
    p_payment_method_name varchar(100)
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(btrim(COALESCE(p_payment_method_name, '')) <> '', 'payment_method_name es obligatorio.');

    UPDATE payment_method
    SET payment_method_name = btrim(p_payment_method_name)
    WHERE payment_method_id = p_payment_method_id;

    PERFORM sp_internal_require(FOUND, 'No existe el metodo de pago indicado.');

    SELECT to_jsonb(pm) INTO v_result
    FROM payment_method pm
    WHERE pm.payment_method_id = p_payment_method_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_payment_method_disable(
    p_payment_method_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM payment_method
        WHERE payment_method_id = p_payment_method_id
          AND is_enable = TRUE
    ), 'No existe un metodo de pago habilitado con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1
        FROM sale_payment
        WHERE payment_method_id = p_payment_method_id
          AND is_enable = TRUE
    ), 'No se puede deshabilitar el metodo de pago porque aun tiene pagos activos.');

    PERFORM sp_internal_disable_row('payment_method', 'payment_method_id', p_payment_method_id);

    SELECT to_jsonb(pm) INTO v_result
    FROM payment_method pm
    WHERE pm.payment_method_id = p_payment_method_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_payment_method_bulk_upsert(
    p_payload jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item jsonb;
    v_existing_id bigint;
    v_inserted_count integer := 0;
    v_updated_count integer := 0;
    v_error_count integer := 0;
    v_details jsonb := '[]'::jsonb;
BEGIN
    PERFORM sp_internal_require(jsonb_typeof(p_payload) = 'array', 'El payload de payment_method debe ser un arreglo JSON.');

    FOR v_item IN
        SELECT value
        FROM jsonb_array_elements(p_payload)
    LOOP
        BEGIN
            SELECT pm.payment_method_id
            INTO v_existing_id
            FROM payment_method pm
            WHERE pm.payment_method_code = v_item->>'payment_method_code';

            IF v_existing_id IS NULL THEN
                PERFORM sp_payment_method_create(
                    v_item->>'payment_method_code',
                    v_item->>'payment_method_name'
                );
                v_inserted_count := v_inserted_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'payment_method_code', v_item->>'payment_method_code',
                    'status', 'inserted'
                ));
            ELSE
                PERFORM sp_payment_method_update(
                    v_existing_id,
                    COALESCE(v_item->>'payment_method_name', (SELECT payment_method_name FROM payment_method WHERE payment_method_id = v_existing_id))
                );
                v_updated_count := v_updated_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'payment_method_code', v_item->>'payment_method_code',
                    'status', 'updated'
                ));
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'payment_method_code', v_item->>'payment_method_code',
                    'status', 'error',
                    'error_message', SQLERRM
                ));
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'processed_count', jsonb_array_length(p_payload),
        'inserted_count', v_inserted_count,
        'updated_count', v_updated_count,
        'error_count', v_error_count,
        'details', v_details
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_product_create(
    p_protein_type_id bigint,
    p_unit_of_measure_id bigint,
    p_product_code varchar(50),
    p_product_name varchar(150),
    p_current_unit_price numeric(14,2),
    p_is_weighable boolean DEFAULT TRUE
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_product_id bigint;
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1 FROM protein_type WHERE protein_type_id = p_protein_type_id AND is_enable = TRUE
    ), 'El tipo de proteina indicado no existe o esta deshabilitado.');
    PERFORM sp_internal_require(EXISTS (
        SELECT 1 FROM unit_of_measure WHERE unit_of_measure_id = p_unit_of_measure_id AND is_enable = TRUE
    ), 'La unidad de medida indicada no existe o esta deshabilitada.');
    PERFORM sp_internal_require(btrim(COALESCE(p_product_code, '')) <> '', 'product_code es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_product_name, '')) <> '', 'product_name es obligatorio.');
    PERFORM sp_internal_require(COALESCE(p_current_unit_price, -1) >= 0, 'current_unit_price no puede ser negativo.');

    INSERT INTO product (
        protein_type_id,
        unit_of_measure_id,
        product_code,
        product_name,
        current_unit_price,
        is_weighable
    )
    VALUES (
        p_protein_type_id,
        p_unit_of_measure_id,
        btrim(p_product_code),
        btrim(p_product_name),
        p_current_unit_price,
        COALESCE(p_is_weighable, TRUE)
    )
    RETURNING product_id INTO v_product_id;

    SELECT to_jsonb(p) INTO v_result
    FROM product p
    WHERE p.product_id = v_product_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_product_get_by_id(
    p_product_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            p.product_id,
            p.product_code,
            p.product_name,
            p.current_unit_price,
            p.is_weighable,
            p.is_enable,
            pt.protein_code,
            pt.protein_name,
            u.unit_code,
            u.unit_name,
            u.symbol
        FROM product p
        JOIN protein_type pt
            ON pt.protein_type_id = p.protein_type_id
        JOIN unit_of_measure u
            ON u.unit_of_measure_id = p.unit_of_measure_id
        WHERE p.product_id = p_product_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_product_list(
    p_protein_type_id bigint DEFAULT NULL,
    p_search_text varchar(150) DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            p.product_id,
            p.product_code,
            p.product_name,
            p.current_unit_price,
            p.is_weighable,
            p.is_enable,
            pt.protein_name,
            u.unit_name,
            u.symbol
        FROM product p
        JOIN protein_type pt
            ON pt.protein_type_id = p.protein_type_id
        JOIN unit_of_measure u
            ON u.unit_of_measure_id = p.unit_of_measure_id
        WHERE (p_include_disabled OR p.is_enable = TRUE)
          AND (p_protein_type_id IS NULL OR p.protein_type_id = p_protein_type_id)
          AND (
                p_search_text IS NULL
                OR p.product_code ILIKE '%' || p_search_text || '%'
                OR p.product_name ILIKE '%' || p_search_text || '%'
          )
        ORDER BY p.product_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_product_update(
    p_product_id bigint,
    p_product_name varchar(150),
    p_current_unit_price numeric(14,2),
    p_is_weighable boolean DEFAULT TRUE
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(btrim(COALESCE(p_product_name, '')) <> '', 'product_name es obligatorio.');
    PERFORM sp_internal_require(COALESCE(p_current_unit_price, -1) >= 0, 'current_unit_price no puede ser negativo.');

    UPDATE product
    SET product_name = btrim(p_product_name),
        current_unit_price = p_current_unit_price,
        is_weighable = COALESCE(p_is_weighable, TRUE)
    WHERE product_id = p_product_id;

    PERFORM sp_internal_require(FOUND, 'No existe el producto indicado.');

    SELECT to_jsonb(p) INTO v_result
    FROM product p
    WHERE p.product_id = p_product_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_product_disable(
    p_product_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM product
        WHERE product_id = p_product_id
          AND is_enable = TRUE
    ), 'No existe un producto habilitado con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1 FROM inventory_item WHERE product_id = p_product_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM ticket WHERE product_id = p_product_id AND is_enable = TRUE
        LIMIT 1
    ), 'No se puede deshabilitar el producto porque aun tiene uso operativo activo.');

    PERFORM sp_internal_disable_row('product', 'product_id', p_product_id);

    SELECT to_jsonb(p) INTO v_result
    FROM product p
    WHERE p.product_id = p_product_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_product_bulk_upsert(
    p_payload jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item jsonb;
    v_existing_id bigint;
    v_inserted_count integer := 0;
    v_updated_count integer := 0;
    v_error_count integer := 0;
    v_details jsonb := '[]'::jsonb;
BEGIN
    PERFORM sp_internal_require(jsonb_typeof(p_payload) = 'array', 'El payload de product debe ser un arreglo JSON.');

    FOR v_item IN
        SELECT value
        FROM jsonb_array_elements(p_payload)
    LOOP
        BEGIN
            SELECT p.product_id
            INTO v_existing_id
            FROM product p
            WHERE p.product_code = v_item->>'product_code';

            IF v_existing_id IS NULL THEN
                PERFORM sp_product_create(
                    (v_item->>'protein_type_id')::bigint,
                    (v_item->>'unit_of_measure_id')::bigint,
                    v_item->>'product_code',
                    v_item->>'product_name',
                    (v_item->>'current_unit_price')::numeric,
                    COALESCE((v_item->>'is_weighable')::boolean, TRUE)
                );
                v_inserted_count := v_inserted_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'product_code', v_item->>'product_code',
                    'status', 'inserted'
                ));
            ELSE
                PERFORM sp_product_update(
                    v_existing_id,
                    COALESCE(v_item->>'product_name', (SELECT product_name FROM product WHERE product_id = v_existing_id)),
                    COALESCE((v_item->>'current_unit_price')::numeric, (SELECT current_unit_price FROM product WHERE product_id = v_existing_id)),
                    COALESCE((v_item->>'is_weighable')::boolean, (SELECT is_weighable FROM product WHERE product_id = v_existing_id))
                );
                v_updated_count := v_updated_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'product_code', v_item->>'product_code',
                    'status', 'updated'
                ));
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'product_code', v_item->>'product_code',
                    'status', 'error',
                    'error_message', SQLERRM
                ));
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'processed_count', jsonb_array_length(p_payload),
        'inserted_count', v_inserted_count,
        'updated_count', v_updated_count,
        'error_count', v_error_count,
        'details', v_details
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_unit_of_measure_create(
    p_branch_id bigint,
    p_unit_of_measure_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_branch_unit_of_measure_id bigint;
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1 FROM branch WHERE branch_id = p_branch_id AND is_enable = TRUE
    ), 'La sede indicada no existe o esta deshabilitada.');
    PERFORM sp_internal_require(EXISTS (
        SELECT 1 FROM unit_of_measure WHERE unit_of_measure_id = p_unit_of_measure_id AND is_enable = TRUE
    ), 'La unidad de medida indicada no existe o esta deshabilitada.');

    INSERT INTO branch_unit_of_measure (
        branch_id,
        unit_of_measure_id
    )
    VALUES (
        p_branch_id,
        p_unit_of_measure_id
    )
    RETURNING branch_unit_of_measure_id INTO v_branch_unit_of_measure_id;

    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            bum.branch_unit_of_measure_id,
            bum.branch_id,
            b.branch_code,
            bum.unit_of_measure_id,
            u.unit_code,
            bum.is_enable
        FROM branch_unit_of_measure bum
        JOIN branch b
            ON b.branch_id = bum.branch_id
        JOIN unit_of_measure u
            ON u.unit_of_measure_id = bum.unit_of_measure_id
        WHERE bum.branch_unit_of_measure_id = v_branch_unit_of_measure_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_unit_of_measure_get_by_id(
    p_branch_unit_of_measure_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            bum.branch_unit_of_measure_id,
            bum.branch_id,
            b.branch_code,
            bum.unit_of_measure_id,
            u.unit_code,
            u.unit_name,
            bum.is_enable
        FROM branch_unit_of_measure bum
        JOIN branch b
            ON b.branch_id = bum.branch_id
        JOIN unit_of_measure u
            ON u.unit_of_measure_id = bum.unit_of_measure_id
        WHERE bum.branch_unit_of_measure_id = p_branch_unit_of_measure_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_unit_of_measure_list(
    p_branch_id bigint DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            bum.branch_unit_of_measure_id,
            bum.branch_id,
            b.branch_code,
            b.branch_name,
            bum.unit_of_measure_id,
            u.unit_code,
            u.unit_name,
            u.symbol,
            bum.is_enable
        FROM branch_unit_of_measure bum
        JOIN branch b
            ON b.branch_id = bum.branch_id
        JOIN unit_of_measure u
            ON u.unit_of_measure_id = bum.unit_of_measure_id
        WHERE (p_include_disabled OR bum.is_enable = TRUE)
          AND (p_branch_id IS NULL OR bum.branch_id = p_branch_id)
        ORDER BY bum.branch_unit_of_measure_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_unit_of_measure_disable(
    p_branch_unit_of_measure_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_branch_id bigint;
    v_unit_of_measure_id bigint;
    v_result jsonb;
BEGIN
    SELECT bum.branch_id, bum.unit_of_measure_id
    INTO v_branch_id, v_unit_of_measure_id
    FROM branch_unit_of_measure bum
    WHERE bum.branch_unit_of_measure_id = p_branch_unit_of_measure_id
      AND bum.is_enable = TRUE;

    PERFORM sp_internal_require(v_branch_id IS NOT NULL, 'No existe una relacion sede-unidad habilitada con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1 FROM inventory_item WHERE branch_id = v_branch_id AND unit_of_measure_id = v_unit_of_measure_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM ticket WHERE branch_id = v_branch_id AND unit_of_measure_id = v_unit_of_measure_id AND is_enable = TRUE
        LIMIT 1
    ), 'No se puede deshabilitar la relacion sede-unidad porque aun tiene uso operativo activo.');

    PERFORM sp_internal_disable_row('branch_unit_of_measure', 'branch_unit_of_measure_id', p_branch_unit_of_measure_id);

    SELECT to_jsonb(bum) INTO v_result
    FROM branch_unit_of_measure bum
    WHERE bum.branch_unit_of_measure_id = p_branch_unit_of_measure_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_branch_unit_of_measure_bulk_upsert(
    p_payload jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item jsonb;
    v_existing_id bigint;
    v_inserted_count integer := 0;
    v_updated_count integer := 0;
    v_error_count integer := 0;
    v_details jsonb := '[]'::jsonb;
BEGIN
    PERFORM sp_internal_require(jsonb_typeof(p_payload) = 'array', 'El payload de branch_unit_of_measure debe ser un arreglo JSON.');

    FOR v_item IN
        SELECT value
        FROM jsonb_array_elements(p_payload)
    LOOP
        BEGIN
            SELECT bum.branch_unit_of_measure_id
            INTO v_existing_id
            FROM branch_unit_of_measure bum
            WHERE bum.branch_id = (v_item->>'branch_id')::bigint
              AND bum.unit_of_measure_id = (v_item->>'unit_of_measure_id')::bigint;

            IF v_existing_id IS NULL THEN
                PERFORM sp_branch_unit_of_measure_create(
                    (v_item->>'branch_id')::bigint,
                    (v_item->>'unit_of_measure_id')::bigint
                );
                v_inserted_count := v_inserted_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'branch_id', v_item->>'branch_id',
                    'unit_of_measure_id', v_item->>'unit_of_measure_id',
                    'status', 'inserted'
                ));
            ELSE
                UPDATE branch_unit_of_measure
                SET is_enable = TRUE,
                    deleted_at = NULL
                WHERE branch_unit_of_measure_id = v_existing_id;

                v_updated_count := v_updated_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'branch_id', v_item->>'branch_id',
                    'unit_of_measure_id', v_item->>'unit_of_measure_id',
                    'status', 'reactivated'
                ));
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'branch_id', v_item->>'branch_id',
                    'unit_of_measure_id', v_item->>'unit_of_measure_id',
                    'status', 'error',
                    'error_message', SQLERRM
                ));
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'processed_count', jsonb_array_length(p_payload),
        'inserted_count', v_inserted_count,
        'updated_count', v_updated_count,
        'error_count', v_error_count,
        'details', v_details
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_receipt_create(
    p_branch_id bigint,
    p_receipt_number varchar(50),
    p_supplier_name varchar(150) DEFAULT NULL,
    p_received_at timestamp DEFAULT CURRENT_TIMESTAMP,
    p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_inventory_receipt_id bigint;
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1 FROM branch WHERE branch_id = p_branch_id AND is_enable = TRUE
    ), 'La sede indicada no existe o esta deshabilitada.');
    PERFORM sp_internal_require(btrim(COALESCE(p_receipt_number, '')) <> '', 'receipt_number es obligatorio.');

    INSERT INTO inventory_receipt (
        branch_id,
        receipt_number,
        supplier_name,
        received_at,
        notes
    )
    VALUES (
        p_branch_id,
        btrim(p_receipt_number),
        NULLIF(btrim(p_supplier_name), ''),
        COALESCE(p_received_at, CURRENT_TIMESTAMP),
        NULLIF(btrim(p_notes), '')
    )
    RETURNING inventory_receipt_id INTO v_inventory_receipt_id;

    SELECT to_jsonb(ir) INTO v_result
    FROM inventory_receipt ir
    WHERE ir.inventory_receipt_id = v_inventory_receipt_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_receipt_get_by_id(
    p_inventory_receipt_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            ir.inventory_receipt_id,
            ir.branch_id,
            b.branch_code,
            ir.receipt_number,
            ir.supplier_name,
            ir.received_at,
            ir.notes,
            ir.is_enable
        FROM inventory_receipt ir
        JOIN branch b
            ON b.branch_id = ir.branch_id
        WHERE ir.inventory_receipt_id = p_inventory_receipt_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_receipt_list(
    p_branch_id bigint DEFAULT NULL,
    p_received_at_from timestamp DEFAULT NULL,
    p_received_at_to timestamp DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            ir.inventory_receipt_id,
            ir.branch_id,
            b.branch_code,
            ir.receipt_number,
            ir.supplier_name,
            ir.received_at,
            ir.notes,
            ir.is_enable
        FROM inventory_receipt ir
        JOIN branch b
            ON b.branch_id = ir.branch_id
        WHERE (p_include_disabled OR ir.is_enable = TRUE)
          AND (p_branch_id IS NULL OR ir.branch_id = p_branch_id)
          AND (p_received_at_from IS NULL OR ir.received_at >= p_received_at_from)
          AND (p_received_at_to IS NULL OR ir.received_at <= p_received_at_to)
        ORDER BY ir.inventory_receipt_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_receipt_update(
    p_inventory_receipt_id bigint,
    p_supplier_name varchar(150) DEFAULT NULL,
    p_received_at timestamp DEFAULT NULL,
    p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    UPDATE inventory_receipt
    SET supplier_name = NULLIF(btrim(COALESCE(p_supplier_name, supplier_name)), ''),
        received_at = COALESCE(p_received_at, received_at),
        notes = NULLIF(btrim(COALESCE(p_notes, notes)), '')
    WHERE inventory_receipt_id = p_inventory_receipt_id;

    PERFORM sp_internal_require(FOUND, 'No existe el ingreso de inventario indicado.');

    SELECT to_jsonb(ir) INTO v_result
    FROM inventory_receipt ir
    WHERE ir.inventory_receipt_id = p_inventory_receipt_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_receipt_disable(
    p_inventory_receipt_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM inventory_receipt
        WHERE inventory_receipt_id = p_inventory_receipt_id
          AND is_enable = TRUE
    ), 'No existe un ingreso de inventario habilitado con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1
        FROM inventory_item
        WHERE inventory_receipt_id = p_inventory_receipt_id
          AND is_enable = TRUE
    ), 'No se puede deshabilitar el ingreso porque aun tiene items activos asociados.');

    PERFORM sp_internal_disable_row('inventory_receipt', 'inventory_receipt_id', p_inventory_receipt_id);

    SELECT to_jsonb(ir) INTO v_result
    FROM inventory_receipt ir
    WHERE ir.inventory_receipt_id = p_inventory_receipt_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_receipt_bulk_create(
    p_payload jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item jsonb;
    v_inserted_count integer := 0;
    v_error_count integer := 0;
    v_details jsonb := '[]'::jsonb;
BEGIN
    PERFORM sp_internal_require(jsonb_typeof(p_payload) = 'array', 'El payload de inventory_receipt debe ser un arreglo JSON.');

    FOR v_item IN
        SELECT value
        FROM jsonb_array_elements(p_payload)
    LOOP
        BEGIN
            PERFORM sp_inventory_receipt_create(
                (v_item->>'branch_id')::bigint,
                v_item->>'receipt_number',
                v_item->>'supplier_name',
                COALESCE((v_item->>'received_at')::timestamp, CURRENT_TIMESTAMP::timestamp),
                v_item->>'notes'
            );

            v_inserted_count := v_inserted_count + 1;
            v_details := v_details || jsonb_build_array(jsonb_build_object(
                'receipt_number', v_item->>'receipt_number',
                'status', 'inserted'
            ));
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'receipt_number', v_item->>'receipt_number',
                    'status', 'error',
                    'error_message', SQLERRM
                ));
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'processed_count', jsonb_array_length(p_payload),
        'inserted_count', v_inserted_count,
        'updated_count', 0,
        'error_count', v_error_count,
        'details', v_details
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_item_create(
    p_branch_id bigint,
    p_product_id bigint,
    p_unit_of_measure_id bigint,
    p_inventory_receipt_id bigint DEFAULT NULL,
    p_parent_transformation_id bigint DEFAULT NULL,
    p_item_number varchar(50) DEFAULT NULL,
    p_item_classification varchar(30) DEFAULT NULL,
    p_initial_weight numeric(14,3) DEFAULT NULL,
    p_available_weight numeric(14,3) DEFAULT NULL,
    p_unit_cost numeric(14,2) DEFAULT 0,
    p_stock_status varchar(30) DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item_id bigint;
    v_product_unit_id bigint;
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1 FROM branch WHERE branch_id = p_branch_id AND is_enable = TRUE
    ), 'La sede indicada no existe o esta deshabilitada.');

    SELECT p.unit_of_measure_id
    INTO v_product_unit_id
    FROM product p
    WHERE p.product_id = p_product_id
      AND p.is_enable = TRUE;

    PERFORM sp_internal_require(v_product_unit_id IS NOT NULL, 'El producto indicado no existe o esta deshabilitado.');
    PERFORM sp_internal_require(v_product_unit_id = p_unit_of_measure_id, 'La unidad de medida del item debe coincidir con la del producto.');

    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM branch_unit_of_measure
        WHERE branch_id = p_branch_id
          AND unit_of_measure_id = p_unit_of_measure_id
          AND is_enable = TRUE
    ), 'La unidad de medida no esta habilitada para la sede.');

    PERFORM sp_internal_require(btrim(COALESCE(p_item_number, '')) <> '', 'item_number es obligatorio.');
    PERFORM sp_internal_require(COALESCE(p_initial_weight, 0) > 0, 'initial_weight debe ser mayor que cero.');
    PERFORM sp_internal_require(COALESCE(p_available_weight, -1) >= 0, 'available_weight no puede ser negativo.');
    PERFORM sp_internal_require(p_available_weight <= p_initial_weight, 'available_weight no puede ser mayor que initial_weight.');
    PERFORM sp_internal_require(btrim(COALESCE(p_item_classification, '')) <> '', 'item_classification es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_stock_status, '')) <> '', 'stock_status es obligatorio.');
    PERFORM sp_internal_require(
        ((p_inventory_receipt_id IS NOT NULL)::int + (p_parent_transformation_id IS NOT NULL)::int) = 1,
        'El item debe provenir de un inventory_receipt o de una inventory_transformation, pero no de ambos.'
    );

    IF p_inventory_receipt_id IS NOT NULL THEN
        PERFORM sp_internal_require(EXISTS (
            SELECT 1
            FROM inventory_receipt
            WHERE inventory_receipt_id = p_inventory_receipt_id
              AND branch_id = p_branch_id
              AND is_enable = TRUE
        ), 'El ingreso de inventario no existe, no pertenece a la sede o esta deshabilitado.');
        PERFORM sp_internal_require(p_item_classification = 'received', 'Los items creados desde inventory_receipt deben clasificarse como received.');
    END IF;

    IF p_parent_transformation_id IS NOT NULL THEN
        PERFORM sp_internal_require(EXISTS (
            SELECT 1
            FROM inventory_transformation
            WHERE inventory_transformation_id = p_parent_transformation_id
              AND branch_id = p_branch_id
              AND is_enable = TRUE
        ), 'La transformacion indicada no existe, no pertenece a la sede o esta deshabilitada.');
        PERFORM sp_internal_require(p_item_classification IN ('saleable', 'reusable', 'waste'), 'Los items derivados de transformacion deben ser saleable, reusable o waste.');
    END IF;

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
        p_branch_id,
        p_product_id,
        p_unit_of_measure_id,
        p_inventory_receipt_id,
        p_parent_transformation_id,
        btrim(p_item_number),
        btrim(p_item_classification),
        p_initial_weight,
        p_available_weight,
        COALESCE(p_unit_cost, 0),
        btrim(p_stock_status)
    )
    RETURNING inventory_item_id INTO v_item_id;

    SELECT to_jsonb(i) INTO v_result
    FROM inventory_item i
    WHERE i.inventory_item_id = v_item_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_item_get_by_id(
    p_inventory_item_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            i.inventory_item_id,
            i.branch_id,
            b.branch_code,
            i.product_id,
            p.product_code,
            p.product_name,
            i.unit_of_measure_id,
            u.unit_code,
            i.inventory_receipt_id,
            i.parent_transformation_id,
            i.item_number,
            i.item_classification,
            i.initial_weight,
            i.available_weight,
            i.unit_cost,
            i.stock_status,
            i.is_enable
        FROM inventory_item i
        JOIN branch b
            ON b.branch_id = i.branch_id
        JOIN product p
            ON p.product_id = i.product_id
        JOIN unit_of_measure u
            ON u.unit_of_measure_id = i.unit_of_measure_id
        WHERE i.inventory_item_id = p_inventory_item_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_item_list(
    p_branch_id bigint DEFAULT NULL,
    p_product_id bigint DEFAULT NULL,
    p_item_classification varchar(30) DEFAULT NULL,
    p_stock_status varchar(30) DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            i.inventory_item_id,
            i.branch_id,
            b.branch_code,
            i.product_id,
            p.product_code,
            p.product_name,
            i.item_number,
            i.item_classification,
            i.initial_weight,
            i.available_weight,
            i.unit_cost,
            i.stock_status,
            i.is_enable
        FROM inventory_item i
        JOIN branch b
            ON b.branch_id = i.branch_id
        JOIN product p
            ON p.product_id = i.product_id
        WHERE (p_include_disabled OR i.is_enable = TRUE)
          AND (p_branch_id IS NULL OR i.branch_id = p_branch_id)
          AND (p_product_id IS NULL OR i.product_id = p_product_id)
          AND (p_item_classification IS NULL OR i.item_classification = p_item_classification)
          AND (p_stock_status IS NULL OR i.stock_status = p_stock_status)
        ORDER BY i.inventory_item_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_item_update(
    p_inventory_item_id bigint,
    p_available_weight numeric(14,3) DEFAULT NULL,
    p_unit_cost numeric(14,2) DEFAULT NULL,
    p_stock_status varchar(30) DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_current inventory_item%ROWTYPE;
    v_new_available_weight numeric(14,3);
    v_new_stock_status varchar(30);
    v_result jsonb;
BEGIN
    SELECT *
    INTO v_current
    FROM inventory_item
    WHERE inventory_item_id = p_inventory_item_id;

    PERFORM sp_internal_require(v_current.inventory_item_id IS NOT NULL, 'No existe el item de inventario indicado.');

    v_new_available_weight := COALESCE(p_available_weight, v_current.available_weight);
    v_new_stock_status := COALESCE(p_stock_status, v_current.stock_status);

    PERFORM sp_internal_require(v_new_available_weight >= 0, 'available_weight no puede ser negativo.');
    PERFORM sp_internal_require(v_new_available_weight <= v_current.initial_weight, 'available_weight no puede ser mayor que initial_weight.');

    UPDATE inventory_item
    SET available_weight = v_new_available_weight,
        unit_cost = COALESCE(p_unit_cost, unit_cost),
        stock_status = v_new_stock_status
    WHERE inventory_item_id = p_inventory_item_id;

    SELECT to_jsonb(i) INTO v_result
    FROM inventory_item i
    WHERE i.inventory_item_id = p_inventory_item_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_item_disable(
    p_inventory_item_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM inventory_item
        WHERE inventory_item_id = p_inventory_item_id
          AND is_enable = TRUE
    ), 'No existe un item de inventario habilitado con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1 FROM inventory_transformation WHERE source_inventory_item_id = p_inventory_item_id AND is_enable = TRUE
        UNION ALL
        SELECT 1 FROM ticket WHERE inventory_item_id = p_inventory_item_id AND is_enable = TRUE
        LIMIT 1
    ), 'No se puede deshabilitar el item porque aun participa en operaciones activas.');

    PERFORM sp_internal_disable_row('inventory_item', 'inventory_item_id', p_inventory_item_id);

    SELECT to_jsonb(i) INTO v_result
    FROM inventory_item i
    WHERE i.inventory_item_id = p_inventory_item_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_item_bulk_create(
    p_payload jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item jsonb;
    v_inserted_count integer := 0;
    v_error_count integer := 0;
    v_details jsonb := '[]'::jsonb;
BEGIN
    PERFORM sp_internal_require(jsonb_typeof(p_payload) = 'array', 'El payload de inventory_item debe ser un arreglo JSON.');

    FOR v_item IN
        SELECT value
        FROM jsonb_array_elements(p_payload)
    LOOP
        BEGIN
            PERFORM sp_inventory_item_create(
                (v_item->>'branch_id')::bigint,
                (v_item->>'product_id')::bigint,
                (v_item->>'unit_of_measure_id')::bigint,
                (v_item->>'inventory_receipt_id')::bigint,
                (v_item->>'parent_transformation_id')::bigint,
                v_item->>'item_number',
                v_item->>'item_classification',
                (v_item->>'initial_weight')::numeric,
                (v_item->>'available_weight')::numeric,
                COALESCE((v_item->>'unit_cost')::numeric, 0),
                v_item->>'stock_status'
            );

            v_inserted_count := v_inserted_count + 1;
            v_details := v_details || jsonb_build_array(jsonb_build_object(
                'item_number', v_item->>'item_number',
                'status', 'inserted'
            ));
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_details := v_details || jsonb_build_array(jsonb_build_object(
                    'item_number', v_item->>'item_number',
                    'status', 'error',
                    'error_message', SQLERRM
                ));
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'processed_count', jsonb_array_length(p_payload),
        'inserted_count', v_inserted_count,
        'updated_count', 0,
        'error_count', v_error_count,
        'details', v_details
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_transformation_create(
    p_branch_id bigint,
    p_source_inventory_item_id bigint,
    p_transformation_number varchar(50),
    p_consumed_weight numeric(14,3),
    p_outputs jsonb,
    p_performed_at timestamp DEFAULT CURRENT_TIMESTAMP,
    p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_source inventory_item%ROWTYPE;
    v_transformation_id bigint;
    v_output jsonb;
    v_output_weight_total numeric(14,3) := 0;
    v_outputs_result jsonb := '[]'::jsonb;
    v_source_after jsonb;
    v_transformation_result jsonb;
BEGIN
    SELECT *
    INTO v_source
    FROM inventory_item
    WHERE inventory_item_id = p_source_inventory_item_id
      AND branch_id = p_branch_id
      AND is_enable = TRUE;

    PERFORM sp_internal_require(v_source.inventory_item_id IS NOT NULL, 'El item origen no existe, no pertenece a la sede o esta deshabilitado.');
    PERFORM sp_internal_require(v_source.item_classification <> 'waste', 'No se puede transformar un item clasificado como waste.');
    PERFORM sp_internal_require(COALESCE(p_consumed_weight, 0) > 0, 'consumed_weight debe ser mayor que cero.');
    PERFORM sp_internal_require(v_source.available_weight >= p_consumed_weight, 'El item origen no tiene peso disponible suficiente.');
    PERFORM sp_internal_require(jsonb_typeof(p_outputs) = 'array' AND jsonb_array_length(p_outputs) > 0, 'Debe suministrar al menos una salida en p_outputs.');
    PERFORM sp_internal_require(btrim(COALESCE(p_transformation_number, '')) <> '', 'transformation_number es obligatorio.');

    FOR v_output IN
        SELECT value
        FROM jsonb_array_elements(p_outputs)
    LOOP
        v_output_weight_total := v_output_weight_total + COALESCE((v_output->>'initial_weight')::numeric, 0);
    END LOOP;

    PERFORM sp_internal_require(ROUND(v_output_weight_total, 3) = ROUND(p_consumed_weight, 3), 'La suma de initial_weight de las salidas debe coincidir con consumed_weight.');

    INSERT INTO inventory_transformation (
        branch_id,
        source_inventory_item_id,
        transformation_number,
        consumed_weight,
        performed_at,
        notes
    )
    VALUES (
        p_branch_id,
        p_source_inventory_item_id,
        btrim(p_transformation_number),
        p_consumed_weight,
        COALESCE(p_performed_at, CURRENT_TIMESTAMP),
        NULLIF(btrim(p_notes), '')
    )
    RETURNING inventory_transformation_id INTO v_transformation_id;

    UPDATE inventory_item
    SET available_weight = available_weight - p_consumed_weight,
        stock_status = CASE
            WHEN available_weight - p_consumed_weight = 0 THEN 'consumed'
            ELSE stock_status
        END
    WHERE inventory_item_id = p_source_inventory_item_id;

    FOR v_output IN
        SELECT value
        FROM jsonb_array_elements(p_outputs)
    LOOP
        v_outputs_result := v_outputs_result || jsonb_build_array(
            sp_inventory_item_create(
                p_branch_id,
                COALESCE((v_output->>'product_id')::bigint, v_source.product_id),
                COALESCE((v_output->>'unit_of_measure_id')::bigint, v_source.unit_of_measure_id),
                NULL,
                v_transformation_id,
                v_output->>'item_number',
                COALESCE(v_output->>'item_classification', 'saleable'),
                (v_output->>'initial_weight')::numeric,
                COALESCE(
                    (v_output->>'available_weight')::numeric,
                    CASE
                        WHEN COALESCE(v_output->>'item_classification', 'saleable') = 'waste'
                            THEN 0
                        ELSE (v_output->>'initial_weight')::numeric
                    END
                ),
                COALESCE((v_output->>'unit_cost')::numeric, v_source.unit_cost),
                COALESCE(
                    v_output->>'stock_status',
                    CASE
                        WHEN COALESCE(v_output->>'item_classification', 'saleable') = 'waste'
                            THEN 'closed'
                        ELSE 'available'
                    END
                )
            )
        );
    END LOOP;

    SELECT to_jsonb(i) INTO v_source_after
    FROM inventory_item i
    WHERE i.inventory_item_id = p_source_inventory_item_id;

    SELECT to_jsonb(t) INTO v_transformation_result
    FROM inventory_transformation t
    WHERE t.inventory_transformation_id = v_transformation_id;

    RETURN jsonb_build_object(
        'transformation', v_transformation_result,
        'source_inventory_item_after', v_source_after,
        'outputs', v_outputs_result
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_transformation_get_by_id(
    p_inventory_transformation_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            t.inventory_transformation_id,
            t.branch_id,
            b.branch_code,
            t.source_inventory_item_id,
            s.item_number AS source_item_number,
            t.transformation_number,
            t.consumed_weight,
            t.performed_at,
            t.notes,
            t.is_enable
        FROM inventory_transformation t
        JOIN branch b
            ON b.branch_id = t.branch_id
        JOIN inventory_item s
            ON s.inventory_item_id = t.source_inventory_item_id
        WHERE t.inventory_transformation_id = p_inventory_transformation_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_transformation_list(
    p_branch_id bigint DEFAULT NULL,
    p_source_inventory_item_id bigint DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            t.inventory_transformation_id,
            t.branch_id,
            b.branch_code,
            t.source_inventory_item_id,
            s.item_number AS source_item_number,
            t.transformation_number,
            t.consumed_weight,
            t.performed_at,
            t.notes,
            t.is_enable
        FROM inventory_transformation t
        JOIN branch b
            ON b.branch_id = t.branch_id
        JOIN inventory_item s
            ON s.inventory_item_id = t.source_inventory_item_id
        WHERE (p_include_disabled OR t.is_enable = TRUE)
          AND (p_branch_id IS NULL OR t.branch_id = p_branch_id)
          AND (p_source_inventory_item_id IS NULL OR t.source_inventory_item_id = p_source_inventory_item_id)
        ORDER BY t.inventory_transformation_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_transformation_update_notes(
    p_inventory_transformation_id bigint,
    p_notes text
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    UPDATE inventory_transformation
    SET notes = NULLIF(btrim(p_notes), '')
    WHERE inventory_transformation_id = p_inventory_transformation_id;

    PERFORM sp_internal_require(FOUND, 'No existe la transformacion indicada.');

    SELECT to_jsonb(t) INTO v_result
    FROM inventory_transformation t
    WHERE t.inventory_transformation_id = p_inventory_transformation_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_inventory_transformation_disable(
    p_inventory_transformation_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM inventory_transformation
        WHERE inventory_transformation_id = p_inventory_transformation_id
          AND is_enable = TRUE
    ), 'No existe una transformacion habilitada con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1
        FROM inventory_item
        WHERE parent_transformation_id = p_inventory_transformation_id
          AND is_enable = TRUE
    ), 'No se puede deshabilitar la transformacion porque aun tiene items de salida activos.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1
        FROM ticket t
        JOIN inventory_item i
            ON i.inventory_item_id = t.inventory_item_id
        WHERE i.parent_transformation_id = p_inventory_transformation_id
          AND t.is_enable = TRUE
    ), 'No se puede deshabilitar la transformacion porque ya fue usada por tickets activos.');

    PERFORM sp_internal_disable_row('inventory_transformation', 'inventory_transformation_id', p_inventory_transformation_id);

    SELECT to_jsonb(t) INTO v_result
    FROM inventory_transformation t
    WHERE t.inventory_transformation_id = p_inventory_transformation_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_ticket_create(
    p_branch_id bigint,
    p_inventory_item_id bigint,
    p_product_id bigint,
    p_unit_of_measure_id bigint,
    p_ticket_number varchar(50),
    p_barcode varchar(100),
    p_product_name_snapshot varchar(150),
    p_unit_price_snapshot numeric(14,2),
    p_weight_snapshot numeric(14,3),
    p_total_snapshot numeric(14,2) DEFAULT NULL,
    p_printed_at timestamp DEFAULT CURRENT_TIMESTAMP
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_item inventory_item%ROWTYPE;
    v_product product%ROWTYPE;
    v_ticket_id bigint;
    v_result jsonb;
BEGIN
    SELECT *
    INTO v_item
    FROM inventory_item
    WHERE inventory_item_id = p_inventory_item_id
      AND branch_id = p_branch_id
      AND is_enable = TRUE;

    SELECT *
    INTO v_product
    FROM product
    WHERE product_id = p_product_id
      AND is_enable = TRUE;

    PERFORM sp_internal_require(v_item.inventory_item_id IS NOT NULL, 'El item de inventario indicado no existe, no pertenece a la sede o esta deshabilitado.');
    PERFORM sp_internal_require(v_product.product_id IS NOT NULL, 'El producto indicado no existe o esta deshabilitado.');
    PERFORM sp_internal_require(v_item.product_id = p_product_id, 'El producto del ticket debe coincidir con el item de inventario.');
    PERFORM sp_internal_require(v_item.unit_of_measure_id = p_unit_of_measure_id, 'La unidad del ticket debe coincidir con la del item de inventario.');
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM branch_unit_of_measure
        WHERE branch_id = p_branch_id
          AND unit_of_measure_id = p_unit_of_measure_id
          AND is_enable = TRUE
    ), 'La unidad de medida no esta habilitada para la sede.');
    PERFORM sp_internal_require(COALESCE(p_weight_snapshot, 0) > 0, 'weight_snapshot debe ser mayor que cero.');
    PERFORM sp_internal_require(v_item.available_weight >= p_weight_snapshot, 'El item no tiene peso disponible suficiente para emitir el ticket.');
    PERFORM sp_internal_require(btrim(COALESCE(p_ticket_number, '')) <> '', 'ticket_number es obligatorio.');
    PERFORM sp_internal_require(btrim(COALESCE(p_barcode, '')) <> '', 'barcode es obligatorio.');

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
        p_branch_id,
        p_inventory_item_id,
        p_product_id,
        p_unit_of_measure_id,
        btrim(p_ticket_number),
        btrim(p_barcode),
        COALESCE(NULLIF(btrim(p_product_name_snapshot), ''), v_product.product_name),
        p_unit_price_snapshot,
        p_weight_snapshot,
        COALESCE(p_total_snapshot, ROUND(p_weight_snapshot * p_unit_price_snapshot, 2)),
        COALESCE(p_printed_at, CURRENT_TIMESTAMP)
    )
    RETURNING ticket_id INTO v_ticket_id;

    UPDATE inventory_item
    SET available_weight = available_weight - p_weight_snapshot,
        stock_status = CASE
            WHEN available_weight - p_weight_snapshot = 0 THEN 'consumed'
            ELSE stock_status
        END
    WHERE inventory_item_id = p_inventory_item_id;

    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            t.ticket_id,
            t.branch_id,
            t.inventory_item_id,
            t.product_id,
            t.unit_of_measure_id,
            t.ticket_number,
            t.barcode,
            t.product_name_snapshot,
            t.unit_price_snapshot,
            t.weight_snapshot,
            t.total_snapshot,
            t.printed_at,
            t.is_enable,
            (
                SELECT available_weight
                FROM inventory_item
                WHERE inventory_item_id = t.inventory_item_id
            ) AS inventory_available_weight_after
        FROM ticket t
        WHERE t.ticket_id = v_ticket_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_ticket_get_by_id(
    p_ticket_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            t.ticket_id,
            t.branch_id,
            b.branch_code,
            t.inventory_item_id,
            i.item_number,
            t.product_id,
            p.product_code,
            t.unit_of_measure_id,
            u.symbol,
            t.ticket_number,
            t.barcode,
            t.product_name_snapshot,
            t.unit_price_snapshot,
            t.weight_snapshot,
            t.total_snapshot,
            t.printed_at,
            t.is_enable
        FROM ticket t
        JOIN branch b
            ON b.branch_id = t.branch_id
        JOIN inventory_item i
            ON i.inventory_item_id = t.inventory_item_id
        JOIN product p
            ON p.product_id = t.product_id
        JOIN unit_of_measure u
            ON u.unit_of_measure_id = t.unit_of_measure_id
        WHERE t.ticket_id = p_ticket_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_ticket_get_by_barcode(
    p_barcode varchar(100)
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT sp_ticket_get_by_id(t.ticket_id) INTO v_result
    FROM ticket t
    WHERE t.barcode = p_barcode;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_ticket_list(
    p_branch_id bigint DEFAULT NULL,
    p_ticket_number varchar(50) DEFAULT NULL,
    p_barcode varchar(100) DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            t.ticket_id,
            t.branch_id,
            b.branch_code,
            t.ticket_number,
            t.barcode,
            t.product_name_snapshot,
            t.weight_snapshot,
            t.total_snapshot,
            t.printed_at,
            t.is_enable
        FROM ticket t
        JOIN branch b
            ON b.branch_id = t.branch_id
        WHERE (p_include_disabled OR t.is_enable = TRUE)
          AND (p_branch_id IS NULL OR t.branch_id = p_branch_id)
          AND (p_ticket_number IS NULL OR t.ticket_number ILIKE '%' || p_ticket_number || '%')
          AND (p_barcode IS NULL OR t.barcode ILIKE '%' || p_barcode || '%')
        ORDER BY t.ticket_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_ticket_cancel(
    p_ticket_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_ticket ticket%ROWTYPE;
    v_result jsonb;
BEGIN
    SELECT *
    INTO v_ticket
    FROM ticket
    WHERE ticket_id = p_ticket_id
      AND is_enable = TRUE;

    PERFORM sp_internal_require(v_ticket.ticket_id IS NOT NULL, 'No existe un ticket habilitado con el id indicado.');
    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1
        FROM sale
        WHERE ticket_id = p_ticket_id
          AND is_enable = TRUE
    ), 'No se puede cancelar el ticket porque ya tiene una venta activa asociada.');

    UPDATE inventory_item
    SET available_weight = available_weight + v_ticket.weight_snapshot,
        stock_status = 'available'
    WHERE inventory_item_id = v_ticket.inventory_item_id;

    PERFORM sp_internal_disable_row('ticket', 'ticket_id', p_ticket_id);

    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            t.ticket_id,
            t.ticket_number,
            t.barcode,
            t.is_enable,
            i.available_weight AS inventory_available_weight_after
        FROM ticket t
        JOIN inventory_item i
            ON i.inventory_item_id = t.inventory_item_id
        WHERE t.ticket_id = p_ticket_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_sale_create_from_ticket(
    p_branch_id bigint,
    p_ticket_id bigint,
    p_sale_number varchar(50),
    p_sale_at timestamp DEFAULT CURRENT_TIMESTAMP,
    p_subtotal_amount numeric(14,2) DEFAULT NULL,
    p_total_amount numeric(14,2) DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_ticket ticket%ROWTYPE;
    v_sale_id bigint;
    v_result jsonb;
BEGIN
    SELECT *
    INTO v_ticket
    FROM ticket
    WHERE ticket_id = p_ticket_id
      AND branch_id = p_branch_id
      AND is_enable = TRUE;

    PERFORM sp_internal_require(v_ticket.ticket_id IS NOT NULL, 'El ticket indicado no existe, no pertenece a la sede o esta deshabilitado.');
    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1 FROM sale WHERE ticket_id = p_ticket_id
    ), 'Ya existe una venta para ese ticket.');
    PERFORM sp_internal_require(btrim(COALESCE(p_sale_number, '')) <> '', 'sale_number es obligatorio.');

    INSERT INTO sale (
        branch_id,
        ticket_id,
        sale_number,
        sale_at,
        subtotal_amount,
        total_amount
    )
    VALUES (
        p_branch_id,
        p_ticket_id,
        btrim(p_sale_number),
        COALESCE(p_sale_at, CURRENT_TIMESTAMP),
        COALESCE(p_subtotal_amount, v_ticket.total_snapshot),
        COALESCE(p_total_amount, COALESCE(p_subtotal_amount, v_ticket.total_snapshot))
    )
    RETURNING sale_id INTO v_sale_id;

    SELECT to_jsonb(s) INTO v_result
    FROM sale s
    WHERE s.sale_id = v_sale_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_sale_get_by_id(
    p_sale_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            s.sale_id,
            s.branch_id,
            b.branch_code,
            s.ticket_id,
            t.ticket_number,
            s.sale_number,
            s.sale_at,
            s.subtotal_amount,
            s.total_amount,
            s.is_enable
        FROM sale s
        JOIN branch b
            ON b.branch_id = s.branch_id
        JOIN ticket t
            ON t.ticket_id = s.ticket_id
        WHERE s.sale_id = p_sale_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_sale_list(
    p_branch_id bigint DEFAULT NULL,
    p_ticket_id bigint DEFAULT NULL,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            s.sale_id,
            s.branch_id,
            b.branch_code,
            s.ticket_id,
            t.ticket_number,
            s.sale_number,
            s.sale_at,
            s.total_amount,
            s.is_enable
        FROM sale s
        JOIN branch b
            ON b.branch_id = s.branch_id
        JOIN ticket t
            ON t.ticket_id = s.ticket_id
        WHERE (p_include_disabled OR s.is_enable = TRUE)
          AND (p_branch_id IS NULL OR s.branch_id = p_branch_id)
          AND (p_ticket_id IS NULL OR s.ticket_id = p_ticket_id)
        ORDER BY s.sale_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_sale_void(
    p_sale_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM sale
        WHERE sale_id = p_sale_id
          AND is_enable = TRUE
    ), 'No existe una venta habilitada con el id indicado.');

    PERFORM sp_internal_require(NOT EXISTS (
        SELECT 1
        FROM sale_payment
        WHERE sale_id = p_sale_id
          AND is_enable = TRUE
    ), 'No se puede anular la venta mientras existan pagos activos.');

    PERFORM sp_internal_disable_row('sale', 'sale_id', p_sale_id);

    SELECT to_jsonb(s) INTO v_result
    FROM sale s
    WHERE s.sale_id = p_sale_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_sale_payment_create(
    p_sale_id bigint,
    p_payment_method_id bigint,
    p_branch_id bigint,
    p_payment_reference varchar(100) DEFAULT NULL,
    p_paid_amount numeric(14,2) DEFAULT NULL,
    p_paid_at timestamp DEFAULT CURRENT_TIMESTAMP
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_sale sale%ROWTYPE;
    v_existing_paid numeric(14,2);
    v_sale_payment_id bigint;
    v_result jsonb;
BEGIN
    SELECT *
    INTO v_sale
    FROM sale
    WHERE sale_id = p_sale_id
      AND branch_id = p_branch_id
      AND is_enable = TRUE;

    PERFORM sp_internal_require(v_sale.sale_id IS NOT NULL, 'La venta indicada no existe, no pertenece a la sede o esta deshabilitada.');
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM payment_method
        WHERE payment_method_id = p_payment_method_id
          AND is_enable = TRUE
    ), 'El metodo de pago indicado no existe o esta deshabilitado.');

    SELECT COALESCE(SUM(sp.paid_amount), 0)
    INTO v_existing_paid
    FROM sale_payment sp
    WHERE sp.sale_id = p_sale_id
      AND sp.is_enable = TRUE;

    PERFORM sp_internal_require(COALESCE(p_paid_amount, 0) > 0, 'paid_amount debe ser mayor que cero.');
    PERFORM sp_internal_require(v_existing_paid + p_paid_amount <= v_sale.total_amount, 'La suma de pagos no puede superar el total de la venta.');

    INSERT INTO sale_payment (
        sale_id,
        payment_method_id,
        branch_id,
        payment_reference,
        paid_amount,
        paid_at
    )
    VALUES (
        p_sale_id,
        p_payment_method_id,
        p_branch_id,
        NULLIF(btrim(p_payment_reference), ''),
        p_paid_amount,
        COALESCE(p_paid_at, CURRENT_TIMESTAMP)
    )
    RETURNING sale_payment_id INTO v_sale_payment_id;

    SELECT to_jsonb(sp) INTO v_result
    FROM sale_payment sp
    WHERE sp.sale_payment_id = v_sale_payment_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_sale_payment_get_by_id(
    p_sale_payment_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            sp.sale_payment_id,
            sp.sale_id,
            s.sale_number,
            sp.payment_method_id,
            pm.payment_method_code,
            pm.payment_method_name,
            sp.branch_id,
            b.branch_code,
            sp.payment_reference,
            sp.paid_amount,
            sp.paid_at,
            sp.is_enable
        FROM sale_payment sp
        JOIN sale s
            ON s.sale_id = sp.sale_id
        JOIN payment_method pm
            ON pm.payment_method_id = sp.payment_method_id
        JOIN branch b
            ON b.branch_id = sp.branch_id
        WHERE sp.sale_payment_id = p_sale_payment_id
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_sale_payment_list_by_sale(
    p_sale_id bigint,
    p_include_disabled boolean DEFAULT FALSE
)
RETURNS SETOF jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT to_jsonb(x)
    FROM (
        SELECT
            sp.sale_payment_id,
            sp.sale_id,
            pm.payment_method_code,
            pm.payment_method_name,
            sp.payment_reference,
            sp.paid_amount,
            sp.paid_at,
            sp.is_enable
        FROM sale_payment sp
        JOIN payment_method pm
            ON pm.payment_method_id = sp.payment_method_id
        WHERE sp.sale_id = p_sale_id
          AND (p_include_disabled OR sp.is_enable = TRUE)
        ORDER BY sp.sale_payment_id
    ) AS x;
END;
$$;

CREATE OR REPLACE FUNCTION sp_sale_payment_void(
    p_sale_payment_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM sp_internal_require(EXISTS (
        SELECT 1
        FROM sale_payment
        WHERE sale_payment_id = p_sale_payment_id
          AND is_enable = TRUE
    ), 'No existe un pago habilitado con el id indicado.');

    PERFORM sp_internal_disable_row('sale_payment', 'sale_payment_id', p_sale_payment_id);

    SELECT to_jsonb(sp) INTO v_result
    FROM sale_payment sp
    WHERE sp.sale_payment_id = p_sale_payment_id;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_create_ticket_and_reserve_inventory(
    p_branch_id bigint,
    p_inventory_item_id bigint,
    p_product_id bigint,
    p_unit_of_measure_id bigint,
    p_ticket_number varchar(50),
    p_barcode varchar(100),
    p_product_name_snapshot varchar(150),
    p_unit_price_snapshot numeric(14,2),
    p_weight_snapshot numeric(14,3),
    p_total_snapshot numeric(14,2) DEFAULT NULL,
    p_printed_at timestamp DEFAULT CURRENT_TIMESTAMP
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN sp_ticket_create(
        p_branch_id,
        p_inventory_item_id,
        p_product_id,
        p_unit_of_measure_id,
        p_ticket_number,
        p_barcode,
        p_product_name_snapshot,
        p_unit_price_snapshot,
        p_weight_snapshot,
        p_total_snapshot,
        p_printed_at
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_confirm_sale_and_register_payment(
    p_branch_id bigint,
    p_ticket_id bigint,
    p_sale_number varchar(50),
    p_payment_method_id bigint,
    p_payment_reference varchar(100) DEFAULT NULL,
    p_sale_at timestamp DEFAULT CURRENT_TIMESTAMP,
    p_paid_at timestamp DEFAULT CURRENT_TIMESTAMP,
    p_subtotal_amount numeric(14,2) DEFAULT NULL,
    p_total_amount numeric(14,2) DEFAULT NULL,
    p_paid_amount numeric(14,2) DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_sale jsonb;
    v_sale_id bigint;
    v_ticket ticket%ROWTYPE;
    v_payment jsonb;
BEGIN
    SELECT *
    INTO v_ticket
    FROM ticket
    WHERE ticket_id = p_ticket_id
      AND branch_id = p_branch_id
      AND is_enable = TRUE;

    PERFORM sp_internal_require(v_ticket.ticket_id IS NOT NULL, 'El ticket indicado no existe, no pertenece a la sede o esta deshabilitado.');

    v_sale := sp_sale_create_from_ticket(
        p_branch_id,
        p_ticket_id,
        p_sale_number,
        p_sale_at,
        p_subtotal_amount,
        p_total_amount
    );

    v_sale_id := (v_sale->>'sale_id')::bigint;

    v_payment := sp_sale_payment_create(
        v_sale_id,
        p_payment_method_id,
        p_branch_id,
        p_payment_reference,
        COALESCE(p_paid_amount, COALESCE(p_total_amount, COALESCE(p_subtotal_amount, v_ticket.total_snapshot))),
        p_paid_at
    );

    RETURN jsonb_build_object(
        'sale', v_sale,
        'payment', v_payment
    );
END;
$$;

CREATE OR REPLACE FUNCTION sp_cancel_ticket_and_release_inventory(
    p_ticket_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN sp_ticket_cancel(p_ticket_id);
END;
$$;

CREATE OR REPLACE FUNCTION sp_invoice_simple_get_by_sale_id(
    p_sale_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT to_jsonb(x) INTO v_result
    FROM (
        SELECT
            b.branch_name,
            s.sale_id,
            s.sale_number,
            t.ticket_id,
            t.ticket_number,
            t.barcode,
            t.product_name_snapshot AS product_name,
            t.unit_price_snapshot AS unit_price,
            u.symbol AS unit_symbol,
            t.weight_snapshot AS quantity,
            t.total_snapshot AS product_total,
            s.total_amount AS total_to_pay,
            COALESCE(jsonb_agg(
                jsonb_build_object(
                    'sale_payment_id', sp.sale_payment_id,
                    'payment_method_name', pm.payment_method_name,
                    'payment_reference', sp.payment_reference,
                    'paid_amount', sp.paid_amount,
                    'paid_at', sp.paid_at
                )
            ) FILTER (WHERE sp.sale_payment_id IS NOT NULL), '[]'::jsonb) AS payments,
            s.sale_at
        FROM sale s
        JOIN ticket t
            ON t.branch_id = s.branch_id
           AND t.ticket_id = s.ticket_id
        JOIN branch b
            ON b.branch_id = s.branch_id
        JOIN unit_of_measure u
            ON u.unit_of_measure_id = t.unit_of_measure_id
        LEFT JOIN sale_payment sp
            ON sp.branch_id = s.branch_id
           AND sp.sale_id = s.sale_id
           AND sp.is_enable = TRUE
        LEFT JOIN payment_method pm
            ON pm.payment_method_id = sp.payment_method_id
        WHERE s.sale_id = p_sale_id
        GROUP BY
            b.branch_name,
            s.sale_id,
            s.sale_number,
            t.ticket_id,
            t.ticket_number,
            t.barcode,
            t.product_name_snapshot,
            t.unit_price_snapshot,
            u.symbol,
            t.weight_snapshot,
            t.total_snapshot,
            s.total_amount,
            s.sale_at
    ) AS x;

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION sp_invoice_simple_get_by_ticket_id(
    p_ticket_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT sp_invoice_simple_get_by_sale_id(s.sale_id) INTO v_result
    FROM sale s
    WHERE s.ticket_id = p_ticket_id
    ORDER BY s.sale_id
    LIMIT 1;

    RETURN v_result;
END;
$$;
