-- ─────────────────────────────────────────────────────────────
-- 06_ANOMALY_DETECTION.SQL
-- Z-score based outlier flagging
-- Author: Quinton Banks | github.com/QBanks002
-- ─────────────────────────────────────────────────────────────

-- WHY: A z-score measures how many standard deviations a value
-- is from the national mean. Z > 2 means statistically unusual.
-- This is how analysts flag anomalies in investigative contexts --
-- not just "high" but "unusually high relative to peers."
-- We calculate mean and stddev across all states per indicator,
-- then score each state against that national baseline.

WITH national_stats AS (
    SELECT
        i.topic,
        i.indicator,
        ROUND(AVG(f.data_value)::NUMERIC, 2)    AS national_mean,
        ROUND(STDDEV(f.data_value)::NUMERIC, 2) AS national_stddev
    FROM chronic_disease_facts f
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
    GROUP BY i.topic, i.indicator
),
state_avg AS (
    SELECT
        l.location_abbr,
        l.location_desc,
        i.topic,
        i.indicator,
        ROUND(AVG(f.data_value)::NUMERIC, 2) AS state_avg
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
      AND l.location_abbr NOT IN ('US', 'PR', 'GU', 'VI')
    GROUP BY l.location_abbr, l.location_desc, i.topic, i.indicator
),
z_scores AS (
    SELECT
        s.location_abbr,
        s.location_desc,
        s.topic,
        s.indicator,
        s.state_avg,
        n.national_mean,
        n.national_stddev,
        CASE
            WHEN n.national_stddev = 0 THEN 0
            ELSE ROUND(((s.state_avg - n.national_mean)
                 / n.national_stddev)::NUMERIC, 2)
        END AS z_score
    FROM state_avg s
    JOIN national_stats n
        ON s.topic = n.topic
        AND s.indicator = n.indicator
)
SELECT
    location_abbr,
    location_desc,
    topic,
    indicator,
    state_avg,
    national_mean,
    z_score,
    CASE
        WHEN z_score >= 2  THEN 'High Outlier'
        WHEN z_score <= -2 THEN 'Low Outlier'
        WHEN z_score >= 1  THEN 'Above Average'
        WHEN z_score <= -1 THEN 'Below Average'
        ELSE 'Normal Range'
    END AS anomaly_flag
FROM z_scores
WHERE ABS(z_score) >= 2
ORDER BY ABS(z_score) DESC
LIMIT 25;