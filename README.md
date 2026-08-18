# CDC Chronic Disease Intelligence — PostgreSQL Analytics Pipeline

**Author:** Quinton Banks | [github.com/QBanks002](https://github.com/QBanks002) | [LinkedIn](https://linkedin.com/in/quinton-j-banks)  
**Stack:** PostgreSQL 18 · pgAdmin · SQL  
**Status:** Complete

---

## Overview

Which states carry the greatest chronic disease burden — and which are statistical outliers?

This project builds a normalized PostgreSQL database from 398,793 CDC Chronic Disease Indicator records and runs four analytical modules to identify trends, tier state risk levels, detect anomalies, and rank overall chronic disease burden across all 50 U.S. states.

**Dataset:** CDC U.S. Chronic Disease Indicators (CDI) — 19 disease categories, 56 locations, 2015–2023  
**Source:** [catalog.data.gov — U.S. Chronic Disease Indicators](https://catalog.data.gov/dataset/u-s-chronic-disease-indicators)

---

## Key Findings

- **West Virginia scores 1.000 across all 6 disease categories** in the composite burden index — the only state to rank highest simultaneously in diabetes, cardiovascular disease, COPD, asthma, mental health, and arthritis
- **The Appalachian/Deep South cluster dominates Critical tier** — WV, KY, AR, MS, AL, TN, LA appear repeatedly across every disease category
- **Mammography screening dropped 10–13%** across multiple states in 2022 — a measurable COVID-19 delayed care effect visible in the trend data
- **Alaska COPD smoking increased 10.6%** in 2023 — the most significant single-state worsening trend in the dataset, flagged as a High Outlier
- **West Virginia z-score of 3.27 on COPD** — more than 3 standard deviations above the national mean, the highest statistical anomaly in the dataset
- **South Carolina ranks Critical** on Diabetes (2nd nationally) and Cardiovascular Disease (5th nationally)
- **Utah is a Low Outlier on COPD smoking** (z=-2.12) but a Critical tier state on Mental Health — a distinct pattern not visible without multi-indicator analysis
- **Colorado and California rank Minimal** overall — the lowest chronic disease burden states in the composite index

---

## Database Schema

Normalized star schema — 4 tables, designed for analytical query performance.

```
                    ┌─────────────────────┐
                    │   dim_location      │
                    │   (56 rows)         │
                    │   location_id  PK   │
                    │   location_abbr     │
                    │   location_desc     │
                    └──────────┬──────────┘
                               │
┌─────────────────┐            │            ┌──────────────────────┐
│  dim_indicator  │            │            │  dim_stratification  │
│  (193 rows)     │            │            │  (26 rows)           │
│  indicator_id PK│─────┐ ┌───┘ ┌──────────│  strat_id  PK        │
│  topic          │     │ │     │           │  stratification_cat  │
│  indicator      │     ▼ ▼     ▼           │  stratification      │
│  data_value_unit│  ┌────────────────┐     └──────────────────────┘
│  data_value_type│  │chronic_disease │
└─────────────────┘  │     _facts     │
                     │ (398,793 rows) │
                     │  fact_id  PK   │
                     │  year_start    │
                     │  year_end      │
                     │  location_id FK│
                     │  indicator_id  │
                     │  strat_id   FK │
                     │  data_value    │
                     │  low_confidence│
                     │  high_confidence│
                     └────────────────┘
```

---

## SQL Scripts

Run in order. Each script includes inline `-- WHY:` comments explaining the analytical reasoning behind every design decision.

| Script | Description | Key SQL Concepts |
|--------|-------------|-----------------|
| `01_Create_Tables.sql` | Normalized schema — 4 tables with foreign keys and indexes | SERIAL, REFERENCES, CREATE INDEX |
| `02_Dimension_Tables.sql` | Staging table for bulk CSV load | TEXT staging, schema design |
| `03_Cleaning_Data.sql` | Data profiling, null analysis, header row removal | DISTINCT, regex filter, DELETE |
| `04_Trend_Analysis.sql` | Year-over-year change by state and indicator | LAG(), PARTITION BY, CTE chaining |
| `05_Risk_Tiering.sql` | State risk classification by disease burden | RANK(), NTILE(), CASE WHEN |
| `06_Anomaly_Detection.sql` | Z-score outlier flagging vs. national mean | STDDEV(), z-score calculation, 3-CTE pipeline |
| `07_Benchmarking.sql` | Composite burden index across all disease categories | PERCENT_RANK(), conditional pivot with MAX(CASE WHEN) |

---

## Analytical Modules

### Trend Analysis — `04_Trend_Analysis.sql`
Uses `LAG()` with `PARTITION BY location, indicator` to compute year-over-year change for every state/indicator combination. Flags changes as Significant Increase, Slight Increase, Stable, Slight Decrease, or Significant Decrease based on magnitude thresholds.

```sql
LAG(avg_value) OVER (
    PARTITION BY location_abbr, indicator
    ORDER BY year_start
) AS prior_year_value
```

### Risk Tiering — `05_Risk_Tiering.sql`
Uses `NTILE(5)` to divide states into 5 equal burden tiers (Critical → Minimal) and `RANK()` to assign exact position within each disease category. States are tiered independently per disease so a state can be Critical for diabetes and Minimal for asthma.

```sql
NTILE(5) OVER (PARTITION BY topic ORDER BY avg_prevalence DESC) AS burden_tier,
RANK()   OVER (PARTITION BY topic ORDER BY avg_prevalence DESC) AS burden_rank
```

### Anomaly Detection — `06_Anomaly_Detection.sql`
Calculates z-scores in pure SQL using `STDDEV()` and `AVG()` across all states per indicator. States with |z| ≥ 2 are flagged as High Outlier or Low Outlier — statistically significant deviations from the national mean.

```sql
ROUND(((s.state_avg - n.national_mean) / n.national_stddev)::NUMERIC, 2) AS z_score
```

### Composite Burden Index — `07_Benchmarking.sql`
Uses `PERCENT_RANK()` to score each state 0–1 within each disease category, then averages across all 6 diseases into one composite score. More robust than averaging raw percentages because it normalizes across different measurement scales.

```sql
PERCENT_RANK() OVER (PARTITION BY topic ORDER BY avg_prevalence) AS pct_rank
```

Pivots disease ranks into columns using `MAX(CASE WHEN)` — a standard SQL pivot technique.

---

## Top 10 States by Composite Burden Index

| State | Diabetes | Cardio | COPD | Asthma | Mental Health | Arthritis | **Index** | **Tier** |
|-------|----------|--------|------|--------|---------------|-----------|-----------|----------|
| WV | 1.000 | 1.000 | 1.000 | 1.000 | 1.000 | 1.000 | **1.000** | Critical |
| KY | 0.816 | 0.898 | 0.959 | 0.816 | 0.878 | 0.918 | **0.881** | Critical |
| TN | 0.939 | 0.837 | 0.980 | 0.714 | 0.918 | 0.898 | **0.881** | Critical |
| OH | 0.898 | 0.776 | 0.857 | 0.776 | 0.959 | 0.816 | **0.847** | Critical |
| OK | 0.735 | 0.816 | 0.898 | 0.857 | 0.898 | 0.857 | **0.844** | Critical |
| AR | 0.816 | 0.878 | 0.939 | 0.388 | 0.980 | 0.980 | **0.830** | Critical |
| IN | 0.816 | 0.796 | 0.918 | 0.694 | 0.939 | 0.796 | **0.827** | Critical |
| AL | 0.776 | 0.959 | 0.816 | 0.347 | 0.837 | 0.939 | **0.779** | High |
| LA | 0.878 | 0.939 | 0.796 | 0.306 | 0.857 | 0.878 | **0.776** | High |
| MS | 0.918 | 0.980 | 0.878 | 0.204 | 0.694 | 0.959 | **0.772** | High |

---

## Setup & Run

**1. Install PostgreSQL**
```
https://www.postgresql.org/download/
```

**2. Download the CDC dataset**
```
https://catalog.data.gov/dataset/u-s-chronic-disease-indicators
```
Download the CSV and save it to your project `data/` folder.

**3. Create the database in pgAdmin or psql**
```sql
CREATE DATABASE chronic_disease_intelligence;
```

**4. Run scripts in order**

Open each `.sql` file in pgAdmin Query Tool and execute in sequence 01 → 07.

For `02_Dimension_Tables.sql` — after running the CREATE TABLE statement, use pgAdmin's Import/Export tool to load the CSV:
- Right-click `staging_cdi` → Import/Export Data → Import
- Format: CSV | Header: ON | Encoding: UTF8

**5. Note on data loading**

The CDC dataset contains comma-formatted numbers (e.g. "2,259") — `03_Cleaning_Data.sql` handles this with `REPLACE()` before casting to NUMERIC. The raw CSV also occasionally loads a duplicate header row which the cleaning script detects and removes.

---

## Repository Structure

```
CDC-Chronic-Disease-Intelligence/
├── 01_Create_Tables.sql        # Normalized star schema
├── 02_Dimension_Tables.sql     # Staging table for bulk load
├── 03_Cleaning_Data.sql        # Data profiling and cleaning
├── 04_Trend_Analysis.sql       # YoY trends with LAG()
├── 05_Risk_Tiering.sql         # State risk tiers with RANK/NTILE
├── 06_Anomaly_Detection.sql    # Z-score outlier detection
├── 07_Benchmarking.sql         # Composite burden index
└── README.md
```

---

## Related Projects

- [SDOH Health Outcomes Dashboard](https://github.com/QBanks002/SDOH-Health-Outcomes) — Python + Tableau mapping social determinants against chronic disease outcomes
- [Geospatial Healthcare Access Map](https://github.com/QBanks002/Healthcare-Access-Map) — Care desert index across 3,132 U.S. counties
- [Hospital Readmission Risk Profiling](https://github.com/QBanks002/Hospital-Readmission-Risk-Profiling) — PostgreSQL CTE analysis on 25,000+ CMS hospital records
