-- Query 5: Each order's % share of the user's lifetime total (Window Function)
SELECT order_id, user_id, amount,
       ROUND(amount / SUM(amount) OVER (PARTITION BY user_id) * 100, 4) AS lifetime_share_pct
FROM orders
ORDER BY order_id;
