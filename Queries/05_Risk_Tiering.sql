-- ─────────────────────────────────────────────────────────────
-- 05_RISK_TIERING.SQL
-- State risk classification by chronic disease burden
-- Author: Quinton Banks | github.com/QBanks002
-- ─────────────────────────────────────────────────────────────

-- WHY: NTILE(5) divides states into 5 equal buckets ranked by
-- average disease prevalence. Bucket 5 = highest burden states.
-- RANK() gives each state an exact position within each disease.
-- This is how public health agencies actually tier risk —
-- not by absolute numbers but by relative standing.

WITH state_burden AS (
    SELECT
        l.location_abbr,
        l.location_desc,
        i.topic,
        ROUND(AVG(f.data_value)::NUMERIC, 2) AS avg_prevalence
    FROM chronic_disease_facts f
    JOIN dim_location l        ON f.location_id  = l.location_id
    JOIN dim_indicator i       ON f.indicator_id = i.indicator_id
    JOIN dim_stratification st ON f.strat_id     = st.strat_id
    WHERE st.stratification    = 'Overall'
      AND f.data_value         IS NOT NULL
      AND i.data_value_unit    = '%'
      AND i.data_value_type    = 'Crude Prevalence'
      AND i.topic IN (
          'Diabetes', 'Cardiovascular Disease',
          'Chronic Obstructive Pulmonary Disease',
          'Asthma', 'Mental Health', 'Arthritis'
      )
      AND l.location_abbr NOT IN ('US', 'PR', 'GU', 'VI', 'DC')
      AND f.year_start >= 2019
    GROUP BY l.location_abbr, l.location_desc, i.topic
),
ranked AS (
    SELECT
        location_abbr,
        location_desc,
        topic,
        avg_prevalence,
        RANK() OVER (
            PARTITION BY topic
            ORDER BY avg_prevalence DESC
        ) AS burden_rank,
        NTILE(5) OVER (
            PARTITION BY topic
            ORDER BY avg_prevalence DESC
        ) AS burden_tier
    FROM state_burden
)
SELECT
    location_abbr,
    location_desc,
    topic,
    avg_prevalence,
    burden_rank,
    CASE burden_tier
        WHEN 1 THEN 'Critical'
        WHEN 2 THEN 'High'
        WHEN 3 THEN 'Moderate'
        WHEN 4 THEN 'Low'
        WHEN 5 THEN 'Minimal'
    END AS risk_tier
FROM ranked
WHERE burden_tier = 1  -- show only Critical tier states
ORDER BY topic, burden_rank;