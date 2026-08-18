-- ─────────────────────────────────────────────────────────────
-- 07_BENCHMARKING.SQL
-- Cross-indicator benchmarking + composite burden index
-- Author: Quinton Banks | github.com/QBanks002
-- ─────────────────────────────────────────────────────────────

-- WHY: A composite index summarizes multiple indicators into
-- one score per state — making it easy to rank and compare
-- overall chronic disease burden across all conditions at once.
-- We use PERCENT_RANK() which scores each state 0-1 within
-- each disease, then average those ranks into one final score.
-- This is more robust than averaging raw percentages because
-- it accounts for different scales across indicators.

WITH state_topic_avg AS (
    SELECT
        l.location_abbr,
        l.location_desc,
        i.topic,
        ROUND(AVG(f.data_value)::NUMERIC, 2) AS avg_prevalence
    FROM chronic_disease_facts f
    JOIN dim_location l        ON f.location_id  = l.location_id
    JOIN dim_indicator i       ON f.indicator_id = i.indicator_id
    JOIN dim_stratification st ON f.strat_id     = st.strat_id
    WHERE st.stratification  = 'Overall'
      AND f.data_value       IS NOT NULL
      AND i.data_value_unit  = '%'
      AND i.data_value_type  = 'Crude Prevalence'
      AND i.topic IN (
          'Diabetes', 'Cardiovascular Disease',
          'Chronic Obstructive Pulmonary Disease',
          'Asthma', 'Mental Health', 'Arthritis'
      )
      AND l.location_abbr NOT IN ('US', 'PR', 'GU', 'VI', 'DC')
      AND f.year_start >= 2019
    GROUP BY l.location_abbr, l.location_desc, i.topic
),
percentile_ranks AS (
    -- PERCENT_RANK scores each state 0-1 within each disease
    -- 1.0 = highest burden, 0.0 = lowest burden
    SELECT
        location_abbr,
        location_desc,
        topic,
        avg_prevalence,
        ROUND(PERCENT_RANK() OVER (
            PARTITION BY topic
            ORDER BY avg_prevalence
        )::NUMERIC, 4) AS pct_rank
    FROM state_topic_avg
),
composite AS (
    SELECT
        location_abbr,
        location_desc,
        -- Individual disease ranks
        ROUND(MAX(CASE WHEN topic = 'Diabetes'
            THEN pct_rank END)::NUMERIC, 3)
            AS diabetes_rank,
        ROUND(MAX(CASE WHEN topic = 'Cardiovascular Disease'
            THEN pct_rank END)::NUMERIC, 3)
            AS cardio_rank,
        ROUND(MAX(CASE WHEN topic = 'Chronic Obstructive Pulmonary Disease'
            THEN pct_rank END)::NUMERIC, 3)
            AS copd_rank,
        ROUND(MAX(CASE WHEN topic = 'Asthma'
            THEN pct_rank END)::NUMERIC, 3)
            AS asthma_rank,
        ROUND(MAX(CASE WHEN topic = 'Mental Health'
            THEN pct_rank END)::NUMERIC, 3)
            AS mental_health_rank,
        ROUND(MAX(CASE WHEN topic = 'Arthritis'
            THEN pct_rank END)::NUMERIC, 3)
            AS arthritis_rank,
        -- Composite score = average of all disease ranks
        ROUND(AVG(pct_rank)::NUMERIC, 3) AS composite_burden_index
    FROM percentile_ranks
    GROUP BY location_abbr, location_desc
)
SELECT
    location_abbr,
    location_desc,
    diabetes_rank,
    cardio_rank,
    copd_rank,
    asthma_rank,
    mental_health_rank,
    arthritis_rank,
    composite_burden_index,
    CASE
        WHEN composite_burden_index >= 0.80 THEN 'Critical'
        WHEN composite_burden_index >= 0.60 THEN 'High'
        WHEN composite_burden_index >= 0.40 THEN 'Moderate'
        WHEN composite_burden_index >= 0.20 THEN 'Low'
        ELSE 'Minimal'
    END AS burden_tier
FROM composite
ORDER BY composite_burden_index DESC;