# Lead Time of Municipal Dengue Outbreak Alerts in the 2024 Brazilian Epidemic under a Weekly Alert Capacity

Code, SQL queries and derived tables for the ACDSA 2027 paper by Tran Tuan Anh, Nguyen Nguyen Vu and Thu Le.

## Data
OpenDengue version 1.3, spatial extract (Clarke *et al.*, Sci. Data 11, 296, 2024; DOI 10.6084/m9.figshare.24259573).
Notebook A downloads the raw file into `data/raw/` (not stored here). The cleaned table
`data/processed/dengue.parquet` (229,600 rows, 400 municipalities) and its `manifest.json` (md5 check) are included.

## How to run
1. `pip install -r requirements.txt` (Python 3.13).
2. Run `Dengue_OutbreakLeadTime_DATA.ipynb` (Notebook A): download, cleaning, EDA, `sql/queries.sql`, RQ1 figure, manifest.
3. Run `Dengue_OutbreakLeadTime_modeling.ipynb` (Notebook B): forward split (train 2015-2022, calibration 2023, test 2024),
   ten classifiers (RQ2), weekly top-10% alerts and lead time (RQ3), municipality bootstrap (1,000 resamples), P60 sensitivity, Fig. 2.
   The first cell mounts Google Drive; outside Colab, skip it and set the working folder to this repository.

All random seeds are 0. Outputs are written to `report/`.

## Files in `report/` and where they appear in the paper
| File | Paper |
|---|---|
| table_rq2.csv, fig_rq2_models.png | RQ2 model comparison |
| table_rq3_lead_time.csv | Precision, base rate and lift by lead time |
| table_rq3_lead_time_bootstrap.csv, fig_rq3_precision.png/.pdf | Fig. 2 with 95% bootstrap bands |
| table_rq3_reliable_lead.csv, table_rq3_threshold_sensitivity.csv | Trusted lead time at 0.30 / 0.35 / 0.40 |
| table_rq3_bootstrap_ci.csv, table_rq3_bootstrap_vs_rule.csv | Bootstrap intervals and paired differences against the rule |
| table_rq3_threshold60_*.csv | Sensitivity with the 60th percentile threshold |
| table_rq3_calibration_and_fill.csv | ECE and zero-filled weeks check |
| table_rq3_unseen_municipalities.csv, table_rq3_by_state.csv | Unseen municipalities and states |
| table_split_shift.csv, table_feature_strength.csv, table_feasibility_gate.csv, params_best.json | Supporting checks |

## Versions used
scikit-learn 1.6.1, LightGBM 4.6.0, XGBoost 3.4.1, DuckDB 1.3.2, pandas 2.2.3, NumPy 2.4.6.
