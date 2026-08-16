-- Query 1: 7-day rolling average revenue, last 90 days (CTE, correlated subquery)
WITH daily AS (
    SELECT date_trunc('day', created_at)::date AS day, SUM(amount) AS daily_revenue
    FROM orders
    WHERE created_at >= now() - interval '90 days'
    GROUP BY 1
)
SELECT d1.day, d1.daily_revenue,
       ROUND((SELECT AVG(d2.daily_revenue)
              FROM daily d2
              WHERE d2.day BETWEEN d1.day - 6 AND d1.day), 2) AS rolling_7d_avg
FROM daily d1
ORDER BY d1.day;
