-- 200,000 users, cohort spread over last 24 months, ~30% have a referrer
INSERT INTO users (user_id, email, cohort_month, referred_by)
SELECT
    gs,
    'user' || gs || '@example.com',
    (date_trunc('month', now()) - ((floor(random()*24))::text || ' months')::interval)::date,
    CASE WHEN gs > 1 AND random() < 0.3
         THEN floor(random() * (gs - 1) + 1)::int
         ELSE NULL END
FROM generate_series(1, 200000) AS gs;

-- 1,000,000 orders, power-law skewed toward low user_ids (simulates whales vs casual buyers)
INSERT INTO orders (user_id, product_id, amount, status, created_at)
SELECT
    (floor(power(random(), 2.5) * 200000) + 1)::int,
    floor(random() * 500) + 1,
    round((random() * 490 + 10)::numeric, 2),
    (ARRAY['completed','pending','refunded','cancelled'])[floor(random()*4)+1],
    now() - (random() * interval '730 days')
FROM generate_series(1, 1000000);

ANALYZE users;
ANALYZE orders;
