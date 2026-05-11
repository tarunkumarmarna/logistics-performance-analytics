# Logistics Performance Analytics

Analyzing delivery delays and hub performance across 128,106 Delhivery shipments.

Delhivery uses OSRM to estimate delivery times. OSRM computes ideal road time from distance and speed limits — it does not account for hub waiting, loading bays, traffic, or driver breaks. The result is that OSRM consistently underestimates actual delivery time. This project quantifies how bad that gap is, identifies which hubs and routes are worst, and builds a scoring system to rank hub performance.

---

## Key Numbers

| Metric | Value |
|---|---|
| Shipments analyzed | 128,106 |
| Overall delay rate | 82.2% |
| Average delay ratio | 2.01x |
| FTL delay rate | 85.2% |
| Carting delay rate | 75.5% |
| Peak delay hour | 4 AM |
| Worst day | Wednesday |
| Hubs scored | 157 |
| Poor performing hubs | 39 (25%) |
| Best hub | Dausa, Rajasthan — 12% delay rate |
| Worst hub | Mumbai East — 100% delay rate |

---

## Project Structure

```
logistics-performance-analytics/
├── data/
│   ├── delhivery_raw.csv           original Kaggle dataset
│   ├── delhivery_cleaned.csv       output of notebook 1 — 128K rows, 35 columns
│   └── hub_performance.csv         hub scores and performance classes
│
├── notebooks/
│   ├── 01_data_analysis.ipynb      preprocessing, EDA, SQL delay analysis, hub scoring
│   └── 02_data_science.ipynb       feature engineering, hypothesis testing, ML models, SHAP, clustering
│
├── sql/
│   └── queries.sql                 all SQL queries — CTEs, RANK(), LAG(), PARTITION BY
│
├── dashboard/
│   └── supply_chain.pbix           Power BI dashboard — operations overview and hub performance
│
└── images/                         plots saved by the notebooks
```

---

## Notebooks

**01_data_analysis.ipynb**

Loads the raw Delhivery dataset, handles missing values, engineers features, and removes outliers. Delay threshold set at 1.5x after checking the full distribution — the 10th percentile is already 1.36x so 1.5x cleanly separates genuine delays from baseline OSRM error. EDA covers delay split, route type breakdown, temporal patterns, and hub volume. SQL section runs nine queries using SQLite — CTEs for multi-step analysis, RANK() for hub ranking, LAG() for hour-on-hour trend, PARTITION BY to compare FTL and Carting separately, CASE WHEN for hub classification. Hub scoring uses Pearson correlation to determine weights (r=0.65 → 60% delay rate, 40% delay ratio), MinMaxScaler normalization, and percentile-based classification thresholds.

**02_data_science.ipynb**

Starts from the cleaned data. Engineers additional features — distance bins, hour bins, weekend flag, OSRM speed estimate. Hypothesis test (Mann-Whitney U) confirms FTL and Carting have statistically different delay distributions despite FTL having simpler routes. Three classifiers compared — Logistic Regression, Random Forest, XGBoost — with ROC-AUC as primary metric. SHAP explains which features drive delay predictions at the individual trip level. KMeans clustering on hub-level aggregates uses the elbow method to determine k and groups hubs into natural performance tiers.

---

## SQL Highlights

- **CTE + RANK()** — hub ranking by delay rate across 157 hubs
- **LAG()** — hour-on-hour change in delay rate to identify the 4AM spike
- **PARTITION BY route_type** — ranking FTL and Carting hubs separately within their own groups
- **CASE WHEN** — classifying hubs as Good / Average / Poor based on data-derived percentile thresholds

---

## Findings

**OSRM is not calibrated for Indian logistics.** The median trip takes 1.86x the OSRM estimate. Even the best 10% of trips run 1.36x over. This is a tool calibration problem, not a driver or route problem.

**FTL underperforms Carting despite simpler routes.** FTL delay rate is 85.2% vs 75.5% for Carting. Mann-Whitney U confirms this difference is statistically significant (p < 0.001). The cause is likely in loading bay management or FTL-specific scheduling, not route complexity.

**Hub performance gap is operational, not geographical.** Dausa (Rajasthan) achieves 12% delay rate. Mumbai East records 100%. Both are on the same network with the same systems. The difference is in how each hub is managed day to day.

**Night operations are the weakest point in the network.** Delay rate peaks at 4AM, confirmed by the LAG() query. Wednesday is consistently the worst day. Both patterns are predictable and therefore fixable.

---

## How to Run

```bash
pip install pandas numpy matplotlib scipy scikit-learn xgboost shap
```

Run notebooks in order:
1. `01_data_analysis.ipynb` — generates `delhivery_cleaned.csv` and `hub_performance.csv`
2. `02_data_science.ipynb` — reads from `delhivery_cleaned.csv`

SQL queries in `sql/queries.sql` can be run against `data/logistics.db` using any SQLite client.

---


## Data Files

`delhivery_raw.csv` and `delhivery_cleaned.csv` are not in this repo — both are above GitHub's 50MB file limit.

Download the raw data from Kaggle: [Delhivery Logistics Dataset](https://www.kaggle.com/datasets/amitanshjoshi/delhivery-logistics-dataset)

Place the downloaded file at `data/delhivery_raw.csv` and run `01_data_analysis.ipynb` — it will generate `delhivery_cleaned.csv` and `hub_performance.csv` automatically.

`hub_performance.csv` is included in the repo since it is small (157 rows).

## Data Source

[Delhivery Dataset — Kaggle](https://www.kaggle.com/datasets/amitanshjoshi/delhivery-logistics-dataset)
