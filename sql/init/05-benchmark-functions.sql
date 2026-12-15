-- Return the full execution plan in a machine-readable format.
-- EXPLAIN ANALYZE actually executes the supplied statement. This helper is
-- for trusted, predefined local experiments, not arbitrary public API input.
CREATE OR REPLACE FUNCTION benchmark.explain_query(p_query TEXT)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_plan JSONB;
BEGIN
    EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ' || p_query
        INTO v_plan;

    RETURN v_plan;
END;
$$;

-- Reusable measurement logic for future experiments.
CREATE OR REPLACE FUNCTION benchmark.record_measurements(
    p_run_id BIGINT,
    p_scenario TEXT,
    p_query TEXT,
    p_repetitions INTEGER
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_plan JSONB;
    v_sample INTEGER;
BEGIN
    -- One unrecorded warm-up per scenario. This is not a cold-cache test.
    PERFORM benchmark.explain_query(p_query);

    FOR v_sample IN 1..p_repetitions LOOP
        v_plan := benchmark.explain_query(p_query);

        INSERT INTO benchmark.results (
            run_id,
            scenario,
            sample_number,
            execution_time_ms,
            query_plan
        )
        VALUES (
            p_run_id,
            p_scenario,
            v_sample,
            (v_plan -> 0 ->> 'Execution Time')::DOUBLE PRECISION,
            v_plan
        );
    END LOOP;
END;
$$;
