# High-Performance SQL Analytics: Window Functions vs CTEs in PostgreSQL

A benchmarking suite comparing Window Functions and Common Table Expressions (CTEs)
for analytical queries in PostgreSQL, using a 1.2M-row e-commerce dataset (200K
users, 1M orders).

## Overview

This project implements five analytical reporting queries in two styles each
(Window Function and CTE), benchmarks their performance before and after indexing,
runs concurrent load tests with `pgbench`, demonstrates a recursive referral-chain
query that window functions structurally cannot solve, and compares a materialized
view against its live-query equivalent.

## Requirements

- Docker Desktop (includes `docker compose`)
- PostgreSQL client tools (`psql`) — optional, for connecting outside the container
- `pgbench` — included inside the `postgres:15` image; no separate install needed

## Project Structure

```
project/
├── docker-compose.yml           # Starts Postgres 15, auto-seeds on first boot
├── db/init/
│   ├── 01_schema.sql            # users + orders tables
│   └── 02_seed.sql              # 200,000 users, 1,000,000 power-law-skewed orders
├── queries/
│   ├── window_q1.sql / cte_q1.sql   # 7-day rolling revenue average
│   ├── window_q2.sql / cte_q2.sql   # Top 10 spenders per signup cohort
│   ├── window_q3.sql / cte_q3.sql   # First/last order per user
│   ├── window_q4.sql / cte_q4.sql   # Churn risk (30-day order comparison)
│   ├── window_q5.sql / cte_q5.sql   # Order's % share of lifetime spend
│   └── recursive_referrals.sql      # WITH RECURSIVE referral chain depth
├── indexes/
│   └── 03_indexes.sql           # Composite indexes applied post-baseline
├── mv/
│   └── daily_revenue_stats.sql  # Materialized view for Query 1
├── pgbench/
│   ├── bench_window_q1.sql / bench_cte_q1.sql
│   └── bench_window_q2.sql / bench_cte_q2.sql
├── benchmarks/
│   ├── index_impact_report.md          # Written analysis of index effects
│   └── window_qN_before.txt / _after.txt, cte_qN_before.txt / _after.txt
└── results/
    └── benchmarks.json          # Summarized performance metrics
```

## Setup

1. Clone or unzip this project.
2. From the project root, start the database:
   ```bash
   docker compose up -d
   ```
3. Wait for the healthcheck to pass (seeding 1.2M rows takes 1–2 minutes on first
   boot):
   ```bash
   docker compose ps
   ```
   Wait until STATUS shows `Up ... (healthy)`.
4. Verify the data loaded:
   ```bash
   docker compose exec postgres psql -U analytics -d analytics -c "SELECT count(*) FROM users;"
   docker compose exec postgres psql -U analytics -d analytics -c "SELECT count(*) FROM orders;"
   ```
   Expected: `200000` users, `1000000` orders.

Database credentials (local dev only): `analytics` / `analytics`, database
`analytics`, port `5432`.

## Running the Query Pairs

Each pair (window vs. CTE) returns identical results and can be run directly:

```bash
docker compose exec -T postgres psql -U analytics -d analytics -f - < queries/window_q1.sql
docker compose exec -T postgres psql -U analytics -d analytics -f - < queries/cte_q1.sql
```

Repeat for `q2` through `q5`, and `recursive_referrals.sql` for the recursive
referral-depth query.

## Benchmarking

### EXPLAIN ANALYZE (baseline vs post-index)

Each query file was prefixed with `EXPLAIN (ANALYZE, BUFFERS)` and run before and
after applying `indexes/03_indexes.sql`. Full plan output for all 10 query variants
is saved under `benchmarks/`.

To apply the indexes:
```bash
docker compose exec -T postgres psql -U analytics -d analytics -f - < indexes/03_indexes.sql
```

### Concurrent load test (pgbench)

Run from inside the container, 10 concurrent clients for 60 seconds:
```bash
docker cp pgbench/bench_window_q1.sql <container_name>:/tmp/bench_window_q1.sql
docker compose exec postgres pgbench -U analytics -d analytics -c 10 -j 4 -T 60 -f /tmp/bench_window_q1.sql -r
```
Repeat for `bench_cte_q1.sql`, `bench_window_q2.sql`, and `bench_cte_q2.sql`.

### Materialized view

```bash
docker compose exec -T postgres psql -U analytics -d analytics -f - < mv/daily_revenue_stats.sql
docker compose exec postgres psql -U analytics -d analytics -c "SELECT count(*) FROM pg_matviews WHERE matviewname = 'daily_revenue_stats';"
```

## Key Findings

| Query | Window (ms) | CTE (ms) | Faster |
|---|---|---|---|
| Q1 — Rolling revenue | 1607.6 | 2200.2 | Window |
| Q2 — Cohort ranks | 3244.1 | 19521.0 | Window (by a wide margin) |
| Q3 — First/last order | 5703.9 | 3150.5 | CTE |
| Q4 — Churn risk | 1296.8 | 595.5 | CTE |
| Q5 — Revenue share | 3563.5 | 4981.3 | Window |

- **Indexing benefit is column-order dependent, not implementation dependent.**
  `idx_orders_user_created (user_id, created_at)` gave Query 4 a genuine, verified
  speedup (`Index Only Scan` in both WF and CTE plans) because the query filters on
  `user_id`. Query 1 showed an apparent 7x speedup after indexing, but `EXPLAIN`
  revealed it was still running a `Parallel Seq Scan` — the real cause was OS/Postgres
  page caching from the prior run, not the index, since Q1 filters only on
  `created_at`, which isn't the index's leading column.
- **Under concurrent load (`pgbench`, 10 clients, 60s), window functions won
  decisively.** Query 2's CTE version — which uses a `LATERAL` join with a
  correlated subquery per row to compute rank — collapsed under concurrency
  (0.14 tps, ~73s average latency) compared to the window version's single-pass
  `RANK()` (1.15 tps, ~8.7s average latency).
- **Recursive referral chains cannot be expressed as a window function** because
  window functions operate over a fixed, pre-known partition/frame, while referral
  chains have a variable depth determined by the data itself (how many `referred_by`
  hops exist). `WITH RECURSIVE` solves this by re-executing its recursive term
  against the previous iteration's output until no more rows are produced — the
  only way to walk an unknown-depth chain in standard SQL.

Full before/after execution times, buffer statistics, and index-usage details are
in `benchmarks/index_impact_report.md` and `results/benchmarks.json`.

## Verification Checklist

- [x] `\dt`, `\d users`, `\d orders` match the specified schema
- [x] 200,000 users / 1,000,000 orders seeded
- [x] All 5 window/CTE query pairs return identical results
- [x] `recursive_referrals.sql` returns 100 rows with `user_id` + `chain_depth`
- [x] `daily_revenue_stats` materialized view registered in `pg_matviews`
- [x] `benchmarks/index_impact_report.md` documents before/after times and speedup
- [x] `results/benchmarks.json` populated with real measured values
- [x] `docker compose up -d` reaches `healthy` status from a clean volume within 5
      minutes

## Notes

- `db/init/` scripts run automatically only on first container boot against an
  empty volume. To reset and re-seed from scratch:
  ```bash
  docker compose down -v
  docker compose up -d
  ```
- Indexes and the materialized view are applied manually (not via `db/init/`) so
  that before/after comparisons are possible; re-run `indexes/03_indexes.sql` and
  `mv/daily_revenue_stats.sql` after any fresh restart if you want them live again.

## Author
Sunkara Sowmya