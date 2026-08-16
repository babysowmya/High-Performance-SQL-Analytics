-- Query 2: Top 10 spenders per signup cohort (Window Function)
WITH spend AS (
    SELECT u.user_id, u.cohort_month, COALESCE(SUM(o.amount), 0) AS total_spend
    FROM users u
    LEFT JOIN orders o ON o.user_id = u.user_id
    GROUP BY u.user_id, u.cohort_month
),
ranked AS (
    SELECT *, RANK() OVER (PARTITION BY cohort_month ORDER BY total_spend DESC) AS rank_in_cohort
    FROM spend
)
SELECT cohort_month, user_id, total_spend, rank_in_cohort
FROM ranked
WHERE rank_in_cohort <= 10
ORDER BY cohort_month, rank_in_cohort;
