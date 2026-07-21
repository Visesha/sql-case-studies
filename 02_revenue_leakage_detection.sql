-- ============================================================
-- Case Study 2: Revenue Leakage Detection
-- Question: Is there money being collected that isn't turning into
-- completed, correctly-priced orders?
-- ============================================================

USE olist_ecommerce;

-- Query 1: payments captured on orders that were later canceled or marked unavailable
SELECT
    o.order_status,
    COUNT(DISTINCT o.order_id) AS affected_orders,
    ROUND(SUM(p.payment_value), 2) AS revenue_at_risk
FROM orders o
JOIN order_payments p ON p.order_id = o.order_id
WHERE o.order_status IN ('canceled', 'unavailable')
GROUP BY o.order_status;

-- Query 2: orders where amount paid doesn't match order items + freight total
-- (a reconciliation check -- catches pricing errors, split-payment mistakes, etc.)
WITH item_totals AS (
    SELECT order_id, ROUND(SUM(price + freight_value), 2) AS items_total
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT order_id, ROUND(SUM(payment_value), 2) AS paid_total
    FROM order_payments
    GROUP BY order_id
)
SELECT
    it.order_id,
    it.items_total,
    pt.paid_total,
    ROUND(pt.paid_total - it.items_total, 2) AS difference
FROM item_totals it
JOIN payment_totals pt ON pt.order_id = it.order_id
WHERE ABS(it.items_total - pt.paid_total) > 1.00
ORDER BY ABS(difference) DESC
LIMIT 10;

-- Query 3: total overcharge amount (paid more than the order was actually worth)
WITH item_totals AS (
    SELECT order_id, ROUND(SUM(price + freight_value), 2) AS items_total
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT order_id, ROUND(SUM(payment_value), 2) AS paid_total
    FROM order_payments
    GROUP BY order_id
)
SELECT
    COUNT(*) AS mismatched_orders,
    ROUND(SUM(pt.paid_total - it.items_total), 2) AS total_overcharge
FROM item_totals it
JOIN payment_totals pt ON pt.order_id = it.order_id
WHERE (pt.paid_total - it.items_total) > 1.00;

-- ============================================================
-- FINDING:
-- R$269,735.11 was collected on 1,234 orders (625 canceled + 609 marked
-- unavailable) that never actually delivered -- money that likely needs
-- refund reconciliation. Separately, 232 orders were overcharged relative
-- to their item + freight total by more than R$1, totaling R$3,064.76 in
-- overcharges, identified via a CTE join between payments and order items.
-- ============================================================