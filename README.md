# Card Fraud Analysis with SQL

## Summary
Analyzed 1.3M simulated card transactions (0.58% fraud) using SQL
to find high-risk patterns and test a screening rule.

## Data

## Data

Sparkov simulated credit card transactions, from Kaggle:
[Simulated Credit Card Transactions](https://www.kaggle.com/kartik2112/fraud-detection)

The CSV files are not included because of their size. A free Kaggle
account is needed to download them.

## Folder Structure

```
card-fraud-sql-analysis/
├── README.md
└── data/            <- create this folder on your computer
    ├── fraudTrain.csv
    └── fraudTest.csv
    └── queries.sql
```

## How to Run

1. Download and unzip the data from the Kaggle link above.
2. Put `fraudTrain.csv` and `fraudTest.csv` in the same folder as
   `queries.sql`.
3. Install [DuckDB](https://duckdb.org/install/). Check that the DuckDB link still works, since install pages sometimes move. You can search "DuckDB install" if it doesn't.
4. Open a terminal in that folder, type `duckdb`, then run:
   `.read queries.sql`

The queries use DuckDB's `read_csv_auto` function. Other databases, such
as PostgreSQL, need a different command to load the CSV files.
Tools: DuckDB, SQL.

## Key Findings
1. Amount is the strongest signal. Fraud was 23.3% for $500+ and
   4.4% for $200-499, versus under 0.3% below $200.
2. Online categories were riskiest: shopping_net (1.76%) and
   misc_net (1.45%).
3. Late-night hours 22-23 had about 2.9% fraud, five times the average.
4. Transactions within 10 minutes of the card's previous one had
   2.2% fraud versus 0.52% otherwise.

## Rule Test
Rule: review transactions over $500 in shopping_net or misc_net.
- Caught 2,628 frauds (35% of all fraud)
- Flagged 4,124 legitimate transactions
Tradeoff: I tested two looser rules on the training data.
- Over $200 in any category caught 76% of fraud but flagged 56,220
  good transactions (about 10 per fraud caught).
- Over $200 between 10pm and 3am caught 64.5% of fraud and flagged
  13,245 good transactions (about 2.7 per fraud caught).
The night rule catches almost twice as much fraud as the original
rule at a moderate cost in extra reviews, so it is the best balance.

Test-set result: On the separate test file, the night rule caught
63.5% of fraud (1,363 of 2,145) and flagged 5,672 good transactions.
The original rule caught 36%. The results were consistent with the
training data.

## Limitations
Simulated data, so real patterns would differ. The rule was built
and tested on the same file unless noted above.

## Files
- queries.sql
