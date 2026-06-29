# 🏥 CMS PBJ Nurse Staffing Analytics (Q2 2024)
> **An end-to-end analytics project** turning 1.3M daily nurse-staffing records into an interactive dashboard — from Python cleaning through a DuckDB SQL metrics layer to a published Tableau dashboard.

[![Python](https://img.shields.io/badge/Python-3.10+-blue?logo=python)](https://python.org)
[![DuckDB](https://img.shields.io/badge/DuckDB-SQL%20Layer-FFF000?logo=duckdb&logoColor=black)](https://duckdb.org)
[![Tableau](https://img.shields.io/badge/Tableau-Public-E97627?logo=tableau&logoColor=white)](https://public.tableau.com)
[![Status](https://img.shields.io/badge/Status-Complete-brightgreen)]()

---

## 🧭 Project Overview

CMS publishes daily staffing hours for every Medicare- and Medicaid-certified nursing facility through the Payroll-Based Journal (PBJ) program. This project analyzes the Q2 2024 file (April through June) to understand how nurse availability, workload, and patient volume shape staffing coverage across U.S. skilled nursing facilities.

The pipeline takes 1.3M raw daily records through cleaning, a DuckDB SQL metrics layer, and pre-aggregated extracts that power a five-view Tableau dashboard.

**Key questions this project answers:**
- How do nurse staffing levels relate to patient census?
- Which facilities carry the highest total staffing hours?
- What are the average staffing levels by state?
- Which states have the lowest nurse-to-patient coverage?
- Are certain states relying more heavily on contract nurses?

**🔗 [View the live dashboard on Tableau Public](https://public.tableau.com/app/profile/talib.hussain5575/viz/E2EPBJNursing/Dashboard1)**

---

## 🗂️ Project Structure

```
pbj-nurse-staffing-analytics/
│
├── data/
│   ├── nursing_staffing_data.csv             # raw PBJ Q2 2024 file
│   ├── nursing_staffing_data_cleaned.csv     # cleaned input (1,325,323 rows)
│   ├── facility_month_extract.csv            # facility-by-month rollup (~43,692 rows)
│   ├── facility_day_extract.csv              # facility-by-day grain (1.3M rows)
│   └── daily_trend_extract.csv               # national daily trend (~91 rows)
│
├── notebook/
│   └── analysis.ipynb                        # EDA, cleaning, DuckDB load + harness
│
├── sql/
│   ├── metrics.sql                           # the 5 key metric queries
│   └── extracts.sql                          # builds + exports the Tableau extracts
│
├── docs/
│   ├── data_dictionary.md                    # readable column reference
│   └── data_dictionary.csv                   # flat, filterable reference
│
├── tableau/
│   └── nurse_analysis_dashbaord.png          # dashboard snapshot
│
├── .gitignore
└── README.md
```

> The `pbj.duckdb` file is generated locally and ignored by git. It rebuilds from the cleaned CSV plus the scripts in `sql/`.

---

## 🛠️ Tech Stack

| Layer | Technology | Role |
|---|---|---|
| Exploration & cleaning | Python (pandas) | EDA, type fixes, outlier handling, derived columns |
| SQL metrics layer | DuckDB | Metric queries + pre-aggregated extracts |
| Visualization | Tableau Public | Five-view interactive dashboard |
| Documentation | Markdown / CSV | Data dictionary, metric definitions |

---

## 🗺️ Project Phases

> Seven phases, each built on the validated output of the one before it.

| # | Phase | Status |
|---|-------|--------|
| 1 | **EDA** — schema, missing values, duplicates, outliers, date formats | ✅ Done |
| 2 | **Cleaning** — type fixes, dropped 1 impossible row, derived columns | ✅ Done |
| 3 | **DuckDB SQL layer** — 5 metric queries + pre-aggregated extracts | ✅ Done |
| 4 | **Tableau dashboard** — 5 linked visuals on the extracts | ✅ Done |
| 5 | **Data dictionary** — column reference for source, derived, and extract fields | ✅ Done |
| 6 | **Insights write-up** — plain answers to the 5 analytical questions | ✅ Done |
| 7 | **Final review & publish** | ✅ Done |

---

## 📦 Pipeline Detail

### Phase 1–2 — EDA & Cleaning
- Profiled 1.3M rows: schema, nulls, duplicates, outliers, date formats.
- Converted `WorkDate` from integer `YYYYMMDD` to a real date.
- Forced `PROVNUM` to text — numeric reads corrupt provider IDs to `inf` and break duplicate checks.
- Reconciled each role with tolerance (`base = emp + ctr` within 0.01), which caught 17,453 false floating-point mismatches an exact match would have flagged.
- Dropped one confirmed-impossible row (Marigold, 13,801 LPN contract hours in a single day).
- Built derived columns: `Direct_Care_Hrs`, `All_Nursing_Hrs`, `Nurse_to_Patient`, `Contract_Ratio`.

### Phase 3 — DuckDB SQL Layer
- Loaded the cleaned CSV into a persistent `pbj.duckdb` file, PROVNUM pinned to text.
- Wrote and validated **5 metrics**: nurse-to-patient, total nurse hours, contract ratio, average census, top facilities.
- **Ratio rule:** sum the parts and divide once at the target grain, never average per-row ratios (which would weight a 10-bed and a 200-bed facility equally).
- Exported pre-aggregated extracts so Tableau reads small files, not 1.3M raw rows.

### Phase 4 — Tableau Dashboard
Five linked visuals on the pre-aggregated extracts.

| Sheet | Source | Answers |
|-------|--------|---------|
| Total Nurse Hours by State | facility_month | Q2 — staffing volume by state |
| Average Staffing Level by State | facility_month | Q3, Q4 — coverage and lowest-coverage states |
| Census Trend | daily_trend | Q1 — patient volume over time |
| Top 10 Facilities by Total Hours | facility_month | Q2 — busiest facilities |
| Contract Reliance by State | facility_month | Q5 — contract-nurse dependence |

- Each extract loaded as its **own data source** — no cross-grain joins, which would fan out and inflate totals.
- One global **State / City filter** applied across all sheets.
- Diverging color on the staffing chart (red = low coverage, green = high) so understaffed states surface at a glance.

---

## 🔑 Key Design Decisions

**Why pre-aggregate in DuckDB instead of loading raw rows into Tableau?**
Pointing Tableau at 1.3M rows forces it to recompute ratios on every filter click. Pre-aggregating to facility-month (~43K rows) and a daily national trend (~91 rows) keeps the dashboard fast and does the ratio math once, correctly, in SQL.

**Why store PROVNUM as text?**
Provider IDs read as numbers corrupt to `inf` and silently break the duplicate check. Text preserves leading zeros and keeps `PROVNUM + WorkDate` a reliable key.

**Why a census floor on the nurse-to-patient ratio?**
At very low census the denominator collapses and the ratio explodes. A near-empty facility produced a raw value of 217 hours per resident. The ratio is set to NULL below a census of 5, removing the artifact while keeping the row available for hours and census views.

**Why separate data sources instead of joining the extracts?**
The extracts sit at different grains (month vs day). Joining on STATE alone fans out — one monthly row matches every daily row for that state — and inflates every SUM. Keeping them as independent sources, with ratios recomputed inside each via calculated fields, avoids the fan-out entirely.

**Why Direct Care Hours (not total hours) in the ratio?**
The nurse-to-patient ratio uses bedside hours (RN + LPN + CNA), excluding Director of Nursing and administrative time, so it reflects hands-on care per resident rather than leadership and paperwork.

---

## 🐛 Bug Caught During Validation

**Issue:** The facility-month extract showed a maximum nurse-to-patient ratio of 217 hours per resident — physically impossible.

**Diagnosis:** Sorted the extract by ratio descending. Every top row had a near-zero `avg_census` (the worst was 0.03), with normal-looking hours. The ratios scaled inversely with census — the fingerprint of a small-denominator problem, not corrupt hours.

**Root cause:** `NULLIF(SUM(census), 0)` only guards against census being *exactly* zero. It does nothing for census being *near* zero, so nearly-empty facilities sailed through and produced enormous ratios.

**Fix:** Added a census floor — set the ratio to NULL below a meaningful patient volume:

```sql
CASE WHEN AVG(MDScensus) >= 5
     THEN SUM(Direct_Care_Hrs) / SUM(MDScensus)
     ELSE NULL END AS nurse_to_patient
```

**Result:** Max ratio dropped from 217 to 14.39, with zero impossible values remaining.

---

## 📊 Key Findings

*Figures are Q2 2024 across U.S. skilled nursing facilities.*

- **Census is stable; staffing is the lever.** Average daily residents per facility held between 83.3 and 83.8 all quarter, with only a mild weekly cycle. Because census barely moves, the nurse-to-patient ratio is driven by staffing decisions, not patient volume.
- **Busiest facilities are large urban homes.** Miller's Merry Manor led at ~250K total nurse hours, followed by Isabella Geriatric Center and Coler Rehabilitation (both NYC) near ~200K. High totals track facility size.
- **Coverage varies widely by state.** Alaska led at ~5.4 direct-care hours per resident per day; most states clustered between 3.2 and 4.2. California, despite the most facilities and total hours, sat mid-pack per resident.
- **Lowest-coverage states run ~40% leaner.** The bottom states (~3.2 to 3.5 hours per resident) provide markedly less hands-on nursing time than the top states.
- **Contract reliance is regional.** Vermont leaned hardest on contract staff (~30% of nursing hours), with Maine, North Dakota, and Montana next — largely rural states where permanent recruitment is harder.
- **Sourcing and coverage are separate stories.** The heaviest contract-using states are not the lowest-coverage ones; some rural states sustain solid coverage precisely by buying agency hours.

---

## 🏃 How to Reproduce

```
1. Place nursing_staffing_data_cleaned.csv in data/
2. Open notebook/analysis.ipynb → load the CSV into pbj.duckdb (PROVNUM as text)
3. Run sql/metrics.sql      → validate the 5 metrics
4. Run sql/extracts.sql     → build + export the Tableau extracts to data/
5. Connect Tableau to the extract CSVs (each as its own data source)
6. Open the dashboard
```

---

## 📄 Data Source

CMS Payroll-Based Journal (PBJ) Daily Nurse Staffing, Q2 2024. Publicly available from the Centers for Medicare & Medicaid Services.

---

## 🧑‍💻 About This Project

Built as part of the Data Engineering Academy curriculum to demonstrate an end-to-end analytics workflow:
- **Data quality thinking** — type integrity, tolerance-based reconciliation, and outlier handling built in from the start.
- **Correct aggregation** — ratios summed-then-divided at grain, never averaged.
- **Validation under scrutiny** — caught and fixed an impossible-ratio artifact before it reached the dashboard.
- **Right-sizing for the tool** — pre-aggregated extracts that keep the dashboard fast and under platform limits.

**Author:** Talib Hussain
**GitHub:** [github.com/tbhatti211-wq](https://github.com/tbhatti211-wq)

---

*Last updated: June 2026*