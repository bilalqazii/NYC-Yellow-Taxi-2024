# NYC Yellow Taxi 2024 — Trip Duration Prediction & Analytics

![Python](https://img.shields.io/badge/Python-3.9-3776AB?logo=python&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-SQL-FFF000?logo=duckdb&logoColor=black)
![LightGBM](https://img.shields.io/badge/LightGBM-Regression-2C7BB6)
![FastAPI](https://img.shields.io/badge/FastAPI-API-009688?logo=fastapi&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-F2C811?logo=powerbi&logoColor=black)

An end-to-end data science project built on **41.2 million** NYC Yellow Taxi trips from 2024.
It covers SQL data profiling and cleaning, exploratory analysis, machine learning,
a prediction API and a Power BI dashboard.

**Goal:** estimate how long a taxi trip will take **at pickup**, using only information
known before the trip starts: pickup zone, destination zone, pickup time and passenger count.

**Final result:** LightGBM trained on 29.2M trips (Jan–Oct 2024) and tested on
6.3M unseen trips (Nov–Dec 2024):

| MAE | RMSE | R² |
|---:|---:|---:|
| **4.55 min** | **6.94 min** | **0.772** |

---

## Project workflow

```mermaid
flowchart LR
    A[NYC TLC 2024<br/>12 Parquet files<br/>41.2M trips] --> B[DuckDB SQL<br/>data profiling]
    B --> C[DuckDB SQL<br/>cleaning rules]
    C --> D[Clean dataset<br/>35.5M trips]
    D --> E[EDA<br/>Jupyter]
    D --> F[Feature engineering<br/>& model comparison]
    F --> G[Final LightGBM<br/>model]
    G --> H[FastAPI<br/>prediction service]
    D --> I[SQL summary tables] --> J[Power BI<br/>dashboard]
```

## Tech stack

| Area | Tools |
|---|---|
| Data storage & SQL | Parquet, DuckDB |
| Analysis | Python, Pandas, NumPy, Matplotlib, Jupyter |
| Machine learning | scikit-learn, XGBoost, LightGBM |
| Deployment | FastAPI, Uvicorn, Pydantic |
| Reporting | Power BI |
| Development | VS Code, Git |

---

## Repository structure

```text
NYC-Yellow-Taxi-2024/
├── sql/
│   ├── 01_data_quality.sql                      # Data profiling of the raw 2024 data
│   ├── 02_data_cleaning.sql                     # Quality flags, cleaning rules, export to Parquet
│   └── 03_powerbi_summaries.sql                 # Summary tables for the Power BI dashboard
├── notebooks/
│   ├── 01_exploratory_data_analysis.ipynb       # Exploratory data analysis (EDA)
│   ├── 02_feature_engineering_and_modeling.ipynb  # Features, model comparison, final model
│   └── 03_modeling_summary.ipynb                # Condensed, documented summary of the modelling workflow
├── api/
│   └── app.py                                   # FastAPI prediction service
├── models/
│   ├── lightgbm_trip_duration_final.joblib      # Final model (used by the API)
│   └── lightgbm_trip_duration_prototype.joblib  # Early prototype trained on a 5% sample
├── power_bi/
│   ├── nyc_taxi_2024_dashboard.pbix             # Power BI report
│   └── data/                                    # Summary CSVs (daily, hourly, zones, routes, payments)
├── images/                                      # Charts used in this README
├── requirements.txt
└── README.md
```

> The raw and cleaned data (≈1.9 GB) are not stored in this repository. See [Reproducing the project](#reproducing-the-project).

---

## 1. Data

- **Source:** [NYC Taxi & Limousine Commission (TLC) Trip Record Data](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page)
- **Dataset:** Yellow Taxi trip records, January–December 2024 (12 monthly Parquet files)
- **Size:** 41,169,720 trips
- **Reference:** [Yellow Trips Data Dictionary](https://www.nyc.gov/assets/tlc/downloads/pdf/data_dictionary_trip_records_yellow.pdf) · [Taxi Zone Lookup](https://d37ci6vzurychx.cloudfront.net/misc/taxi_zone_lookup.csv)

DuckDB queries all 12 Parquet files directly, so the 41M rows never need to be loaded into Pandas.

## 2. Data profiling (SQL)

`sql/01_data_quality.sql` profiles the raw data in 15 sections: dataset overview, schema, date coverage,
missing values, duplicates, numeric distributions, trip-duration validation, invalid values,
temporal and geographic patterns, payment analysis, categorical distributions, business rules and outliers.

Main issues found in the raw data:

| Issue | Trips |
|---|---:|
| Missing passenger count | 4,091,232 |
| Zero or negative trip distance | 776,305 |
| Negative fare amount | 731,024 |
| Negative total amount | 609,344 |
| Zero passenger count | 401,354 |
| Drop-off at or before pickup | 13,510 |
| Trip distance over 100 miles | 1,613 |
| Trip duration over 24 hours | 230 |
| Fare of $1,000 or more (maximum $335,544 for a 2-mile trip) | 37 |

## 3. Data cleaning (SQL)

`sql/02_data_cleaning.sql` adds a quality flag to every trip first, then removes flagged trips in stages.
The raw files are never modified.

| Step | Rule | Trips remaining |
|---|---|---:|
| Raw data | — | 41,169,720 |
| Remove flagged trips | Missing or zero passengers, distance ≤ 0, negative fare or total, drop-off ≤ pickup, pickup outside 2024, fare/total ≥ $1,000 or distance > 100 miles | 35,632,095 |
| Realistic durations | Keep trips of 1–120 minutes | 35,473,423 |
| Realistic speeds | Keep average speed ≤ 80 mph | **35,471,958** |

The final dataset keeps **86.2%** of the raw trips, has no missing values in the modelling columns,
an average trip duration of **16.88 minutes** and a median of **12.83 minutes**.

## 4. Exploratory data analysis

`notebooks/01_exploratory_data_analysis.ipynb` runs the EDA with DuckDB queries and Matplotlib charts:
trip duration and distance distributions, demand and duration by hour, weekday and month,
busiest pickup/drop-off zones and routes, passenger counts, and correlation.

| Trip duration distribution | Distance vs average duration |
|---|---|
| ![Trip duration distribution](images/trip_duration_distribution.png) | ![Distance vs duration](images/distance_vs_duration.png) |

![Average trip duration by weekday and hour](images/duration_heatmap_hour_weekday.png)

Key findings:

- Trip duration is strongly right-skewed: most trips last 5–20 minutes.
- Trip distance and duration are strongly correlated (**r = 0.795**).
- Trips are longest on weekday afternoons (14:00–17:00) and shortest in the early morning.
- The 10 busiest pickup zones (JFK Airport, LaGuardia Airport, Upper East Side, Midtown, Penn Station, Times Square, Lincoln Square) account for 40% of all trips.

## 5. Feature engineering

The model only uses information available **before** the trip starts.
Drop-off time, actual distance, fares, tips, tolls and surcharges are excluded to avoid data leakage.

| Group | Features |
|---|---|
| Route | `PULocationID`, `DOLocationID` (categorical, zones 1–265) |
| Time | `pickup_hour`, `pickup_weekday`, `pickup_month`, `is_weekend` |
| Trip | `passenger_count` |
| Location flags | `airport_pickup`, `airport_dropoff` (JFK 132, LaGuardia 138), `outside_nyc` (zone 265), `same_zone` |

**Target:** `trip_duration_minutes`

Pickup and drop-off zones use one fixed set of categories (1–265) for training, testing and the API,
so every zone is always encoded the same way.

## 6. Modelling

### Chronological split

The data is split by time so the model is always tested on trips that happen after the ones it learned from.

| Set | Period | Trips |
|---|---|---:|
| Training | January–August 2024 | 22,855,067 |
| Validation | September–October 2024 | 6,298,378 |
| Test | November–December 2024 | 6,318,513 |

### Model comparison

All models were first compared on a 5% sample (≈1.14M training trips, ≈315K validation trips).

| Model | MAE (min) | RMSE (min) | R² |
|---|---:|---:|---:|
| Median baseline | 9.82 | 15.67 | −0.140 |
| Linear Regression | 7.40 | 10.82 | 0.457 |
| Ridge Regression | 7.41 | 10.82 | 0.456 |
| Decision Tree | 7.53 | 10.91 | 0.447 |
| Random Forest* | 7.61 | 10.97 | 0.442 |
| XGBoost | 4.49 | 7.11 | 0.766 |
| XGBoost (log target) | 4.58 | 7.41 | 0.745 |
| XGBoost (tuned) | 4.53 | 7.14 | 0.763 |
| LightGBM (800 trees) | 4.46 | 7.08 | 0.767 |
| **LightGBM + location flags** | **4.46** | **7.07** | **0.768** |

\*Random Forest was trained on 200,000 trips because of memory limits.

Gradient-boosted trees clearly outperform the linear and single-tree models.
LightGBM was selected: it slightly outperformed XGBoost and trained efficiently on the full multi-million-trip dataset.

### Training size and tuning

More training data was then added, evaluated on the same validation sample:

| LightGBM training data (Jan–Aug) | MAE | RMSE | R² |
|---|---:|---:|---:|
| 5% — 1.14M trips | 4.46 | 7.07 | 0.768 |
| 20% — 4.57M trips | 4.42 | 7.01 | 0.772 |
| 40% — 9.14M trips | 4.43 | 7.02 | 0.772 |
| 100% — 22.86M trips | **4.36** | **6.93** | **0.777** |

On the full September–October validation set, the original parameters
(800 trees, learning rate 0.05, 31 leaves) scored MAE 4.37, slightly better than a tuned
version (1,600 trees, 63 leaves, MAE 4.42), so the original parameters were kept.

### Final model

The final LightGBM model was retrained on **all January–October trips (29,153,445)**
and evaluated once on **all November–December trips (6,318,513)**:

| MAE | RMSE | R² |
|---:|---:|---:|
| **4.55 min** | **6.94 min** | **0.772** |

![LightGBM feature importance](images/feature_importance.png)

*Feature importance (gain) from the development LightGBM model: pickup and drop-off zones carry most of the signal, followed by pickup hour.*

### Error analysis

LightGBM errors on the validation sample, grouped by actual trip duration:

| Actual duration | Trips | MAE (min) |
|---|---:|---:|
| 1–10 min | 106,621 | 2.38 |
| 10–20 min | 112,635 | 3.14 |
| 20–40 min | 70,461 | 6.58 |
| 40–60 min | 16,976 | 10.55 |
| 60–120 min | 8,029 | 19.26 |

The model is accurate for short and medium trips and tends to underestimate long trips.
The largest route errors involve the airports (JFK, LaGuardia) and trips leaving NYC.

---

## 7. Prediction API (FastAPI)

`api/app.py` loads the final model and builds the same 11 features from 4 user inputs.

```bash
python -m uvicorn api.app:app --reload
```

Open **http://127.0.0.1:8000/docs** to use the interactive Swagger UI.

**Request** — `POST /predict`

```json
{
  "pickup_location": 132,
  "dropoff_location": 230,
  "pickup_datetime": "2024-11-15T18:30:00",
  "passenger_count": 1
}
```

**Response**

```json
{
  "predicted_duration_minutes": 65.12
}
```

Inputs are validated: zones must be 1–265 and passengers 1–9; invalid input returns HTTP 422.

---

## 8. Power BI dashboard

`sql/03_powerbi_summaries.sql` aggregates the 35.5M clean trips into five small summary tables,
so Power BI does not need to load the full dataset:

| File | Contents |
|---|---|
| `daily_summary.csv` | Trips, recorded amount, average fare, duration and distance per day |
| `hourly_summary.csv` | Trips and averages by month, weekday and hour |
| `pickup_zone_summary.csv` | Activity by month and pickup zone |
| `route_summary.csv` | Trips and averages for each pickup → drop-off route |
| `payment_summary.csv` | Trips, amounts and tips by month and payment type |

`power_bi/nyc_taxi_2024_dashboard.pbix` — **NYC Yellow Taxi | 2024 Trip Performance**
(*Daily demand, monthly trip amounts and weekday travel patterns*):

- KPI cards: total trips, total recorded amount, average trip duration
- Month slicer
- Daily yellow taxi trips (line chart)
- Monthly taxi trip amounts (column chart)
- Average daily taxi trips by weekday (column chart)

Open it with Power BI Desktop (Windows).

---

## Reproducing the project

1. **Clone the repository and install packages** (Python 3.9):

   ```bash
   git clone https://github.com/bilalqazii/NYC-Yellow-Taxi-2024.git
   cd NYC-Yellow-Taxi-2024
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r requirements.txt
   ```

   On macOS, XGBoost and LightGBM also need OpenMP: `brew install libomp`.

2. **Download the data.** Save the 12 Yellow Taxi 2024 Parquet files from the
   [TLC website](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page) into:

   ```text
   Data/raw/Yellow24/yellow_tripdata_2024-01.parquet ... yellow_tripdata_2024-12.parquet
   ```

   Also create the empty folders `Data/processed/` and `Data/dashboard/`.

3. **Profile and clean the data.** From the project root, run `sql/01_data_quality.sql` and then
   `sql/02_data_cleaning.sql` in DuckDB (for example with the SQLTools DuckDB driver in VS Code).
   This writes `Data/processed/yellow_2024_model_ready.parquet`.

4. **Run the notebooks** from the `notebooks/` folder:
   - `01_exploratory_data_analysis.ipynb` — creates `yellow_2024_clean.parquet` (without the flag columns) and runs the EDA
   - `02_feature_engineering_and_modeling.ipynb` — features, model comparison, final training and saving the model

5. **Start the API** (see section 7).

6. **Build the Power BI tables** by running `sql/03_powerbi_summaries.sql` from the project root
   (it writes the CSVs to `Data/dashboard/`; ready-made copies are in `power_bi/data/`),
   then open `power_bi/nyc_taxi_2024_dashboard.pbix`.

> `03_modeling_summary.ipynb` is a condensed, documented summary of the modelling workflow.
> It imports a `src/feature_engineering.py` module that is not part of this repository;
> the same 11-feature logic is implemented in `api/app.py`. The full, executed workflow is in `02_feature_engineering_and_modeling.ipynb`.

---

## Limitations

- The model assumes the destination is known at pickup (e.g. a booked or app-requested ride).
- It does not use live traffic, weather, events or route distance, so long and airport trips are harder to predict.
- Trips with a missing passenger count (about 4.1M, all recorded with `payment_type` 0) are removed by the cleaning rules, so the clean dataset and dashboard totals cover 86.2% of all 2024 trips.
- Results describe 2024 data; accuracy on later years has not been measured.
- The early model comparisons used unseeded random 5% samples, so those numbers can vary slightly between runs.

## Future work

- Add an estimated distance between pickup and drop-off zones as a feature
- Compare against a route-level historical baseline
- Add holiday, weather and Newark Airport (zone 1) features
- Containerise the API with Docker
- Add more Power BI pages (peak hours, pickup zones, routes, payments) with zone names

---

## Author

**Muhammad Bilal** · [GitHub](https://github.com/bilalqazii)

Data: NYC Taxi & Limousine Commission, TLC Trip Record Data (2024).
