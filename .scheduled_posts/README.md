# Fraud Trends and Monitoring KPIs with SQL

## Summary
Built the monthly and daily KPIs a fraud team would monitor, using 1.85M simulated
card transactions (Jan 2019 to Dec 2020): fraud rate, fraud dollars, alert lines,
and which categories drive losses.

## Data
Sparkov simulated credit card transactions, from Kaggle:
[Simulated Credit Card Transactions](https://www.kaggle.com/kartik2112/fraud-detection)

The CSV files are not included because of their size. A free Kaggle account is
needed to download them. Tools: DuckDB, SQL.

## Key Findings
1. **Fraud rate fell over time:** it was about 1% in Jan and Feb 2019 and dropped
   to 0.18% in Dec 2020, the lowest month.
2. **Alert line:** Jan and Feb 2019 were the only months more than 2 standard
   deviations above the average rate (0.56%).
3. **Volume is not the driver:** December has about double the transactions, but
   its fraud rate is below average because fraud counts did not rise with volume.
4. **Day of week:** Thursday and Friday have the highest fraud rate (0.64%).
   Monday is the lowest (0.40%).
5. **Losses are concentrated:** online shopping alone is 43.2% of fraud dollars.
   Four categories (online shopping, online misc, in-store shopping, in-store
   grocery) make up 93.3% of losses.
6. **Worst day:** 2019-02-25 had 50 frauds, versus a trailing 7-day average of 17.9.

## Limitations
The data is simulated, so real trends and seasonality would differ. Fraud rate is
by transaction count. The dollar-based view (fraud_bps) is shown alongside it.

## How to Run
1. Download the data from the Kaggle link and unzip it.
2. Put `fraudTrain.csv` and `fraudTest.csv` in the same folder as `queries.sql`.
3. Install [DuckDB](https://duckdb.org/install/), open a terminal in that folder,
   type `duckdb`, then run `.read queries.sql`.

## Files
- `queries.sql`: all queries
