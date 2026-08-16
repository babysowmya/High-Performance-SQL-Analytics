-- Query 4: Churn risk, current 30d vs previous 30d orders (Window Function, LAG)
WITH buckets AS (
    SELECT user_id,
           CASE WHEN created_at >= now() - interval '30 days' THEN 1 ELSE 0 END AS period
    FROM orders
    WHERE created_at >= now() - interval '60 days'
),
user_periods AS (
    SELECT DISTINCT user_id FROM buckets
),
periods AS (
    SELECT * FROM (VALUES (0), (1)) AS p(period)
),
agg AS (
    SELECT up.user_id, p.period, COUNT(b.user_id) AS order_count
    FROM user_periods up
    CROSS JOIN periods p
    LEFT JOIN buckets b ON b.user_id = up.user_id AND b.period = p.period
    GROUP BY up.user_id, p.period
),
lagged AS (
    SELECT user_id, period, order_count,
           LAG(order_count) OVER (PARTITION BY user_id ORDER BY period) AS prev_period_count
    FROM agg
)
SELECT user_id,
       MAX(order_count) FILTER (WHERE period = 1) AS orders_last_30d,
       MAX(prev_period_count) FILTER (WHERE period = 1) AS orders_prev_30d
FROM lagged
GROUP BY user_id
HAVING MAX(order_count) FILTER (WHERE period = 1) < MAX(prev_period_count) FILTER (WHERE period = 1)
ORDER BY user_id;