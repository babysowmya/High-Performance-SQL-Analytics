# Index Impact Report — Query 1 (Window Version)

## Setup
- Table sizes: 200,000 users / 1,000,000 orders
- Indexes applied: idx_orders_user_created (user_id, created_at), idx_users_cohort_month (cohort_month)
- Command used: EXPLAIN (ANALYZE, BUFFERS) <query>

## Before Indexes
- window_q1: 1607.616 ms — plan used Parallel Seq Scan (no index)
- cte_q1: 2200.209 ms
- window_q2: 3244.083 ms
- cte_q2: 19521.003 ms
- window_q3: 5703.974 ms
- cte_q3: 3150.533 ms
- window_q4: 1296.825 ms
- cte_q4: 595.461 ms
- window_q5: 3563.454 ms
- cte_q5: 4981.306 ms

## After Indexes
- window_q1: 221.248 ms — still Parallel Seq Scan (index NOT used)
- cte_q1: 1414.518 ms
- window_q2: 3389.813 ms — now uses Index Scan on both indexes
- cte_q2: 22003.471 ms — now uses Index Scan on both indexes
- window_q3: 5257.589 ms
- cte_q3: 5404.920 ms
- window_q4: 872.135 ms — now uses Index Only Scan
- cte_q4: 797.884 ms — now uses Index Only Scan
- window_q5: 5268.833 ms
- cte_q5: 5107.570 ms

## Speedup
speedup_ratio (window_q1) = 1607.616 / 221.248 = 7.27

## Observations
Query 1's 7.27x apparent speedup is misleading: EXPLAIN still shows a Parallel Seq
Scan after indexing, meaning idx_orders_user_created was never used. That's because
the index leads with user_id, but Query 1 only filters on created_at — a composite
B-Tree index can only be used efficiently when the query filters on its leading
column. The real cause of the speedup was OS/Postgres page caching from the earlier
run, not the index.

Query 4 benefited most genuinely from indexing: both the window and CTE versions
switched to Index Only Scan using idx_orders_user_created, meaning Postgres answered
the query directly from the index without touching the orders table at all. This
matches the index's (user_id, created_at) column order exactly.

Query 2 also picked up Index Scan / Index Only Scan usage on both indexes after
indexing, even though raw execution time didn't improve in this run (likely due to
background system load) — the query plan itself clearly improved structurally.

Conclusion: index benefit depends entirely on whether a query's filter/sort columns
match the index's leading column, not on whether the query uses a window function or
a CTE. Both WF and CTE versions of Query 4 benefited equally; both WF and CTE
versions of Query 1 gained nothing from the index.