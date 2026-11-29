-- Step 3: sql/queries.sql
CREATE OR REPLACE TABLE dg AS SELECT * FROM 'data/processed/dengue.parquet';
-- Q1: cases per year and the change against the previous year (LAG)
SELECT year, SUM(cases) AS cases, SUM(cases) / LAG(SUM(cases)) OVER (ORDER BY year) AS ratio_to_previous_year, SUM(filled) AS weeks_filled_zero
FROM dg GROUP BY 1 ORDER BY 1;
-- Q2: seasonality, share of yearly cases by month
SELECT MONTH(week_start) AS month, 100.0 * SUM(cases) / SUM(SUM(cases)) OVER () AS pct_of_cases FROM dg WHERE year BETWEEN 2015 AND 2023 GROUP BY 1 ORDER BY 1;
-- Q3: states in the 2024 epidemic against their own 2015-2023 mean, ranked
SELECT state, SUM(CASE WHEN year = 2024 THEN cases END) AS cases_2024, SUM(CASE WHEN year BETWEEN 2015 AND 2023 THEN cases END) / 9 AS mean_2015_2023,
       RANK() OVER (ORDER BY SUM(CASE WHEN year = 2024 THEN cases END) / NULLIF(SUM(CASE WHEN year BETWEEN 2015 AND 2023 THEN cases END) / 9, 0) DESC) AS rank_by_ratio
FROM dg GROUP BY 1 ORDER BY 4 LIMIT 15;
-- Q4: model table; outbreak = weekly cases above the municipality's own 75th percentile of the years up to 2022 (at least 5 cases);
-- features use the current and earlier weeks only, targets y1..y8 look 1 to 8 weeks ahead (LEAD)
CREATE OR REPLACE TABLE feat AS
WITH thr AS (SELECT ibge, GREATEST(QUANTILE_CONT(cases, 0.75), 5) AS thr FROM dg WHERE year <= 2022 GROUP BY 1),
st AS (SELECT state, week_start, AVG(LN(1 + cases)) AS state_log FROM dg GROUP BY 1, 2),
b AS (SELECT d.ibge, d.state, d.week_start, d.year, d.woy, d.filled, t.thr, LN(1 + t.thr) AS thr_log, LN(1 + d.cases) AS l0,
             CASE WHEN d.cases > t.thr THEN 1 ELSE 0 END AS above_now, s.state_log,
             LN(1 + LAG(d.cases, 1) OVER w) AS l1, LN(1 + LAG(d.cases, 2) OVER w) AS l2, LN(1 + LAG(d.cases, 3) OVER w) AS l3, LN(1 + LAG(d.cases, 52) OVER w) AS l52,
             AVG(LN(1 + d.cases)) OVER (PARTITION BY d.ibge ORDER BY d.week_start ROWS BETWEEN 3 PRECEDING AND CURRENT ROW) AS mean4,
             SIN(2 * PI() * d.woy / 52) AS woy_sin, COS(2 * PI() * d.woy / 52) AS woy_cos,
             LEAD(d.cases, 1) OVER w AS c1, LEAD(d.cases, 2) OVER w AS c2, LEAD(d.cases, 3) OVER w AS c3, LEAD(d.cases, 4) OVER w AS c4,
             LEAD(d.cases, 5) OVER w AS c5, LEAD(d.cases, 6) OVER w AS c6, LEAD(d.cases, 7) OVER w AS c7, LEAD(d.cases, 8) OVER w AS c8
      FROM dg d JOIN thr t USING (ibge) JOIN st s USING (state, week_start) WINDOW w AS (PARTITION BY d.ibge ORDER BY d.week_start))
SELECT ibge, state, week_start, year, woy, filled, thr, thr_log, l0, l1, l2, l3, l52, mean4, l0 - l1 AS growth, state_log, woy_sin, woy_cos, above_now,
       CAST(c1 > thr AS INT) AS y1, CAST(c2 > thr AS INT) AS y2, CAST(c3 > thr AS INT) AS y3, CAST(c4 > thr AS INT) AS y4,
       CAST(c5 > thr AS INT) AS y5, CAST(c6 > thr AS INT) AS y6, CAST(c7 > thr AS INT) AS y7, CAST(c8 > thr AS INT) AS y8
FROM b WHERE l52 IS NOT NULL AND c8 IS NOT NULL;
SELECT year, COUNT(*) AS rows, 100.0 * AVG(y4) AS outbreak_pct_4_weeks_ahead FROM feat GROUP BY 1 ORDER BY 1;
