-- 04 — Each customer's first order (CTE + join back).
-- The pattern to learn: aggregate in a CTE (MIN date per
-- customer), then join back to the orders table to fetch the
-- full row that produced the aggregate. MIN alone can't give you
-- the order_id.
WITH ranked AS (
    SELECT customer_id, order_id, order_date,
           ROW_NUMBER() OVER (
               PARTITION BY customer_id ORDER BY order_date, order_id
           ) AS rn
    FROM orders
)
SELECT c.customer_id, c.name, r.order_id, r.order_date AS first_order_date
FROM ranked AS r
JOIN customers AS c ON c.customer_id = r.customer_id
WHERE r.rn = 1
ORDER BY r.order_date, c.customer_id;
