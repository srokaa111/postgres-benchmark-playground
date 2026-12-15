-- This script assumes fresh, empty tables with identity sequences starting at 1.
INSERT INTO shop.customers (name, email, country, created_at)
SELECT
    'Customer ' || i,
    'customer' || i || '@example.com',
    (ARRAY['HU', 'DE', 'AT', 'SK', 'PL'])[1 + (i % 5)],
    TIMESTAMPTZ '2022-01-01 00:00:00+00'
        + (i % 730) * INTERVAL '1 day'
FROM generate_series(1, 100000) AS g(i)
ORDER BY i;

-- The multiplier 7919 is coprime to 100000
-- This means each customer's orders are spread throughout the orders table instead of stored in adjacent rows.
-- Vary status across batches so each customer has multiple order statuses.
INSERT INTO shop.orders (customer_id, status, total_amount, created_at)
SELECT
    1 + ((i::BIGINT * 7919) % 100000)::INTEGER,
    CASE
        WHEN ((i - 1) / 100000 + i % 10) % 10 = 0 THEN 'cancelled'
        WHEN ((i - 1) / 100000 + i % 10) % 10 = 1 THEN 'pending'
        WHEN ((i - 1) / 100000 + i % 10) % 10 < 5 THEN 'paid'
        ELSE 'shipped'
    END,
    (100 + (i * 73 % 50000)) / 100.0,
    TIMESTAMPTZ '2024-01-01 00:00:00+00'
        + (i * 37 % 730) * INTERVAL '1 day'
        + (i * 97 % 86400) * INTERVAL '1 second'
FROM generate_series(1, 1000000) AS g(i)
ORDER BY i;

-- Give the query planner up-to-date statistics before any experiments.
ANALYZE shop.customers;
ANALYZE shop.orders;
