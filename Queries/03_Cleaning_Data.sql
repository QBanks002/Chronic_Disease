-- ─────────────────────────────────────────────────────────────
-- CDC CHRONIC DISEASE INTELLIGENCE
-- Data Cleaning
-- Author: Quinton Banks | github.com/QBanks002
-- ─────────────────────────────────────────────────────────────

-- WHY: Before transforming data, always inspect it first.
-- This catches encoding issues, null patterns, and unexpected values
-- before they cause problems downstream.

-- 1. See the first 5 rows
SELECT * FROM staging_cdi LIMIT 5;

-- 2. Check which disease topics are in the dataset
SELECT DISTINCT topic, COUNT(*) as row_count
FROM staging_cdi
GROUP BY topic
ORDER BY row_count DESC;

-- 3. Year range
-- Cast to integer to get real min/max
SELECT 
    MIN(yearstart::INT) as earliest_year,
    MAX(yearend::INT) as latest_year
FROM staging_cdi
WHERE yearstart ~ '^\d+$';  -- only rows where yearstart is actually a number

-- Distinct states (excluding header row)
SELECT COUNT(DISTINCT locationabbr) as state_count
FROM staging_cdi
WHERE locationabbr != 'LocationAbbr';

-- Null rate (excluding header row)
SELECT 
    COUNT(*) - 1 as total_rows,
    COUNT(datavalue) as rows_with_value,
    ROUND(100.0 * (COUNT(*) - COUNT(datavalue)) / COUNT(*), 1) as pct_null
FROM staging_cdi
WHERE yearstart != 'YearStart';

-- Remove the duplicate header row
DELETE FROM staging_cdi 
WHERE yearstart = 'YearStart';

-- Confirm it's gone
SELECT COUNT(*) FROM staging_cdi;

-- 4. Distinct states
SELECT COUNT(DISTINCT locationabbr) as state_count
FROM staging_cdi;

-- 5. Null rate on data value
SELECT 
    COUNT(*) as total_rows,
    COUNT(datavalue) as rows_with_value,
    COUNT(*) - COUNT(datavalue) as null_values,
    ROUND(100.0 * (COUNT(*) - COUNT(datavalue)) / COUNT(*), 1) as pct_null
FROM staging_cdi;