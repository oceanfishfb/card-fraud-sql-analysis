-- Fraud Project 2: Fraud Trends and Monitoring KPIs
-- Data: Sparkov simulated card transactions (Kaggle), train + test files combined
-- Tool: DuckDB. Put fraudTrain.csv and fraudTest.csv next to this file.

-- Setup: combine both files (Jan 2019 - Dec 2020)
CREATE OR REPLACE TABLE transactions AS
SELECT * FROM read_csv_auto('fraudTrain.csv')
UNION ALL
SELECT * FROM read_csv_auto('fraudTest.csv');

-- 1. Monthly fraud KPIs: fraud rate (by count) and fraud losses (by dollars)
SELECT DATE_TRUNC('month', trans_date_trans_time)                    AS month,
       COUNT(*)                                                      AS txns,
       SUM(is_fraud)                                                 AS frauds,
       ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2)                    AS fraud_rate_pct,
       ROUND(SUM(CASE WHEN is_fraud = 1 THEN amt END), 0)            AS fraud_dollars,
       ROUND(10000.0 * SUM(CASE WHEN is_fraud = 1 THEN amt END)
             / SUM(amt), 0)                                          AS fraud_bps
FROM transactions
GROUP BY month
ORDER BY month;

-- 2. Months that break the normal range (more than 2 standard deviations above average)
WITH m AS (
    SELECT DATE_TRUNC('month', trans_date_trans_time)  AS month,
           100.0 * SUM(is_fraud) / COUNT(*)            AS fraud_rate
    FROM transactions
    GROUP BY month
)
SELECT month,
       ROUND(fraud_rate, 2)                                      AS fraud_rate_pct,
       ROUND(AVG(fraud_rate) OVER (), 2)                         AS avg_rate_pct,
       ROUND(STDDEV(fraud_rate) OVER (), 2)                      AS std_dev,
       fraud_rate > AVG(fraud_rate) OVER () + 2 * STDDEV(fraud_rate) OVER () AS above_alert_line
FROM m
ORDER BY fraud_rate DESC
LIMIT 5;

-- 3. Which days of the week have the highest fraud rate?
SELECT ISODOW(trans_date_trans_time)                  AS dow_num,
       DAYNAME(trans_date_trans_time)                 AS day,
       COUNT(*)                                       AS txns,
       SUM(is_fraud)                                  AS frauds,
       ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2)     AS fraud_rate_pct
FROM transactions
GROUP BY dow_num, day
ORDER BY dow_num;

-- 4. Top 10 days by fraud count, with the trailing 7-day average (window function)
WITH d AS (
    SELECT CAST(trans_date_trans_time AS DATE) AS day,
           SUM(is_fraud)                       AS frauds
    FROM transactions
    GROUP BY day
),
r AS (
    SELECT day, frauds,
           ROUND(AVG(frauds) OVER (ORDER BY day
                 ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS rolling_7d_avg
    FROM d
)
SELECT * FROM r
ORDER BY frauds DESC
LIMIT 10;

-- 5. Which categories cause the most fraud losses in dollars?
SELECT category,
       SUM(is_fraud)                                                       AS frauds,
       ROUND(SUM(CASE WHEN is_fraud = 1 THEN amt END), 0)                  AS fraud_dollars,
       ROUND(100.0 * SUM(CASE WHEN is_fraud = 1 THEN amt END)
             / SUM(SUM(CASE WHEN is_fraud = 1 THEN amt END)) OVER (), 1)   AS share_of_losses_pct
FROM transactions
GROUP BY category
ORDER BY fraud_dollars DESC;
