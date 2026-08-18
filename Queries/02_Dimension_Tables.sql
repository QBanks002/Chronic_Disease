-- ─────────────────────────────────────────────────────────────
-- CDC CHRONIC DISEASE INTELLIGENCE
-- Dimension Tables
-- Author: Quinton Banks | github.com/QBanks002
-- ─────────────────────────────────────────────────────────────
-- WHY: We load the raw CSV into a staging table first
-- with ALL columns as TEXT. This avoids type errors during load.
-- Then we transform and insert into our normalized tables cleanly.

CREATE TABLE staging_cdi (
    yearstart                   TEXT,
    yearend                     TEXT,
    locationabbr                TEXT,
    locationdesc                TEXT,
    datasource                  TEXT,
    topic                       TEXT,
    question                    TEXT,
    response                    TEXT,
    datavalueunit               TEXT,
    datavaluetype               TEXT,
    datavalue                   TEXT,
    datavaluealt                TEXT,
    datavaluefootnotesymbol     TEXT,
    datavaluefootnote           TEXT,
    lowconfidencelimit          TEXT,
    highconfidencelimit         TEXT,
    stratificationcategory1     TEXT,
    stratification1             TEXT,
    stratificationcategory2     TEXT,
    stratification2             TEXT,
    stratificationcategory3     TEXT,
    stratification3             TEXT,
    geolocation                 TEXT,
    locationid                  TEXT,
    topicid                     TEXT,
    questionid                  TEXT,
    responseid                  TEXT,
    datavaluetypeid             TEXT,
    stratificationcategoryid1   TEXT,
    stratificationid1           TEXT,
    stratificationcategoryid2   TEXT,
    stratificationid2           TEXT,
    stratificationcategoryid3   TEXT,
    stratificationid3           TEXT
);