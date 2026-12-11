-- 10 — Each customer's biggest single order (CTE + join back).
-- Same shape as 04, different aggregate: MAX order total per
-- customer, joined back to fetch the order that produced it.
WITH order_totals AS (
    SELECT order_id,
           SUM(quantity * unit_price_at_sale) AS order_total
    FROM order_items
    GROUP BY order_id
),
ranked AS (
    SELECT o.customer_id, o.order_id, o.order_date, ot.order_total,
           ROW_NUMBER() OVER (
               PARTITION BY o.customer_id
               ORDER BY ot.order_total DESC, o.order_date, o.order_id
           ) AS rn
    FROM orders AS o
    JOIN order_totals AS ot ON ot.order_id = o.order_id
)
SELECT c.customer_id, c.name, r.order_id, r.order_date,
       r.order_total AS biggest_order_pkr
FROM ranked AS r
JOIN customers AS c ON c.customer_id = r.customer_id
WHERE r.rn = 1
ORDER BY biggest_order_pkr DESC, c.customer_id;
