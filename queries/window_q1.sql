-- Query 1: 7-day rolling average revenue, last 90 days (Window Function)
WITH daily AS (
    SELECT date_trunc('day', created_at)::date AS day, SUM(amount) AS daily_revenue
    FROM orders
    WHERE created_at >= now() - interval '90 days'
    GROUP BY 1
)
SELECT day, daily_revenue,
       ROUND(AVG(daily_revenue) OVER (
           ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
       ), 2) AS rolling_7d_avg
FROM daily
ORDER BY day;
