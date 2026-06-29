-- =====================================================================
-- Phase 3 — Key Metrics (Section 5)
-- 5 validated metrics on PBJ Q2 2024 nurse staffing (skilled nursing).
-- Source table: staffing (1,325,323 facility-day rows).
--
-- Ratio rule used throughout: to aggregate a ratio, SUM the parts and
-- divide once at the target grain. Never AVG per-row ratios (that
-- weights a 10-bed and a 200-bed facility equally).
-- =====================================================================


-- 1. Nurse-to-Patient Ratio (by state) — answers Q3, Q4
--    Direct care hrs (RN+LPN+CNA bedside) per patient per day.
--    MDScensus > 0 drops the 165 zero-census days from the denominator.
SELECT
    STATE,
    SUM(Direct_Care_Hrs) / SUM(MDScensus)  AS nurse_to_patient,
    SUM(MDScensus)                         AS total_census_days,
    COUNT(DISTINCT PROVNUM)                AS n_facilities
FROM staffing
WHERE MDScensus > 0
GROUP BY STATE
ORDER BY nurse_to_patient DESC;


-- 2. Total Nurse Hours (by facility / month) — answers Q2
--    date_trunc collapses each date to the 1st of its month (Apr/May/Jun).
--    All_Nursing_Hrs includes admin/DON; direct_care_hrs kept alongside.
SELECT
    PROVNUM,
    PROVNAME,
    STATE,
    date_trunc('month', WorkDate)  AS month,
    SUM(All_Nursing_Hrs)           AS total_nurse_hrs,
    SUM(Direct_Care_Hrs)           AS direct_care_hrs,
    AVG(MDScensus)                 AS avg_census,
    COUNT(*)                       AS n_days
FROM staffing
GROUP BY PROVNUM, PROVNAME, STATE, date_trunc('month', WorkDate)
ORDER BY total_nurse_hrs DESC
LIMIT 10;


-- 3. Contract vs Permanent Ratio (by facility) — answers Q5
--    Share of nursing labor from contract staff.
--    HAVING contract_ratio > 0.5 deliberately filters to heavy-contract
--    facilities only (the insight lens). Drop the HAVING for the full list.
SELECT
    STATE,
    PROVNUM,
    PROVNAME,
    SUM(Hrs_RN_ctr + Hrs_LPN_ctr + Hrs_CNA_ctr)
        / NULLIF(SUM(All_Nursing_Hrs), 0)   AS contract_ratio,
    SUM(All_Nursing_Hrs)                    AS total_nurse_hrs
FROM staffing
GROUP BY STATE, PROVNUM, PROVNAME
HAVING contract_ratio > 0.5
ORDER BY contract_ratio DESC;


-- 4. Average Patient Census (by state)
--    MDScensus > 0 keeps zero-census days out of the average.
SELECT
    STATE,
    AVG(MDScensus)           AS avg_census,
    COUNT(DISTINCT PROVNUM)  AS n_facilities
FROM staffing
WHERE MDScensus > 0
GROUP BY STATE
ORDER BY avg_census DESC;


-- 5. Top 10 Facilities by Total Staffing Hours — answers Q2
--    Grouped across the whole quarter (no month split), so n_days ~90.
SELECT
    PROVNUM,
    PROVNAME,
    STATE,
    SUM(All_Nursing_Hrs)  AS total_nurse_hrs,
    AVG(MDScensus)        AS avg_census,
    COUNT(*)              AS n_days
FROM staffing
GROUP BY PROVNUM, PROVNAME, STATE
ORDER BY total_nurse_hrs DESC
LIMIT 10;