DO $$ DECLARE problems text; BEGIN
 SELECT string_agg(test, ', ') INTO problems FROM (
SELECT 'warehouse_build' AS layer, 'dim_customers symmetric difference' AS test, (WITH src AS (SELECT row_number() OVER (ORDER BY customer_id)::int AS customer_key, customer_id,customer_unique_id,city,state
FROM cleaned_build.customers
UNION ALL SELECT -1,'Unknown','Unknown','Unknown','Unknown'), dest AS (SELECT customer_key,customer_id,customer_unique_id,city,state FROM warehouse_build.dim_customers)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'dim_products symmetric difference' AS test, (WITH src AS (SELECT row_number() OVER (ORDER BY product_id)::int AS product_key, product_id,category_name AS product_category_name
FROM cleaned_build.products
UNION ALL SELECT -1,'Unknown','Unknown'), dest AS (SELECT product_key,product_id,product_category_name FROM warehouse_build.dim_products)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'dim_sellers symmetric difference' AS test, (WITH src AS (SELECT row_number() OVER (ORDER BY seller_id)::int AS seller_key, seller_id,seller_city,seller_state
FROM cleaned_build.sellers
UNION ALL SELECT -1,'Unknown','Unknown','Unknown'), dest AS (SELECT seller_key,seller_id,seller_city,seller_state FROM warehouse_build.dim_sellers)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'dim_date symmetric difference' AS test, (WITH src AS (WITH dates AS (
 SELECT order_purchase_timestamp::date AS dt FROM cleaned_build.orders
 UNION ALL SELECT review_creation_date::date FROM cleaned_build.order_reviews
), calendar AS (SELECT generate_series(min(dt)::timestamp,max(dt)::timestamp,interval '1 day')::date AS d FROM dates)
SELECT to_char(d,'YYYYMMDD')::int AS date_key,d AS full_date,extract(year from d)::int AS year,
 extract(quarter from d)::int AS quarter,extract(month from d)::int AS month,to_char(d,'FMMonth') AS month_name,
 extract(day from d)::int AS day,extract(isodow from d)::int AS day_of_week,to_char(d,'FMDay') AS day_name,
 extract(isodow from d)>5 AS is_weekend FROM calendar), dest AS (SELECT date_key,full_date,year,quarter,month,month_name,day,day_of_week,day_name,is_weekend FROM warehouse_build.dim_date)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'fact_order_items symmetric difference' AS test, (WITH src AS (SELECT x.order_id,x.order_item_id,coalesce(c.customer_key,-1) AS customer_key,
 coalesce(p.product_key,-1) AS product_key,coalesce(s.seller_key,-1) AS seller_key,
 x.price,x.freight_value,o.order_purchase_timestamp,d.date_key AS order_date_key
 FROM cleaned_build.order_items x
 JOIN cleaned_build.orders o USING(order_id)
 JOIN warehouse_build.dim_date d ON d.full_date=o.order_purchase_timestamp::date
 LEFT JOIN warehouse_build.dim_customers c ON c.customer_id=o.customer_id
 LEFT JOIN warehouse_build.dim_products p ON p.product_id=x.product_id
 LEFT JOIN warehouse_build.dim_sellers s ON s.seller_id=x.seller_id), dest AS (SELECT order_id,order_item_id,customer_key,product_key,seller_key,price,freight_value,order_purchase_timestamp,order_date_key FROM warehouse_build.fact_order_items)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'fact_payments symmetric difference' AS test, (WITH src AS (SELECT x.order_id,x.payment_sequential,coalesce(c.customer_key,-1) AS customer_key,
 d.date_key AS order_date_key,x.payment_type,x.payment_installments,x.payment_value
 FROM cleaned_build.order_payments x
 JOIN cleaned_build.orders o USING(order_id)
 JOIN warehouse_build.dim_date d ON d.full_date=o.order_purchase_timestamp::date
 LEFT JOIN warehouse_build.dim_customers c ON c.customer_id=o.customer_id), dest AS (SELECT order_id,payment_sequential,customer_key,order_date_key,payment_type,payment_installments,payment_value FROM warehouse_build.fact_payments)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'fact_reviews symmetric difference' AS test, (WITH src AS (SELECT x.review_id,x.order_id,coalesce(c.customer_key,-1) AS customer_key,d.date_key AS review_date_key,
 x.review_score,CASE WHEN x.review_score>=4 THEN 'Positive' WHEN x.review_score=3 THEN 'Neutral' ELSE 'Negative' END AS sentiment,
 x.review_comment_title,x.review_comment_message,x.review_creation_date
 FROM cleaned_build.order_reviews x
 JOIN cleaned_build.orders o USING(order_id)
 JOIN warehouse_build.dim_date d ON d.full_date=x.review_creation_date::date
 LEFT JOIN warehouse_build.dim_customers c ON c.customer_id=o.customer_id), dest AS (SELECT review_id,order_id,customer_key,review_date_key,review_score,sentiment,review_comment_title,review_comment_message,review_creation_date FROM warehouse_build.fact_reviews)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'dim_customers rows' AS test, (SELECT count(*) FROM warehouse_build.dim_customers)::numeric AS actual, 10::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'dim_products rows' AS test, (SELECT count(*) FROM warehouse_build.dim_products)::numeric AS actual, 10::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'dim_sellers rows' AS test, (SELECT count(*) FROM warehouse_build.dim_sellers)::numeric AS actual, 7::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'fact_order_items rows' AS test, (SELECT count(*) FROM warehouse_build.fact_order_items)::numeric AS actual, 7::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'fact_payments rows' AS test, (SELECT count(*) FROM warehouse_build.fact_payments)::numeric AS actual, 7::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'fact_reviews rows' AS test, (SELECT count(*) FROM warehouse_build.fact_reviews)::numeric AS actual, 3::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'Continuous calendar' AS test, (SELECT max(full_date)-min(full_date)+1-count(*) FROM warehouse_build.dim_date)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'Item grain' AS test, (SELECT count(*)-count(DISTINCT(order_id,order_item_id)) FROM warehouse_build.fact_order_items)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'Unknown products' AS test, (SELECT count(*) FROM warehouse_build.fact_order_items WHERE product_key=-1)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'warehouse_build' AS layer, 'Unknown customers in payments' AS test, (SELECT count(*) FROM warehouse_build.fact_payments WHERE customer_key=-1)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
 ) checks WHERE actual IS DISTINCT FROM expected AND severity='FAIL';
 IF problems IS NOT NULL THEN RAISE EXCEPTION 'warehouse_build failed: %',problems; END IF;
END $$;
