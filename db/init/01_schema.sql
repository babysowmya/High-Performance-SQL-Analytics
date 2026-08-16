CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE users (
    user_id       INT PRIMARY KEY,
    email         VARCHAR UNIQUE NOT NULL,
    cohort_month  DATE NOT NULL,
    referred_by   INT REFERENCES users(user_id)
);

CREATE TABLE orders (
    order_id    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     INT NOT NULL REFERENCES users(user_id),
    product_id  INT NOT NULL,
    amount      NUMERIC NOT NULL CHECK (amount > 0),
    status      VARCHAR NOT NULL,
    created_at  TIMESTAMPTZ DEFAULT NOW(),
    updated_at  TIMESTAMPTZ DEFAULT NOW()
);
