-- 1. orders → ecom_staging.stg_orders
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_orders` AS
SELECT
  order_id,
  customer_id,
  LOWER(TRIM(order_status))                              AS order_status,

  SAFE_CAST(order_purchase_timestamp AS TIMESTAMP)       AS order_purchase_ts,
  SAFE_CAST(order_approved_at AS TIMESTAMP)              AS order_approved_ts,
  SAFE_CAST(order_delivered_carrier_date AS TIMESTAMP)  AS order_delivered_carrier_ts,
  SAFE_CAST(order_delivered_customer_date AS TIMESTAMP) AS order_delivered_customer_ts,
  SAFE_CAST(order_estimated_delivery_date AS TIMESTAMP) AS order_estimated_delivery_ts,

  DATE(SAFE_CAST(order_purchase_timestamp AS TIMESTAMP))                     AS order_date,
  DATE_TRUNC(DATE(SAFE_CAST(order_purchase_timestamp AS TIMESTAMP)), MONTH)  AS order_month,

  -- delivery performance (NULL when not delivered)
  TIMESTAMP_DIFF(SAFE_CAST(order_delivered_customer_date AS TIMESTAMP),
                 SAFE_CAST(order_purchase_timestamp AS TIMESTAMP), DAY)      AS delivery_days,
  TIMESTAMP_DIFF(SAFE_CAST(order_estimated_delivery_date AS TIMESTAMP),
                 SAFE_CAST(order_purchase_timestamp AS TIMESTAMP), DAY)      AS estimated_days,
  TIMESTAMP_DIFF(SAFE_CAST(order_delivered_customer_date AS TIMESTAMP),
                 SAFE_CAST(order_estimated_delivery_date AS TIMESTAMP), DAY) AS delivery_delay_days,
  CASE
    WHEN SAFE_CAST(order_delivered_customer_date AS TIMESTAMP) IS NULL THEN NULL
    WHEN SAFE_CAST(order_delivered_customer_date AS TIMESTAMP)
       > SAFE_CAST(order_estimated_delivery_date AS TIMESTAMP) THEN TRUE
    ELSE FALSE
  END                                                                       AS is_late,
  TIMESTAMP_DIFF(SAFE_CAST(order_approved_at AS TIMESTAMP),
                 SAFE_CAST(order_purchase_timestamp AS TIMESTAMP), HOUR)     AS approval_lag_hours
FROM `ecommerce-500921.ecom.olist_orders_dataset`
WHERE order_id IS NOT NULL;


-- 2. order_items → ecom_staging.stg_order_items (+ per‑product summary)
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_order_items` AS
SELECT
  order_id,
  SAFE_CAST(order_item_id AS INT64)              AS item_seq,
  product_id,
  seller_id,
  SAFE_CAST(shipping_limit_date AS TIMESTAMP)    AS shipping_limit_ts,
  ROUND(SAFE_CAST(price AS NUMERIC), 2)          AS price,
  ROUND(SAFE_CAST(freight_value AS NUMERIC), 2)  AS freight_value,
  ROUND(SAFE_CAST(price AS NUMERIC) + SAFE_CAST(freight_value AS NUMERIC), 2) AS item_total
FROM `ecommerce-500921.ecom.olist_order_items_dataset`
WHERE order_id IS NOT NULL
  AND SAFE_CAST(price AS NUMERIC) >= 0;


-- order × product grain (gives a real Quantity column)
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_order_product_summary` AS
SELECT
  order_id,
  product_id,
  ANY_VALUE(seller_id)         AS seller_id,
  COUNT(*)                     AS quantity,
  ROUND(AVG(price), 2)         AS unit_price,
  ROUND(SUM(price), 2)         AS product_revenue,
  ROUND(SUM(freight_value), 2) AS product_freight,
  ROUND(SUM(item_total), 2)    AS product_total_revenue
FROM `ecommerce-500921.ecom_staging.stg_order_items`
GROUP BY order_id, product_id;


-- 3. order_payments → ecom_staging.stg_order_payments (+ per‑order rollup)
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_order_payments` AS
SELECT
  order_id,
  SAFE_CAST(payment_sequential AS INT64) AS payment_sequential,
  CASE LOWER(TRIM(payment_type))
    WHEN 'not_defined' THEN 'unknown' ELSE LOWER(TRIM(payment_type))
  END                                    AS payment_type,
  GREATEST(COALESCE(SAFE_CAST(payment_installments AS INT64), 1), 1) AS payment_installments,
  ROUND(SAFE_CAST(payment_value AS NUMERIC), 2) AS payment_value
FROM `ecommerce-500921.ecom.olist_order_payments_dataset`
WHERE order_id IS NOT NULL;


CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_payments_by_order` AS
WITH ranked AS (
  SELECT order_id, payment_type, payment_value, payment_installments,
         ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY payment_value DESC) AS rn
  FROM `ecommerce-500921.ecom_staging.stg_order_payments`
)
SELECT
  order_id,
  ROUND(SUM(payment_value), 2)        AS total_payment_value,
  MAX(payment_installments)           AS max_installments,
  COUNT(*)                            AS payment_count,
  ANY_VALUE(IF(rn = 1, payment_type, NULL)) AS primary_payment_type
FROM ranked
GROUP BY order_id;


-- 4. products + translation → ecom_staging.stg_products
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_category_translation` AS
SELECT
  string_field_0 AS product_category_name,
  string_field_1 AS product_category_name_english
FROM `ecommerce-500921.ecom.product_category_name_translation`
WHERE string_field_0 <> 'product_category_name'      -- remove header-as-data row
UNION ALL SELECT 'pc_gamer', 'pc_gamer'
UNION ALL SELECT 'portateis_cozinha_e_preparadores_de_alimentos', 'kitchen_portable_food_preparators';

CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_products` AS
SELECT
  p.product_id,
  COALESCE(NULLIF(TRIM(p.product_category_name), ''), 'unknown') AS category_pt,
  COALESCE(t.product_category_name_english, 'unknown')           AS product_category,
  SAFE_CAST(p.product_name_lenght AS INT64)        AS product_name_length,
  SAFE_CAST(p.product_description_lenght AS INT64) AS product_description_length,
  SAFE_CAST(p.product_photos_qty AS INT64)         AS product_photos_qty,
  SAFE_CAST(p.product_weight_g AS NUMERIC)         AS product_weight_g,
  SAFE_CAST(p.product_length_cm AS NUMERIC)        AS product_length_cm,
  SAFE_CAST(p.product_height_cm AS NUMERIC)        AS product_height_cm,
  SAFE_CAST(p.product_width_cm AS NUMERIC)         AS product_width_cm,
  SAFE_CAST(p.product_length_cm AS NUMERIC)
    * SAFE_CAST(p.product_height_cm AS NUMERIC)
    * SAFE_CAST(p.product_width_cm AS NUMERIC)     AS product_volume_cm3
FROM `ecommerce-500921.ecom.olist_products_dataset` p
LEFT JOIN `ecommerce-500921.ecom_staging.stg_category_translation` t
  ON TRIM(p.product_category_name) = t.product_category_name;


-- 5. customers → ecom_staging.stg_customers
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_customers` AS
SELECT
  customer_id,
  customer_unique_id,
  LPAD(CAST(customer_zip_code_prefix AS STRING), 5, '0') AS customer_zip_prefix,
  TRIM(REGEXP_REPLACE(
    REGEXP_REPLACE(NORMALIZE(LOWER(customer_city), NFD), r"\p{Mn}", ""),
    r"\s+", " "))                                        AS customer_city,
  UPPER(TRIM(customer_state))                            AS customer_state
FROM `ecommerce-500921.ecom.olist_customers_dataset`
WHERE customer_id IS NOT NULL;


-- 6. sellers → ecom_staging.stg_sellers
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_sellers` AS
SELECT
  seller_id,
  LPAD(CAST(seller_zip_code_prefix AS STRING), 5, '0') AS seller_zip_prefix,
  TRIM(REGEXP_REPLACE(
    REGEXP_REPLACE(NORMALIZE(LOWER(seller_city), NFD), r"\p{Mn}", ""),
    r"\s+", " "))                                      AS seller_city,
  UPPER(TRIM(seller_state))                            AS seller_state
FROM `ecommerce-500921.ecom.olist_sellers_dataset`
WHERE seller_id IS NOT NULL;

-- 7. geolocation → ecom_staging.stg_geolocation (dedupe + drop geo outliers)
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_staging.stg_geolocation` AS
WITH cleaned AS (
  SELECT
    LPAD(CAST(geolocation_zip_code_prefix AS STRING), 5, '0') AS zip_prefix,
    SAFE_CAST(geolocation_lat AS FLOAT64) AS lat,
    SAFE_CAST(geolocation_lng AS FLOAT64) AS lng,
    TRIM(REGEXP_REPLACE(
      REGEXP_REPLACE(NORMALIZE(LOWER(geolocation_city), NFD), r"\p{Mn}", ""),
      r"\s+", " "))                       AS city,
    UPPER(TRIM(geolocation_state))        AS state
  FROM `ecommerce-500921.ecom.olist_geolocation_datase`
  WHERE SAFE_CAST(geolocation_lat AS FLOAT64) BETWEEN -34 AND 6
    AND SAFE_CAST(geolocation_lng AS FLOAT64) BETWEEN -74 AND -34
)
SELECT
  zip_prefix,
  AVG(lat) AS lat,
  AVG(lng) AS lng,
  APPROX_TOP_COUNT(city, 1)[OFFSET(0)].value  AS city,
  APPROX_TOP_COUNT(state, 1)[OFFSET(0)].value AS state
FROM cleaned
GROUP BY zip_prefix;



-- 8. Star schema → ecom_marts
-- DATE dimension
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_marts.dim_date` AS
SELECT
  d AS date_key,
  EXTRACT(YEAR FROM d) AS year, EXTRACT(QUARTER FROM d) AS quarter,
  EXTRACT(MONTH FROM d) AS month, FORMAT_DATE('%Y-%m', d) AS year_month,
  EXTRACT(DAY FROM d) AS day, FORMAT_DATE('%A', d) AS weekday_name,
  EXTRACT(DAYOFWEEK FROM d) IN (1,7) AS is_weekend
FROM UNNEST(GENERATE_DATE_ARRAY('2016-01-01','2018-12-31')) AS d;

-- CUSTOMER dimension (one row per real customer)
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_marts.dim_customer` AS
SELECT
  customer_unique_id              AS customer_key,
  ANY_VALUE(customer_city)        AS customer_city,
  ANY_VALUE(customer_state)       AS customer_state,
  ANY_VALUE(customer_zip_prefix)  AS customer_zip_prefix
FROM `ecommerce-500921.ecom_staging.stg_customers`
GROUP BY customer_unique_id;

-- PRODUCT dimension
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_marts.dim_product` AS
SELECT product_id AS product_key, product_category, category_pt,
       product_weight_g, product_volume_cm3, product_photos_qty
FROM `ecommerce-500921.ecom_staging.stg_products`;

-- SELLER dimension
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_marts.dim_seller` AS
SELECT seller_id AS seller_key, seller_city, seller_state, seller_zip_prefix
FROM `ecommerce-500921.ecom_staging.stg_sellers`;

-- FACT (order-item grain)
CREATE OR REPLACE TABLE `ecommerce-500921.ecom_marts.fact_sales` AS
SELECT
  oi.order_id,
  oi.item_seq,
  o.order_date,
  o.order_month,
  c.customer_unique_id     AS customer_key,
  oi.product_id            AS product_key,
  oi.seller_id             AS seller_key,
  c.customer_city, c.customer_state,
  p.product_category,
  oi.price,
  oi.freight_value,
  oi.item_total            AS total_revenue,
  1                        AS quantity,
  pay.primary_payment_type AS payment_type,
  pay.max_installments,
  o.order_status,
  o.delivery_days          AS delivery_time_days,
  o.is_late
FROM `ecommerce-500921.ecom_staging.stg_order_items` oi
JOIN `ecommerce-500921.ecom_staging.stg_orders` o        USING (order_id)
JOIN `ecommerce-500921.ecom_staging.stg_customers` c     ON o.customer_id = c.customer_id
LEFT JOIN `ecommerce-500921.ecom_staging.stg_products` p ON oi.product_id = p.product_id
LEFT JOIN `ecommerce-500921.ecom_staging.stg_payments_by_order` pay ON o.order_id = pay.order_id
WHERE o.order_status NOT IN ('canceled','unavailable');