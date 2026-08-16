-- Referral chain depth for the top 100 users by order count
-- A window function cannot do this: it needs a FIXED partition/frame known in
-- advance, but referral chains have VARIABLE depth determined by the data
-- itself (how many hops until referred_by is NULL). WITH RECURSIVE
-- re-executes the recursive term against the previous iteration's output
-- until no rows are returned, which is the only way to walk an unknown-depth
-- chain in SQL.

WITH RECURSIVE top_users AS (
    SELECT u.user_id, COUNT(o.order_id) AS order_count
    FROM users u
    JOIN orders o ON o.user_id = u.user_id
    GROUP BY u.user_id
    ORDER BY order_count DESC
    LIMIT 100
),
referral_chain AS (
    -- anchor: each top user starts its own chain at depth 1
    SELECT u.user_id AS origin_user_id, u.referred_by, 1 AS chain_depth
    FROM users u
    WHERE u.user_id IN (SELECT user_id FROM top_users)

    UNION ALL

    -- recursive step: walk upward through referred_by
    SELECT rc.origin_user_id, u.referred_by, rc.chain_depth + 1
    FROM referral_chain rc
    JOIN users u ON u.user_id = rc.referred_by
)
SELECT origin_user_id AS user_id, MAX(chain_depth) AS chain_depth
FROM referral_chain
GROUP BY origin_user_id
ORDER BY chain_depth DESC;
