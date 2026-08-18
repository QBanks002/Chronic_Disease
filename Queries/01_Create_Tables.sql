SELECT current_database();

-- ─────────────────────────────────────────────────────────────
-- CDC CHRONIC DISEASE INTELLIGENCE
-- Schema Setup
-- Author: Quinton Banks | github.com/QBanks002
-- ─────────────────────────────────────────────────────────────

-- Location dimension — one row per state/territory
CREATE TABLE dim_location (
    location_id     SERIAL PRIMARY KEY,
    location_abbr   VARCHAR(10)  NOT NULL UNIQUE,
    location_desc   VARCHAR(100) NOT NULL
);

-- Indicator dimension — one row per disease indicator
CREATE TABLE dim_indicator (
    indicator_id    SERIAL PRIMARY KEY,
    topic           VARCHAR(100) NOT NULL,  -- disease category (Diabetes, Cancer, etc.)
    indicator       VARCHAR(255) NOT NULL,  -- specific measure
    data_value_unit VARCHAR(50),            -- %, rate per 100k, etc.
    data_value_type VARCHAR(100)            -- crude rate, age-adjusted, etc.
);

-- Stratification dimension — one row per demographic group
CREATE TABLE dim_stratification (
    strat_id            SERIAL PRIMARY KEY,
    stratification_cat  VARCHAR(100),   -- Overall, Race/Ethnicity, Gender, etc.
    stratification      VARCHAR(100)    -- Overall, Hispanic, Male, Female, etc.
);

-- Fact table — one row per measurement
CREATE TABLE chronic_disease_facts (
    fact_id         BIGSERIAL PRIMARY KEY,
    year_start      INT             NOT NULL,
    year_end        INT             NOT NULL,
    location_id     INT             REFERENCES dim_location(location_id),
    indicator_id    INT             REFERENCES dim_indicator(indicator_id),
    strat_id        INT             REFERENCES dim_stratification(strat_id),
    data_value      NUMERIC(12, 4),
    low_confidence  NUMERIC(12, 4),
    high_confidence NUMERIC(12, 4),
    sample_size     INT,
    geo_location    TEXT
);

-- Indexes — speeds up the queries we'll run most often
CREATE INDEX idx_facts_year     ON chronic_disease_facts(year_start);
CREATE INDEX idx_facts_location ON chronic_disease_facts(location_id);
CREATE INDEX idx_facts_indicator ON chronic_disease_facts(indicator_id);
CREATE INDEX idx_facts_strat    ON chronic_disease_facts(strat_id);