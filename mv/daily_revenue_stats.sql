CREATE MATERIALIZED VIEW daily_revenue_stats AS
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
ORDER BY day
WITH NO DATA;

CREATE UNIQUE INDEX ON daily_revenue_stats (day);
REFRESH MATERIALIZED VIEW daily_revenue_stats;

-- Verify registration:
-- SELECT count(*) FROM pg_matviews WHERE matviewname = 'daily_revenue_stats';

-- To measure refresh cost after inserting new orders:
-- \timing on
-- REFRESH MATERIALIZED VIEW CONCURRENTLY daily_revenue_stats;
