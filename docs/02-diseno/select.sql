-- Consultas analiticas para explotar los datos cargados por inserst.sql.

-- 1. Ventas categorizadas por tipo de proteina por mes
SELECT
    TO_CHAR(DATE_TRUNC('month', s.sale_at), 'YYYY-MM') AS sale_month,
    pt.protein_name,
    COUNT(*) AS total_sales,
    ROUND(SUM(t.weight_snapshot), 3) AS total_weight_sold,
    ROUND(SUM(s.total_amount), 2) AS total_sold_amount
FROM sale s
JOIN ticket t
    ON t.branch_id = s.branch_id
   AND t.ticket_id = s.ticket_id
JOIN product p
    ON p.product_id = t.product_id
JOIN protein_type pt
    ON pt.protein_type_id = p.protein_type_id
WHERE s.is_enable = TRUE
  AND t.is_enable = TRUE
  AND p.is_enable = TRUE
  AND pt.is_enable = TRUE
GROUP BY
    DATE_TRUNC('month', s.sale_at),
    pt.protein_name
ORDER BY
    sale_month,
    pt.protein_name;


-- 2. Sedes que mas vendieron y producto mas vendido por sede
WITH branch_sales AS (
    SELECT
        b.branch_id,
        b.branch_name,
        COUNT(*) AS total_sales,
        ROUND(SUM(s.total_amount), 2) AS total_sold_amount
    FROM branch b
    JOIN sale s
        ON s.branch_id = b.branch_id
    WHERE b.is_enable = TRUE
      AND s.is_enable = TRUE
    GROUP BY
        b.branch_id,
        b.branch_name
),
product_sales_by_branch AS (
    SELECT
        s.branch_id,
        p.product_id,
        p.product_name,
        COUNT(*) AS product_sales_count,
        ROUND(SUM(s.total_amount), 2) AS product_sold_amount,
        ROUND(SUM(t.weight_snapshot), 3) AS product_weight_sold
    FROM sale s
    JOIN ticket t
        ON t.branch_id = s.branch_id
       AND t.ticket_id = s.ticket_id
    JOIN product p
        ON p.product_id = t.product_id
    WHERE s.is_enable = TRUE
      AND t.is_enable = TRUE
      AND p.is_enable = TRUE
    GROUP BY
        s.branch_id,
        p.product_id,
        p.product_name
),
ranked_products AS (
    SELECT
        psb.*,
        ROW_NUMBER() OVER (
            PARTITION BY psb.branch_id
            ORDER BY psb.product_sales_count DESC, psb.product_sold_amount DESC, psb.product_name
        ) AS product_rank
    FROM product_sales_by_branch psb
),
ranked_branches AS (
    SELECT
        bs.*,
        ROW_NUMBER() OVER (
            ORDER BY bs.total_sold_amount DESC, bs.total_sales DESC, bs.branch_name
        ) AS branch_rank
    FROM branch_sales bs
)
SELECT
    rb.branch_rank,
    rb.branch_name,
    rb.total_sales,
    rb.total_sold_amount,
    rp.product_name AS top_product_name,
    rp.product_sales_count AS top_product_sales_count,
    rp.product_weight_sold AS top_product_weight_sold,
    rp.product_sold_amount AS top_product_sold_amount
FROM ranked_branches rb
LEFT JOIN ranked_products rp
    ON rp.branch_id = rb.branch_id
   AND rp.product_rank = 1
ORDER BY rb.branch_rank;


-- 3. Inventario existente por sede y categoria de proteina
SELECT
    b.branch_name,
    pt.protein_name,
    COUNT(*) AS available_inventory_items,
    ROUND(SUM(ii.available_weight), 3) AS total_available_weight,
    ROUND(SUM(ii.available_weight * ii.unit_cost), 2) AS estimated_inventory_cost
FROM inventory_item ii
JOIN branch b
    ON b.branch_id = ii.branch_id
JOIN product p
    ON p.product_id = ii.product_id
JOIN protein_type pt
    ON pt.protein_type_id = p.protein_type_id
WHERE ii.is_enable = TRUE
  AND b.is_enable = TRUE
  AND p.is_enable = TRUE
  AND pt.is_enable = TRUE
  AND ii.stock_status = 'available'
  AND ii.item_classification IN ('received', 'saleable', 'reusable')
  AND ii.available_weight > 0
GROUP BY
    b.branch_name,
    pt.protein_name
ORDER BY
    b.branch_name,
    pt.protein_name;
