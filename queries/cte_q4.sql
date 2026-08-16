-- Query 4: Churn risk, current 30d vs previous 30d orders (CTE, two buckets joined)
WITH last_30 AS (
    SELECT user_id, COUNT(*) AS orders_last_30d
    FROM orders
    WHERE created_at >= now() - interval '30 days'
    GROUP BY user_id
),
prev_30 AS (
    SELECT user_id, COUNT(*) AS orders_prev_30d
    FROM orders
    WHERE created_at >= now() - interval '60 days' AND created_at < now() - interval '30 days'
    GROUP BY user_id
)
SELECT COALESCE(l.user_id, p.user_id) AS user_id,
       COALESCE(l.orders_last_30d, 0) AS orders_last_30d,
       COALESCE(p.orders_prev_30d, 0) AS orders_prev_30d
FROM last_30 l
FULL OUTER JOIN prev_30 p ON p.user_id = l.user_id
WHERE COALESCE(l.orders_last_30d, 0) < COALESCE(p.orders_prev_30d, 0)
ORDER BY COALESCE(l.user_id, p.user_id);