-- ============================================================================
-- STAGE 2: 10 SELECTED BUSINESS QUERIES — OLIST E-COMMERCE SALES ANALYSIS
-- Database Engine: SQLite 3 (executed against olist_ecommerce.db)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Q1: Overall Executive Sales Summary
-- ----------------------------------------------------------------------------
-- Q1: Overall Executive Sales Summary (Delivered Orders)
WITH delivered_items AS (
    SELECT
        o.order_id,
        oi.order_item_id,
        oi.price,
        oi.freight_value,
        (oi.price + oi.freight_value) AS gross_item_revenue
    FROM olist_orders o
    JOIN olist_order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
)
SELECT
    COUNT(DISTINCT order_id) AS total_delivered_orders,
    COUNT(*) AS total_items_sold,
    ROUND(SUM(price), 2) AS net_product_revenue,
    ROUND(SUM(freight_value), 2) AS total_freight_revenue,
    ROUND(SUM(gross_item_revenue), 2) AS total_gmv_revenue,
    ROUND(SUM(gross_item_revenue) / NULLIF(COUNT(DISTINCT order_id), 0), 2) AS average_order_value_aov,
    ROUND(CAST(COUNT(*) AS REAL) / NULLIF(COUNT(DISTINCT order_id), 0), 2) AS avg_items_per_order
FROM delivered_items;

-- ----------------------------------------------------------------------------
-- Q2: Monthly Revenue Trend & Month-over-Month Growth
-- ----------------------------------------------------------------------------
-- Q2: Monthly Revenue Trend & Month-over-Month (MoM) Growth Rate
WITH monthly_sales AS (
    SELECT
        STRFTIME('%Y-%m-01', o.order_purchase_timestamp) AS sales_month,
        COUNT(DISTINCT o.order_id) AS delivered_orders,
        ROUND(SUM(oi.price), 2) AS product_revenue,
        ROUND(SUM(oi.price + oi.freight_value), 2) AS total_gmv
    FROM olist_orders o
    JOIN olist_order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY STRFTIME('%Y-%m-01', o.order_purchase_timestamp)
)
SELECT
    sales_month,
    delivered_orders,
    product_revenue,
    total_gmv,
    LAG(total_gmv) OVER (ORDER BY sales_month) AS prev_month_gmv,
    ROUND(
        ((total_gmv - LAG(total_gmv) OVER (ORDER BY sales_month))
        / NULLIF(LAG(total_gmv) OVER (ORDER BY sales_month), 0)) * 100.0,
        2
    ) AS mom_gmv_growth_pct
FROM monthly_sales
ORDER BY sales_month;

-- ----------------------------------------------------------------------------
-- Q4: Order Status Funnel & Cancellation Rate
-- ----------------------------------------------------------------------------
-- Q4: Order Status Funnel & Order Cancellation Rate
WITH status_counts AS (
    SELECT
        order_status,
        COUNT(*) AS order_count
    FROM olist_orders
    GROUP BY order_status
)
SELECT
    order_status,
    order_count,
    SUM(order_count) OVER () AS total_all_orders,
    ROUND((CAST(order_count AS REAL) / SUM(order_count) OVER ()) * 100.0, 2) AS share_of_orders_pct
FROM status_counts
ORDER BY order_count DESC;

-- ----------------------------------------------------------------------------
-- Q6: Top 10 Product Categories by Revenue
-- ----------------------------------------------------------------------------
-- Q6: Top 10 Product Categories by Revenue & Share of Total Sales
WITH category_sales AS (
    SELECT
        COALESCE(t.product_category_name_english, p.product_category_name) AS category_english,
        COUNT(DISTINCT oi.order_id) AS total_orders,
        COUNT(*) AS total_units_sold,
        ROUND(SUM(oi.price), 2) AS product_revenue,
        ROUND(AVG(oi.price), 2) AS avg_unit_price
    FROM olist_order_items oi
    JOIN olist_orders o
        ON oi.order_id = o.order_id
    JOIN olist_products p
        ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation t
        ON p.product_category_name = t.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY COALESCE(t.product_category_name_english, p.product_category_name)
)
SELECT
    category_english,
    total_orders,
    total_units_sold,
    product_revenue,
    avg_unit_price,
    ROUND((product_revenue / SUM(product_revenue) OVER ()) * 100.0, 2) AS revenue_share_pct
FROM category_sales
ORDER BY product_revenue DESC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- Q10: Unique Customers and Repeat Customer Rate
-- ----------------------------------------------------------------------------
-- Q10: Unique Customers, Repeat Customer Rate %, and Average Historical Customer Spend
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS orders_placed,
        SUM(oi.price + oi.freight_value) AS historical_customer_gmv
    FROM olist_customers c
    JOIN olist_orders o
        ON c.customer_id = o.customer_id
    JOIN olist_order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_unique_customers,
    SUM(CASE WHEN orders_placed > 1 THEN 1 ELSE 0 END) AS repeat_customers,
    ROUND(
        (CAST(SUM(CASE WHEN orders_placed > 1 THEN 1 ELSE 0 END) AS REAL) / NULLIF(COUNT(*), 0)) * 100.0,
        2
    ) AS repeat_customer_rate_pct,
    ROUND(AVG(orders_placed), 2) AS avg_orders_per_customer,
    ROUND(AVG(historical_customer_gmv), 2) AS avg_historical_customer_spend
FROM customer_orders;

-- ----------------------------------------------------------------------------
-- Q12: Customer RFM Segmentation
-- ----------------------------------------------------------------------------
-- Q12: Customer RFM (Recency, Frequency, Monetary) Segmentation
WITH dataset_anchor AS (
    SELECT MAX(order_purchase_timestamp) AS max_date
    FROM olist_orders
    WHERE order_status = 'delivered'
),
rfm_base AS (
    SELECT
        c.customer_unique_id,
        CAST(
            JULIANDAY((SELECT max_date FROM dataset_anchor))
            - JULIANDAY(MAX(o.order_purchase_timestamp))
            AS INTEGER
        ) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency,
        ROUND(SUM(oi.price + oi.freight_value), 2) AS monetary
    FROM olist_customers c
    JOIN olist_orders o
        ON c.customer_id = o.customer_id
    JOIN olist_order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
rfm_scores AS (
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,
        CASE
            WHEN frequency >= 3 THEN 4
            WHEN frequency = 2 THEN 3
            ELSE 1
        END AS f_score,
        NTILE(4) OVER (ORDER BY monetary ASC) AS m_score
    FROM rfm_base
),
segmented_customers AS (
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        CASE
            WHEN r_score = 4 AND f_score >= 3 AND m_score = 4 THEN 'Champions'
            WHEN r_score >= 3 AND m_score >= 3 THEN 'High-Value Active'
            WHEN r_score <= 2 AND m_score >= 3 THEN 'At-Risk Big Spenders'
            WHEN r_score = 4 AND frequency = 1 THEN 'Recent One-Time Buyers'
            ELSE 'Standard / Dormant'
        END AS customer_segment
    FROM rfm_scores
)
SELECT
    customer_segment,
    COUNT(*) AS customer_count,
    ROUND((CAST(COUNT(*) AS REAL) / SUM(COUNT(*)) OVER ()) * 100.0, 2) AS customer_share_pct,
    ROUND(AVG(recency_days), 1) AS avg_recency_days,
    ROUND(AVG(frequency), 2) AS avg_frequency,
    ROUND(AVG(monetary), 2) AS avg_monetary_value,
    ROUND(SUM(monetary), 2) AS segment_total_gmv
FROM segmented_customers
GROUP BY customer_segment
ORDER BY segment_total_gmv DESC;

-- ----------------------------------------------------------------------------
-- Q15: Top 15 Sellers by Product Revenue
-- ----------------------------------------------------------------------------
-- Q15: Top 15 Sellers by Product Revenue & Fulfillment Volume
SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS orders_fulfilled,
    COUNT(*) AS items_sold,
    ROUND(SUM(oi.price), 2) AS total_product_revenue,
    ROUND(AVG(oi.price), 2) AS avg_item_price,
    RANK() OVER (ORDER BY SUM(oi.price) DESC) AS seller_revenue_rank
FROM olist_sellers s
JOIN olist_order_items oi
    ON s.seller_id = oi.seller_id
JOIN olist_orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY s.seller_id, s.seller_city, s.seller_state
ORDER BY total_product_revenue DESC
LIMIT 15;

-- ----------------------------------------------------------------------------
-- Q19: Overall Delivery Speed & On-Time Delivery Rate
-- ----------------------------------------------------------------------------
-- Q19: Overall Delivery Speed & On-Time Delivery SLA Rate
SELECT
    COUNT(*) AS delivered_orders_with_timestamps,
    SUM(CASE WHEN order_delivered_customer_date <= order_estimated_delivery_date THEN 1 ELSE 0 END) AS on_time_orders,
    SUM(CASE WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1 ELSE 0 END) AS late_orders,
    ROUND(
        (CAST(SUM(CASE WHEN order_delivered_customer_date <= order_estimated_delivery_date THEN 1 ELSE 0 END) AS REAL)
        / NULLIF(COUNT(*), 0)) * 100.0,
        2
    ) AS on_time_delivery_rate_pct,
    ROUND(AVG(JULIANDAY(order_approved_at) - JULIANDAY(order_purchase_timestamp)), 2) AS avg_approval_days,
    ROUND(AVG(JULIANDAY(order_delivered_carrier_date) - JULIANDAY(order_approved_at)), 2) AS avg_seller_handling_days,
    ROUND(AVG(JULIANDAY(order_delivered_customer_date) - JULIANDAY(order_delivered_carrier_date)), 2) AS avg_carrier_transit_days,
    ROUND(AVG(JULIANDAY(order_delivered_customer_date) - JULIANDAY(order_purchase_timestamp)), 2) AS avg_total_delivery_days
FROM olist_orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- ----------------------------------------------------------------------------
-- Q23: Payment Method Popularity & Revenue Share
-- ----------------------------------------------------------------------------
-- Q23: Payment Method Popularity & Revenue Share (Delivered Orders)
WITH valid_payments AS (
    SELECT
        op.payment_type,
        op.order_id,
        op.payment_value
    FROM olist_order_payments op
    JOIN olist_orders o
        ON op.order_id = o.order_id
    WHERE o.order_status = 'delivered'
)
SELECT
    payment_type,
    COUNT(*) AS payment_transactions,
    COUNT(DISTINCT order_id) AS unique_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS avg_payment_value,
    ROUND((SUM(payment_value) / SUM(SUM(payment_value)) OVER ()) * 100.0, 2) AS payment_share_pct
FROM valid_payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;

-- ----------------------------------------------------------------------------
-- Q28: Impact of Late Delivery on Customer Satisfaction
-- ----------------------------------------------------------------------------
-- Q28: Impact of Late Delivery on Customer Satisfaction (Review Score)
WITH order_reviews_dedup AS (
    SELECT
        order_id,
        AVG(CAST(review_score AS REAL)) AS avg_order_review_score
    FROM olist_order_reviews
    GROUP BY order_id
),
delivery_review_joined AS (
    SELECT
        CASE
            WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 'On-Time Delivery'
            ELSE 'Late Delivery'
        END AS delivery_outcome,
        r.avg_order_review_score
    FROM olist_orders o
    JOIN order_reviews_dedup r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT
    delivery_outcome,
    COUNT(*) AS reviewed_delivered_orders,
    ROUND((CAST(COUNT(*) AS REAL) / SUM(COUNT(*)) OVER ()) * 100.0, 2) AS order_share_pct,
    ROUND(AVG(avg_order_review_score), 2) AS avg_review_score,
    ROUND(
        (CAST(SUM(CASE WHEN avg_order_review_score <= 2.0 THEN 1 ELSE 0 END) AS REAL) / NULLIF(COUNT(*), 0)) * 100.0,
        2
    ) AS low_rating_1_to_2_star_pct
FROM delivery_review_joined
GROUP BY delivery_outcome
ORDER BY avg_review_score DESC;

