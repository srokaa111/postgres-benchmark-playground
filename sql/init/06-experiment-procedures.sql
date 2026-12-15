-- Experiment 1: Compare a customer lookup without and with a B-tree index.
-- The procedure owns only idx_orders_customer_id; do not add other indexes
-- supporting this query or run competing experiments at the same time.
CREATE OR REPLACE PROCEDURE benchmark.experiment_basic_index(
    p_repetitions INTEGER DEFAULT 5
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_run_id BIGINT;
    v_query CONSTANT TEXT :=
        'SELECT * FROM shop.orders WHERE customer_id = 42000';
BEGIN
    IF p_repetitions IS NULL OR p_repetitions < 1 THEN
        RAISE EXCEPTION 'Repetitions must be a positive integer';
    END IF;

    -- Restore the baseline before every run.
    DROP INDEX IF EXISTS shop.idx_orders_customer_id;

    INSERT INTO benchmark.runs (experiment_name, query_text, repetitions)
    VALUES ('basic_index', v_query, p_repetitions)
    RETURNING id INTO v_run_id;

    RAISE NOTICE 'Run %: measuring without index', v_run_id;
    PERFORM benchmark.record_measurements(
        v_run_id, 'without_index', v_query, p_repetitions
    );

    -- B-tree is PostgreSQL's default index type.
    CREATE INDEX idx_orders_customer_id ON shop.orders (customer_id);

    RAISE NOTICE 'Run %: measuring with index', v_run_id;
    PERFORM benchmark.record_measurements(
        v_run_id, 'with_index', v_query, p_repetitions
    );

    -- Leave the database in its baseline state for the next experiment.
    DROP INDEX shop.idx_orders_customer_id;

    RAISE NOTICE 'Run % complete. See benchmark.summary for results.', v_run_id;
END;
$$;
