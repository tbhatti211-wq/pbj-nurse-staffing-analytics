# Data Dictionary: PBJ Daily Nurse Staffing (Q2 2024)

These records are skilled nursing facilities (nursing homes), not hospitals. Source is the CMS Payroll-Based Journal (PBJ) program.

The grain is one row per facility per day. Every hours value is the facility's total for that role on that day, summed across all staff, not hours per person. For every role, the base column equals the employed (emp) plus contracted (ctr) columns.

## Facility and context

| Column | Data Type | Business Definition | Example | Data Quality Rule |
| --- | --- | --- | --- | --- |
| PROVNUM | String (text) | Unique CMS Certification Number for the facility | 15009 | Stored as text to preserve leading zeros. Forms the unique key with WorkDate. |
| PROVNAME | String | Facility name | BURNS NURSING HOME, INC. | No nulls (confirmed across full file). Names confirm these are nursing homes. |
| CITY | String | Facility city | RUSSELLVILLE | No nulls. |
| STATE | String (2) | Two-letter state abbreviation | AL | Must be a valid US state code. |
| COUNTY_NAME | String | County of the facility | Franklin | No nulls. |
| COUNTY_FIPS | Integer | Numeric county code | 59 | A code, not a measure. Do not sum or average. |
| CY_Qtr | String | Calendar year and quarter | 2024Q2 | Format YYYYQ#. Constant in this file. |
| WorkDate | Date | Date of the staffing record | 2024-04-01 (raw 20240401) | Arrives as integer YYYYMMDD. Convert to date. Must fall within the quarter, never future. |
| MDScensus | Integer | Residents present at the facility that day | 51 | Must be 0 or greater. Flag days where census is 0 but staffing hours are above 0. |

## Registered Nurse (RN) staffing

Split into three categories: Director of Nursing, administrative, and direct (bedside) care. Total RN hours is the sum of all three.

| Column | Data Type | Business Definition | Example | Data Quality Rule |
| --- | --- | --- | --- | --- |
| Hrs_RNDON | Decimal | RN Director of Nursing hours (total) | 10.77 | Equals emp + ctr within 0.01. Leadership role, not bedside care. |
| Hrs_RNDON_emp | Decimal | RN Director of Nursing hours, employed | 10.77 | 0 or greater. |
| Hrs_RNDON_ctr | Decimal | RN Director of Nursing hours, contracted | 0.00 | 0 or greater. |
| Hrs_RNadmin | Decimal | Administrative RN hours (total) | 10.40 | Equals emp + ctr within 0.01. Admin role, not bedside care. |
| Hrs_RNadmin_emp | Decimal | Administrative RN hours, employed | 10.40 | 0 or greater. |
| Hrs_RNadmin_ctr | Decimal | Administrative RN hours, contracted | 0.00 | 0 or greater. |
| Hrs_RN | Decimal | Direct-care (bedside) RN hours (total) | 55.70 | Equals emp + ctr within 0.01. Total RN = RNDON + RNadmin + RN, not this column alone. |
| Hrs_RN_emp | Decimal | Direct-care RN hours, employed | 55.70 | 0 or greater. |
| Hrs_RN_ctr | Decimal | Direct-care RN hours, contracted | 0.00 | 0 or greater. |

## Licensed Practical Nurse (LPN) staffing

Split into administrative and direct (bedside) care. Total LPN hours is the sum of both.

| Column | Data Type | Business Definition | Example | Data Quality Rule |
| --- | --- | --- | --- | --- |
| Hrs_LPNadmin | Decimal | Administrative LPN hours (total) | 0.00 | Equals emp + ctr within 0.01. Admin role. |
| Hrs_LPNadmin_emp | Decimal | Administrative LPN hours, employed | 0.00 | 0 or greater. |
| Hrs_LPNadmin_ctr | Decimal | Administrative LPN hours, contracted | 0.00 | 0 or greater. |
| Hrs_LPN | Decimal | Direct-care (bedside) LPN hours (total) | 25.50 | Equals emp + ctr within 0.01. Total LPN = LPNadmin + LPN. |
| Hrs_LPN_emp | Decimal | Direct-care LPN hours, employed | 25.50 | 0 or greater. |
| Hrs_LPN_ctr | Decimal | Direct-care LPN hours, contracted | 0.00 | 0 or greater. Held the 13,801.50 outlier at Marigold (Galesburg IL, 2024-05-25); that row was dropped in cleaning. |

## Certified Nursing Assistant (CNA) staffing

| Column | Data Type | Business Definition | Example | Data Quality Rule |
| --- | --- | --- | --- | --- |
| Hrs_CNA | Decimal | Certified Nursing Assistant hours (total) | 160.08 | Equals emp + ctr within 0.01. |
| Hrs_CNA_emp | Decimal | CNA hours, employed | 160.08 | 0 or greater. |
| Hrs_CNA_ctr | Decimal | CNA hours, contracted | 0.00 | 0 or greater. |

## Other staff

Nurse aides in training and medication aides. Often 0.

| Column | Data Type | Business Definition | Example | Data Quality Rule |
| --- | --- | --- | --- | --- |
| Hrs_NAtrn | Decimal | Nurse aide in training hours (total) | 0.00 | Equals emp + ctr within 0.01. Often 0. |
| Hrs_NAtrn_emp | Decimal | Aide-in-training hours, employed | 0.00 | 0 or greater. |
| Hrs_NAtrn_ctr | Decimal | Aide-in-training hours, contracted | 0.00 | 0 or greater. |
| Hrs_MedAide | Decimal | Medication aide hours (total) | 0.00 | Equals emp + ctr within 0.01. Often 0. |
| Hrs_MedAide_emp | Decimal | Medication aide hours, employed | 0.00 | 0 or greater. |
| Hrs_MedAide_ctr | Decimal | Medication aide hours, contracted | 0.00 | 0 or greater. |

## Derived columns (built in Phase 2)

Each derived column carries its formula so the calculation is traceable.

| Column | Formula | Purpose |
| --- | --- | --- |
| Total_RN_Hrs | Hrs_RNDON + Hrs_RNadmin + Hrs_RN | All RN hours, not just bedside |
| Total_LPN_Hrs | Hrs_LPNadmin + Hrs_LPN | All LPN hours |
| Direct_Care_Hrs | Hrs_RN + Hrs_LPN + Hrs_CNA | Bedside care only (feeds the nurse-to-patient ratio) |
| All_Nursing_Hrs | Total_RN_Hrs + Total_LPN_Hrs + Hrs_CNA | All nursing including admin and DON (context measure) |
| Nurse_to_Patient | Direct_Care_Hrs / MDScensus, NULL if census < 5 | Bedside nursing hours per resident per day |
| Contract_Ratio | (sum of all contract hours) / All_Nursing_Hrs | Reliance on agency (contract) staff |
| zero_census_flag | TRUE when MDScensus = 0 | Marks days with no residents (165 rows) |

## Exported extracts (Phase 3, feed Tableau)

Two pre-aggregated files power the dashboard. Tableau reads these, not the 1.3M raw rows. Each derived column lists its DuckDB derivation.

### facility_month_extract.csv

Grain: one row per facility per month (~43,692 rows).

| Column | Data Type | Business Definition | Derivation |
| --- | --- | --- | --- |
| PROVNUM | String | Facility CMS ID | Carried from source |
| PROVNAME | String | Facility name | Carried from source |
| STATE | String (2) | State abbreviation | Carried from source |
| CITY | String | Facility city | Carried from source |
| COUNTY_NAME | String | County | Carried from source |
| month | Date | First day of the month (Apr, May, Jun) | date_trunc('month', WorkDate) |
| avg_census | Decimal | Mean daily residents that month | AVG(MDScensus) |
| n_days | Integer | Days the facility reported that month | COUNT(*); below 28 indicates incomplete reporting |
| total_nurse_hrs | Decimal | All nursing hours (incl. admin and DON) | SUM(All_Nursing_Hrs) |
| direct_care_hrs | Decimal | Bedside hours (RN+LPN+CNA) | SUM(Direct_Care_Hrs) |
| nurse_to_patient | Decimal | Bedside hours per resident per day | SUM(Direct_Care_Hrs) / SUM(MDScensus), NULL when avg_census < 5 |
| contract_ratio | Decimal | Share of nursing hours from contract staff (0 to 1) | SUM(Hrs_RN_ctr + Hrs_LPN_ctr + Hrs_CNA_ctr) / SUM(All_Nursing_Hrs) |

### daily_trend_extract.csv

Grain: one row per day, national (~91 rows).

| Column | Data Type | Business Definition | Derivation |
| --- | --- | --- | --- |
| WorkDate | Date | Calendar day in Q2 2024 | Carried from source |
| avg_census | Decimal | Mean residents per facility that day | AVG(MDScensus), census >= 5 |
| nurse_to_patient | Decimal | National bedside hours per resident | SUM(Direct_Care_Hrs) / SUM(MDScensus) |
| total_nurse_hrs | Decimal | Total nursing hours system-wide that day | SUM(All_Nursing_Hrs) |

## Census floor on nurse-to-patient ratio

`nurse_to_patient` is set to NULL when census is below 5.

**Why:** at very low census the denominator collapses and the ratio explodes. A facility-month with avg census 0.03 produced a raw ratio of 217 hours per resident, which is meaningless. The floor removes these artifacts from the ratio while keeping the rows available for hours and census views. It extends the Phase 2 "blank if census 0" rule.

**Applied in:** the facility_month and daily_trend extracts, as `CASE WHEN census >= 5 THEN SUM(Direct_Care_Hrs) / SUM(MDScensus) ELSE NULL END`.

## Tableau calculated fields (live in the workbook, not the data)

These exist inside the Tableau workbook only. They are not columns in any CSV.

| Field | Formula | Purpose |
| --- | --- | --- |
| State Staffing Level | SUM([direct_care_hrs]) / SUM([avg_census] * [n_days]) | Correctly weighted state nurse-to-patient ratio. avg_census * n_days reconstructs total patient-days, avoiding an average-of-averages. |

## QA test cases

These are the checks that run against the fields above. Status reflects what has been verified.

| Test Case | Validation | Status |
| --- | --- | --- |
| Null check | No nulls in any column | Pass (0 nulls across 1.33M rows) |
| Uniqueness | PROVNUM + WorkDate appears only once | Pass |
| Date validity | WorkDate parses as a date and falls within 2024Q2 | Pass |
| Reconciliation | Each role: base = emp + ctr, within 0.01 tolerance | Pass (all 8 roles) |
| Census validity | MDScensus >= 0; flag census 0 with hours > 0 | Pass (165 zero-census rows flagged) |
| Staffing non-negative | All hours columns >= 0 | Pass |
| Plausibility | No hours column above a sane daily ceiling | 1 known fail dropped (Marigold, Hrs_LPN_ctr = 13,801.50) |
| Ratio floor | nurse_to_patient is NULL when census < 5 | Pass (max ratio 14.39 after floor, was 217) |

## Business glossary

### Patient Census
The number of residents receiving care at a facility on a given day. Source field: MDScensus. Owner: Nursing Operations. Rule: cannot be negative.

### Total Nurse Hours
All nursing hours worked at a facility on a given day. This is not a single column. It is the sum of every RN category (Director of Nursing, administrative, and bedside), both LPN categories, and CNA hours. In the extracts this is `All_Nursing_Hrs`. Reconciliation rule, applied per role:

```sql
ABS(Hrs_RN - (Hrs_RN_emp + Hrs_RN_ctr)) < 0.01
```

### Direct Care Hours
Bedside nursing hours only: RN + LPN + CNA, excluding Director of Nursing and administrative time. This is the numerator of the nurse-to-patient ratio, chosen over total hours so the ratio reflects hands-on care rather than leadership and paperwork.

### Nurse-to-Patient Ratio
Direct care hours per resident per day. Higher means more hands-on nursing time per resident. Set to NULL below a census of 5 (see census floor above). When rolling up to any grain, sum the parts and divide once: SUM(Direct_Care_Hrs) / SUM(MDScensus). Never average per-row ratios.

### Contract Ratio
The share of nursing labor supplied by contract (agency) staff rather than employed staff, from 0 to 1. Higher values indicate greater reliance on temporary staffing.