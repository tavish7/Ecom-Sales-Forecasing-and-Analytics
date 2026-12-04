-- 1) Daily sales
SELECT order_date, COUNT(DISTINCT order_id) AS orders, SUM(total_revenue) AS revenue
FROM `ecommerce-500921.ecom_marts.fact_sales`
GROUP BY order_date ORDER BY order_date;

-- 2) Monthly revenue
SELECT order_month, SUM(total_revenue) AS revenue, COUNT(DISTINCT order_id) AS orders
FROM `ecommerce-500921.ecom_marts.fact_sales`
GROUP BY order_month ORDER BY order_month;

-- 3) Monthly revenue with Month-over-Month growth %
WITH m AS (
  SELECT order_month, SUM(total_revenue) AS revenue
  FROM `ecommerce-500921.ecom_marts.fact_sales`
  GROUP BY order_month
)
SELECT order_month, revenue,
       LAG(revenue) OVER (ORDER BY order_month) AS prev_month_revenue,
       ROUND((revenue - LAG(revenue) OVER (ORDER BY order_month))
             / NULLIF(LAG(revenue) OVER (ORDER BY order_month), 0) * 100, 2) AS mom_growth_pct
FROM m ORDER BY order_month;


-- 4) Revenue by category
SELECT product_category, SUM(total_revenue) AS revenue, SUM(quantity) AS units
FROM `ecommerce-500921.ecom_marts.fact_sales`
GROUP BY product_category ORDER BY revenue DESC;


-- 5) Revenue by region (state)
SELECT customer_state, SUM(total_revenue) AS revenue, COUNT(DISTINCT order_id) AS orders
FROM `ecommerce-500921.ecom_marts.fact_sales`
GROUP BY customer_state ORDER BY revenue DESC;

-- 6) Average Order Value (overall)
SELECT ROUND(SUM(total_revenue) / COUNT(DISTINCT order_id), 2) AS aov
FROM `ecommerce-500921.ecom_marts.fact_sales`;


-- 7) Average Order Value by month
SELECT order_month,
       ROUND(SUM(total_revenue) / COUNT(DISTINCT order_id), 2) AS aov
FROM `ecommerce-500921.ecom_marts.fact_sales`
GROUP BY order_month ORDER BY order_month;


-- 8) Top-selling products (by units, with revenue)
SELECT product_key, product_category,
       SUM(quantity) AS units_sold, SUM(total_revenue) AS revenue
FROM `ecommerce-500921.ecom_marts.fact_sales`
GROUP BY product_key, product_category
ORDER BY units_sold DESC LIMIT 20;


-- 9) Customer repeat rate
WITH per_customer AS (
  SELECT customer_key, COUNT(DISTINCT order_id) AS order_cnt
  FROM `ecommerce-500921.ecom_marts.fact_sales`
  GROUP BY customer_key
)
SELECT COUNT(*) AS total_customers,
       COUNTIF(order_cnt > 1) AS repeat_customers,
       ROUND(COUNTIF(order_cnt > 1) / COUNT(*) * 100, 2) AS repeat_rate_pct
FROM per_customer;


-- 10) Revenue & order share by payment type
SELECT payment_type,
       COUNT(DISTINCT order_id) AS orders,
       SUM(total_revenue) AS revenue,
       ROUND(SUM(total_revenue) / SUM(SUM(total_revenue)) OVER () * 100, 2) AS revenue_share_pct
FROM `ecommerce-500921.ecom_marts.fact_sales`
GROUP BY payment_type ORDER BY revenue DESC;

-- 11) Average delivery time by state (delivered orders only)
SELECT customer_state,
       ROUND(AVG(delivery_time_days), 1) AS avg_delivery_days,
       COUNT(DISTINCT order_id) AS delivered_orders
FROM `ecommerce-500921.ecom_marts.fact_sales`
WHERE delivery_time_days IS NOT NULL
GROUP BY customer_state ORDER BY avg_delivery_days DESC;


-- 12) Late delivery rate by state
SELECT customer_state,
       COUNT(DISTINCT order_id) AS delivered_orders,
       ROUND(COUNTIF(is_late) / COUNT(*) * 100, 2) AS late_pct
FROM `ecommerce-500921.ecom_marts.fact_sales`
WHERE is_late IS NOT NULL
GROUP BY customer_state ORDER BY late_pct DESC;


-- 13) Top sellers by revenue
SELECT seller_key,
       COUNT(DISTINCT order_id) AS orders,
       SUM(quantity) AS units_sold,
       SUM(total_revenue) AS revenue
FROM `ecommerce-500921.ecom_marts.fact_sales`
GROUP BY seller_key ORDER BY revenue DESC LIMIT 20;


-- 14) New vs returning customer revenue by month
WITH first_order AS (
  SELECT customer_key, MIN(order_month) AS first_month
  FROM `ecommerce-500921.ecom_marts.fact_sales`
  GROUP BY customer_key
)
SELECT f2.order_month,
       SUM(IF(f2.order_month = fo.first_month, f2.total_revenue, 0)) AS new_customer_revenue,
       SUM(IF(f2.order_month > fo.first_month, f2.total_revenue, 0)) AS returning_customer_revenue
FROM `ecommerce-500921.ecom_marts.fact_sales` f2
JOIN first_order fo USING (customer_key)
GROUP BY f2.order_month ORDER BY f2.order_month;