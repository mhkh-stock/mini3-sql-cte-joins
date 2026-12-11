-- 03 — Monthly revenue, including months with zero sales.
-- The pattern to learn: build a months "spine" in a CTE first,
-- then LEFT JOIN the real revenue onto it. Grouping the orders
-- table alone can never show July, because July has no rows.
WITH RECURSIVE bounds AS (
    SELECT MIN(substr(order_date, 1, 7)) AS first_month,
           substr(date(MAX(order_date), '+1 month'), 1, 7) AS last_month
    FROM orders
),
months(month) AS (
    SELECT first_month FROM bounds WHERE first_month IS NOT NULL
    UNION ALL
    SELECT substr(date(month || '-01', '+1 month'), 1, 7)
    FROM months, bounds WHERE month < bounds.last_month
),
monthly AS (
    SELECT substr(o.order_date, 1, 7) AS month,
           SUM(oi.quantity * oi.unit_price_at_sale) AS revenue
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    GROUP BY month
)
SELECT m.month,
       COALESCE(mo.revenue, 0) AS revenue_pkr
FROM months AS m
LEFT JOIN monthly AS mo ON mo.month = m.month
ORDER BY m.month;
