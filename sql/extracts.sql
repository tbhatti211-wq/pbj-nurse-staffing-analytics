-- =====================================================================
-- Phase 3 — Tableau Extracts
-- Builds 2 pre-aggregated tables from `staffing` and exports to data/.
-- Run after the table is loaded (see scripts/03_load_duckdb.py).
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. FACILITY-MONTH extract (43,692 rows) — main dashboard file
-- ---------------------------------------------------------------------
CREATE OR REPLACE TABLE facility_month AS
SELECT
    PROVNUM, PROVNAME, STATE, CITY, COUNTY_NAME,
    date_trunc('month', WorkDate)            AS month,
    AVG(MDScensus)                           AS avg_census,
    COUNT(*)                                 AS n_days,
    SUM(All_Nursing_Hrs)                     AS total_nurse_hrs,
    SUM(Direct_Care_Hrs)                     AS direct_care_hrs,

    -- Census floor: NULL the ratio when avg census < 5. At near-zero
    -- census the denominator collapses and the ratio explodes (raw max
    -- hit 217 hrs/patient at census 0.03). Not corrupt data, just
    -- analytically meaningless. NULLIF only guards census = 0, not ≈ 0.
    CASE WHEN AVG(MDScensus) >= 5
         THEN SUM(Direct_Care_Hrs) / SUM(MDScensus)
         ELSE NULL END                       AS nurse_to_patient,

    SUM(Hrs_RN_ctr + Hrs_LPN_ctr + Hrs_CNA_ctr)
        / NULLIF(SUM(All_Nursing_Hrs), 0)    AS contract_ratio
FROM staffing
GROUP BY PROVNUM, PROVNAME, STATE, CITY, COUNTY_NAME,
         date_trunc('month', WorkDate);

COPY facility_month
TO '../data/facility_month_extract.csv' (HEADER, DELIMITER ',');


-- ---------------------------------------------------------------------
-- 2. FACILITY-DAY extract (1,325,323 rows) — daily trend file
-- ---------------------------------------------------------------------
CREATE OR REPLACE TABLE facility_day AS
SELECT
    PROVNUM, PROVNAME, STATE, CITY, COUNTY_NAME,
    WorkDate,
    MDScensus            AS census,
    All_Nursing_Hrs      AS total_nurse_hrs,
    Direct_Care_Hrs      AS direct_care_hrs,

    -- Same census floor as monthly, applied at day grain.
    CASE WHEN MDScensus >= 5
         THEN Direct_Care_Hrs / MDScensus
         ELSE NULL END   AS nurse_to_patient,

    Contract_Ratio       AS contract_ratio
FROM staffing;

COPY facility_day
TO '../data/facility_day_extract.csv' (HEADER, DELIMITER ',');