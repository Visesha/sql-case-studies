-- ============================================================
-- Case Study 1: Customer Retention Analysis
-- Question: How often do customers come back for a second order,
-- and how long does it take them to reorder?
-- ============================================================

USE olist_ecommerce;

-- Note: customer_id is unique PER ORDER in this dataset (an Olist quirk) —
-- customer_unique_id identifies the actual person, so that's what we group by.

-- Query 1: sequence each customer's orders and measure the gap between them
WITH ordered_purchases AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS purchase_seq,
        LAG(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS previous_order_ts
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
)
SELECT
    customer_unique_id,
    order_id,
    purchase_seq,
    order_purchase_timestamp,
    previous_order_ts,
    DATEDIFF(order_purchase_timestamp, previous_order_ts) AS days_since_last_order
FROM ordered_purchases
WHERE purchase_seq > 1
ORDER BY days_since_last_order
LIMIT 20;

-- Query 2: summary stats on reorder gaps (excludes same-cart order splits, gap = 0)
WITH ordered_purchases AS (
    SELECT
        c.customer_unique_id,
        o.order_purchase_timestamp,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS purchase_seq,
        LAG(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS previous_order_ts
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
gaps AS (
    SELECT DATEDIFF(order_purchase_timestamp, previous_order_ts) AS days_since_last_order
    FROM ordered_purchases
    WHERE purchase_seq > 1 AND previous_order_ts IS NOT NULL
      AND DATEDIFF(order_purchase_timestamp, previous_order_ts) > 0
)
SELECT
    COUNT(*) AS repeat_purchase_pairs,
    ROUND(AVG(days_since_last_order), 1) AS avg_gap_days,
    MIN(days_since_last_order) AS min_gap_days,
    MAX(days_since_last_order) AS max_gap_days
FROM gaps;

-- Query 3: headline metric — overall repeat purchase rate
SELECT
    COUNT(DISTINCT customer_unique_id) AS total_customers,
    SUM(CASE WHEN purchase_seq > 1 THEN 1 ELSE 0 END) AS repeat_purchase_events,
    ROUND(
        SUM(CASE WHEN purchase_seq > 1 THEN 1 ELSE 0 END) / COUNT(DISTINCT customer_unique_id) * 100,
        2
    ) AS repeat_rate_pct
FROM (
    SELECT
        c.customer_unique_id,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS purchase_seq
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
) t;

-- ============================================================
-- FINDING:
-- Only 3.34% of Olist customers ever placed a second order (out of ~96,000
-- unique customers, only ~3,200 ever reordered). Among those who did return,
-- the average gap between orders was 110.7 days (~3.5 months). This points
-- to a retention problem: the business is almost entirely dependent on new
-- customer acquisition rather than repeat buyers.
-- ============================================================