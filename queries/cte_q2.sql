-- Query 2: Top 10 spenders per signup cohort (CTE + LATERAL join)
WITH spend AS (
    SELECT u.user_id, u.cohort_month, COALESCE(SUM(o.amount), 0) AS total_spend
    FROM users u
    LEFT JOIN orders o ON o.user_id = u.user_id
    GROUP BY u.user_id, u.cohort_month
),
cohorts AS (
    SELECT DISTINCT cohort_month FROM users
)
SELECT c.cohort_month, top.user_id, top.total_spend, top.rank_in_cohort
FROM cohorts c
CROSS JOIN LATERAL (
    SELECT s.user_id, s.total_spend,
           1 + (SELECT count(*) FROM spend s2
                WHERE s2.cohort_month = c.cohort_month
                  AND s2.total_spend > s.total_spend) AS rank_in_cohort
    FROM spend s
    WHERE s.cohort_month = c.cohort_month
    ORDER BY s.total_spend DESC
    LIMIT 10
) top
ORDER BY c.cohort_month, top.rank_in_cohort;
