# SQL Case Studies — E-Commerce Analytics (Olist, Brazil)

Three SQL case studies analyzing ~99,000 real, anonymized e-commerce orders
from [Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce),
a Brazilian marketplace platform (2016–2018). Built to demonstrate SQL skills
relevant to data analytics and data engineering: window functions, CTEs,
multi-table joins, and data reconciliation.

## Tools
MySQL 8.0 (MySQL Workbench 8.0 CE)

## Dataset
**Source**: [Kaggle — Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

The raw CSV files are not included in this repo (they're large — 30MB+ combined).
Download them from the Kaggle link above, then follow the load steps below.

9 tables: 'customers', 'orders', 'sellers', 'products', 'order_items',
'order_payments', 'order_reviews', 'geolocation', 'category_translation'.

## How to reproduce
1. Run 'Olist-schema_and_load.sql' in MySQL Workbench to create the database and tables.
2. Download the Olist dataset from Kaggle and place the CSVs in MySQL's
   'secure_file_priv' folder.
3. Load each table using 'LOAD DATA INFILE' in the order noted at the bottom
   of 'Olist-schema_and_load.sql' (foreign key dependencies matter).
   - Note: 'products' and 'orders' have blank values in some optional columns,
     handled via 'SET ... IF(@col = '', NULL, @col)'.
   - Note: 'order_reviews' has a small number of genuine duplicate 'review_id'
     values in the raw data — load with `LOAD DATA IGNORE INTO TABLE ...`
     to skip them safely.
4. Run each case study file ('01_', '02_', '03_') to reproduce the findings below.

## Case Study 1 — Customer Retention
**File**: '01_customer_retention_analysis.sql'
Used window functions ('ROW_NUMBER', 'LAG') to sequence each customer's orders
and measure the gap between repeat purchases.

**Finding**: Only 3.34% of customers ever placed a second order. Among those
who did, the average gap before reordering was 110.7 days. This is a
retention problem — the business relies almost entirely on new customer
acquisition rather than repeat buyers.

## Case Study 2 — Revenue Leakage Detection
**File**: '02_revenue_leakage_detection.sql'
Joined payments against order status and against order item totals to find
money that isn't converting cleanly into fulfilled, correctly-priced orders.

**Finding**: R$269,735.11 was collected on 1,234 orders that were later
canceled or marked unavailable — money likely needing refund reconciliation.
Separately, 232 orders were overcharged relative to their item + freight
total, totaling R$3,064.76 in overcharges.

## Case Study 3 — Top Performer Ranking
**File**: '03_top_performer_ranking.sql'
Used 'RANK()' with a CTE to rank product categories by total revenue.

**Finding**: Health & beauty (R$1.26M), watches & gifts (R$1.21M), and
bed/bath/table (R$1.04M) are the top 3 revenue-driving categories on the
platform.

## Notes on the data
- 'customer_id' is unique **per order** in this dataset, not per person —
  'customer_unique_id' identifies the actual customer. This tripped me up
  initially and is worth knowing before analyzing repeat behavior.
- The raw data has real-world messiness: blank optional fields, a handful
  of duplicate review IDs, and Windows-style line endings on some text
  fields — all handled explicitly in the queries/load steps above rather
  than silently ignored.