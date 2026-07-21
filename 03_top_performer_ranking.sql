-- ============================================================
-- Case Study 3: Top Performer Ranking
-- Question: Which product categories drive the most revenue?
-- ============================================================

USE olist_ecommerce;

WITH category_revenue AS (
    SELECT
        TRIM(COALESCE(ct.product_category_name_english, p.product_category_name)) AS category,
        ROUND(SUM(oi.price), 2) AS total_revenue,
        COUNT(*) AS items_sold
    FROM order_items oi
    JOIN products p ON p.product_id = oi.product_id
    LEFT JOIN category_translation ct ON ct.product_category_name = p.product_category_name
    GROUP BY category
)
SELECT
    category,
    total_revenue,
    items_sold,
    RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank
FROM category_revenue
ORDER BY revenue_rank
LIMIT 10;

-- ============================================================
-- FINDING:
-- Health & beauty (R$1.26M), watches & gifts (R$1.21M), and bed/bath/table
-- (R$1.04M) are Olist's top 3 revenue-driving categories. Together the top
-- 3 account for a significant share of total platform sales -- useful for
-- prioritizing inventory, marketing spend, or seller recruitment by
-- category.
-- ============================================================