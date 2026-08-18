-- ─────────────────────────────────────────────────────────────
-- 04_TREND_ANALYSIS.SQL
-- Year-over-year change, rolling averages, growth rates
-- Author: Quinton Banks | github.com/QBanks002
-- ─────────────────────────────────────────────────────────────

-- PART A: Year-over-year change by state and indicator
-- WHY: LAG() looks back one row to get the prior year value.
-- We partition by location and indicator so LAG stays within
-- the same state/indicator combination, not across rows globally.
-- PART B: Meaningful health outcome trends
-- Filter to key chronic disease prevalence indicators only

WITH yearly_values AS (
    SELECT
        f.year_start,
        l.location_abbr,
        l.location_desc,
        i.topic,
        i.indicator,
        AVG(f.data_value) AS avg_value
    FROM chronic_disease_facts f
    JOIN dim_location l        ON f.location_id  = l.location_id
    JOIN dim_indicator i       ON f.indicator_id = i.indicator_id
    JOIN dim_stratification st ON f.strat_id     = st.strat_id
    WHERE st.stratification = 'Overall'
      AND f.data_value IS NOT NULL
      AND i.data_value_unit = '%'
      AND i.topic IN (
          'Diabetes', 'Cardiovascular Disease',
          'Chronic Obstructive Pulmonary Disease',
          'Asthma', 'Mental Health', 'Cancer', 'Arthritis'
      )
      AND i.data_value_type = 'Crude Prevalence'
      AND l.location_abbr NOT IN ('US', 'PR', 'GU', 'VI')
    GROUP BY f.year_start, l.location_abbr, l.location_desc,
             i.topic, i.indicator
),
yoy AS (
    SELECT
        year_start,
        location_abbr,
        location_desc,
        topic,
        indicator,
        avg_value,
        LAG(avg_value) OVER (
            PARTITION BY location_abbr, indicator
            ORDER BY year_start
        ) AS prior_year_value,
        avg_value - LAG(avg_value) OVER (
            PARTITION BY location_abbr, indicator
            ORDER BY year_start
        ) AS yoy_change
    FROM yearly_values
)
SELECT
    year_start,
    location_abbr,
    location_desc,
    topic,
    indicator,
    ROUND(avg_value::NUMERIC, 2)        AS current_pct,
    ROUND(prior_year_value::NUMERIC, 2) AS prior_year_pct,
    ROUND(yoy_change::NUMERIC, 2)       AS yoy_change,
    CASE
        WHEN yoy_change > 1  THEN 'Significant Increase'
        WHEN yoy_change > 0  THEN 'Slight Increase'
        WHEN yoy_change < -1 THEN 'Significant Decrease'
        WHEN yoy_change < 0  THEN 'Slight Decrease'
        ELSE 'Stable'
    END AS trend_direction
FROM yoy
WHERE yoy_change IS NOT NULL
ORDER BY ABS(yoy_change) DESC
LIMIT 20;