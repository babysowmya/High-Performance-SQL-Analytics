-- Query 5: Each order's % share of the user's lifetime total (CTE)
WITH totals AS (
    SELECT user_id, SUM(amount) AS lifetime_total
    FROM orders
    GROUP BY user_id
)
SELECT o.order_id, o.user_id, o.amount,
       ROUND(o.amount / t.lifetime_total * 100, 4) AS lifetime_share_pct
FROM orders o
JOIN totals t ON t.user_id = o.user_id
ORDER BY o.order_id;
