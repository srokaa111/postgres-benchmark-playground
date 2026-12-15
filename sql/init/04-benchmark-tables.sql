-- One row per experiment invocation, with many measurements per run.
CREATE TABLE benchmark.runs (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    experiment_name TEXT NOT NULL,
    query_text TEXT NOT NULL,
    repetitions INTEGER NOT NULL CHECK (repetitions > 0),
    started_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE benchmark.results (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES benchmark.runs(id) ON DELETE CASCADE,
    scenario TEXT NOT NULL,
    sample_number INTEGER NOT NULL CHECK (sample_number > 0),
    execution_time_ms DOUBLE PRECISION NOT NULL CHECK (execution_time_ms >= 0),
    query_plan JSONB NOT NULL,
    executed_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (run_id, scenario, sample_number)
);

-- Summarize repeated measurements while keeping the raw plans available.
-- Median is less sensitive to unusually slow individual samples than mean.
CREATE VIEW benchmark.summary AS
SELECT
    r.run_id,
    b.experiment_name,
    r.scenario,
    COUNT(*) AS samples,
    ROUND(MIN(r.execution_time_ms)::NUMERIC, 3) AS min_ms,
    ROUND(AVG(r.execution_time_ms)::NUMERIC, 3) AS mean_ms,
    ROUND((percentile_cont(0.5) WITHIN GROUP (
        ORDER BY r.execution_time_ms
    ))::NUMERIC, 3) AS median_ms,
    ROUND(MAX(r.execution_time_ms)::NUMERIC, 3) AS max_ms
FROM benchmark.results AS r
JOIN benchmark.runs AS b ON b.id = r.run_id
GROUP BY r.run_id, b.experiment_name, r.scenario;
