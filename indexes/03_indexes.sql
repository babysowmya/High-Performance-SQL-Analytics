-- Apply AFTER capturing baseline EXPLAIN (ANALYZE, BUFFERS) results.
-- Re-run the same EXPLAIN commands after this to measure the speedup.

CREATE INDEX idx_orders_user_created ON orders(user_id, created_at);
CREATE INDEX idx_users_cohort_month ON users(cohort_month);

ANALYZE orders;
ANALYZE users;
