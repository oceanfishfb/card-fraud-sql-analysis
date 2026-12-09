-- Card Fraud Analysis with SQL
-- Data: Sparkov simulated card transactions (Kaggle)
-- Tool: DuckDB (also works in PostgreSQL with minor syntax changes)
-- Put fraudTrain.csv and fraudTest.csv in the same folder as this file.

-- ---------------------------------------------------------------
-- 0. Setup: load the CSV files as tables
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE transactions AS
SELECT * FROM read_csv_auto('fraudTrain.csv');

CREATE OR REPLACE TABLE transactions_test AS
SELECT * FROM read_csv_auto('fraudTest.csv');

-- Overview: size, fraud rate, date range, number of cards
SELECT COUNT(*)                                        AS txns,
       SUM(is_fraud)                                   AS frauds,
       ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2)      AS fraud_pct,
       MIN(trans_date_trans_time)                      AS first_txn,
       MAX(trans_date_trans_time)                      AS last_txn,
       COUNT(DISTINCT cc_num)                          AS cards
FROM transactions;

-- ---------------------------------------------------------------
-- 1. Which merchant categories have the highest fraud rate?
-- ---------------------------------------------------------------
SELECT category,
       COUNT(*)                                        AS txns,
       SUM(is_fraud)                                   AS frauds,
       ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2)      AS fraud_pct
FROM transactions
GROUP BY category
ORDER BY fraud_pct DESC;

-- ---------------------------------------------------------------
-- 2. Which hours of the day are riskiest?
-- ---------------------------------------------------------------
SELECT EXTRACT(hour FROM trans_date_trans_time)        AS hr,
       COUNT(*)                                        AS txns,
       SUM(is_fraud)                                   AS frauds,
       ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2)      AS fraud_pct
FROM transactions
GROUP BY hr
ORDER BY hr;

-- ---------------------------------------------------------------
-- 3. How does the fraud rate change with transaction amount?
-- ---------------------------------------------------------------
SELECT CASE WHEN amt < 50  THEN '1: under 50'
            WHEN amt < 200 THEN '2: 50-199'
            WHEN amt < 500 THEN '3: 200-499'
            ELSE                '4: 500+' END          AS amount_bucket,
       COUNT(*)                                        AS txns,
       SUM(is_fraud)                                   AS frauds,
       ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2)      AS fraud_pct
FROM transactions
GROUP BY amount_bucket
ORDER BY amount_bucket;

-- ---------------------------------------------------------------
-- 4. Are rapid repeat transactions on the same card riskier?
--    (window function. The first transaction per card has no previous
--    one, so it is excluded.)
-- ---------------------------------------------------------------
WITH t AS (
    SELECT cc_num,
           is_fraud,
           trans_date_trans_time
             - LAG(trans_date_trans_time) OVER (
                 PARTITION BY cc_num
                 ORDER BY trans_date_trans_time) AS gap
    FROM transactions
)
SELECT gap < INTERVAL 10 MINUTE                        AS within_10_min,
       COUNT(*)                                        AS txns,
       SUM(is_fraud)                                   AS frauds,
       ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2)      AS fraud_pct
FROM t
WHERE gap IS NOT NULL
GROUP BY within_10_min;

-- ---------------------------------------------------------------
-- 5. Test a screening rule on the training data:
--    review transactions over $500 in online categories.
--    How much fraud does it catch, and how many good
--    transactions does it flag?
-- ---------------------------------------------------------------
WITH f AS (
    SELECT *,
           (amt > 500 AND category IN ('shopping_net', 'misc_net')) AS flag
    FROM transactions
)
SELECT SUM(CASE WHEN flag AND is_fraud = 1 THEN 1 ELSE 0 END) AS fraud_caught,
       SUM(CASE WHEN flag AND is_fraud = 0 THEN 1 ELSE 0 END) AS good_blocked,
       ROUND(100.0 * SUM(CASE WHEN flag AND is_fraud = 1 THEN 1 ELSE 0 END)
             / SUM(is_fraud), 1)                              AS pct_fraud_caught
FROM f;

-- ---------------------------------------------------------------
-- 6. Back-test the same rule on the separate test file to check
--    that the result holds on data it was not built from.
-- ---------------------------------------------------------------
WITH f AS (
    SELECT *,
           (amt > 500 AND category IN ('shopping_net', 'misc_net')) AS flag
    FROM transactions_test
)
SELECT SUM(CASE WHEN flag AND is_fraud = 1 THEN 1 ELSE 0 END) AS fraud_caught,
       SUM(CASE WHEN flag AND is_fraud = 0 THEN 1 ELSE 0 END) AS good_blocked,
       ROUND(100.0 * SUM(CASE WHEN flag AND is_fraud = 1 THEN 1 ELSE 0 END)
             / SUM(is_fraud), 1)                              AS pct_fraud_caught
FROM f;

-- ---------------------------------------------------------------
-- 7. Compare three rules on both files: how much fraud each catches
--    versus how many good transactions it flags.
--    A = over $500 online | B = over $200 any category
--    C = over $200 between 10pm and 3am
-- ---------------------------------------------------------------
WITH all_txns AS (
    SELECT 'train' AS dataset, * FROM transactions
    UNION ALL
    SELECT 'test'  AS dataset, * FROM transactions_test
),
rules AS (
    SELECT dataset, is_fraud,
           (amt > 500 AND category IN ('shopping_net', 'misc_net'))   AS rule_a,
           (amt > 200)                                                AS rule_b,
           (amt > 200 AND (EXTRACT(hour FROM trans_date_trans_time) >= 22
                        OR EXTRACT(hour FROM trans_date_trans_time) <= 3)) AS rule_c
    FROM all_txns
),
long_form AS (
    SELECT dataset, 'A: over $500 online' AS rule, rule_a AS flag, is_fraud FROM rules
    UNION ALL
    SELECT dataset, 'B: over $200 any category', rule_b, is_fraud FROM rules
    UNION ALL
    SELECT dataset, 'C: over $200 at night (10pm-3am)', rule_c, is_fraud FROM rules
)
SELECT dataset, rule,
       SUM(CASE WHEN flag AND is_fraud = 1 THEN 1 ELSE 0 END)           AS fraud_caught,
       SUM(CASE WHEN flag AND is_fraud = 0 THEN 1 ELSE 0 END)           AS good_flagged,
       ROUND(100.0 * SUM(CASE WHEN flag AND is_fraud = 1 THEN 1 ELSE 0 END)
             / SUM(is_fraud), 1)                                        AS pct_fraud_caught,
       ROUND(1.0 * SUM(CASE WHEN flag AND is_fraud = 0 THEN 1 ELSE 0 END)
             / SUM(CASE WHEN flag AND is_fraud = 1 THEN 1 ELSE 0 END), 1) AS good_per_fraud
FROM long_form
GROUP BY dataset, rule
ORDER BY dataset, rule;
