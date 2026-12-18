WITH checks AS (
SELECT 'cleaned' AS layer, 'customers accepted' AS test, (SELECT count(*) FROM cleaned.customers)::numeric AS actual, 9::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'customers exceptions' AS test, (SELECT count(*) FROM cleaned.exceptions WHERE source_name='customers')::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'sellers accepted' AS test, (SELECT count(*) FROM cleaned.sellers)::numeric AS actual, 6::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'sellers exceptions' AS test, (SELECT count(*) FROM cleaned.exceptions WHERE source_name='sellers')::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'products accepted' AS test, (SELECT count(*) FROM cleaned.products)::numeric AS actual, 9::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'products exceptions' AS test, (SELECT count(*) FROM cleaned.exceptions WHERE source_name='products')::numeric AS actual, 1::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'orders accepted' AS test, (SELECT count(*) FROM cleaned.orders)::numeric AS actual, 8::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'orders exceptions' AS test, (SELECT count(*) FROM cleaned.exceptions WHERE source_name='orders')::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'order_items accepted' AS test, (SELECT count(*) FROM cleaned.order_items)::numeric AS actual, 8::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'order_items exceptions' AS test, (SELECT count(*) FROM cleaned.exceptions WHERE source_name='order_items')::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'order_reviews accepted' AS test, (SELECT count(*) FROM cleaned.order_reviews)::numeric AS actual, 3::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'order_reviews exceptions' AS test, (SELECT count(*) FROM cleaned.exceptions WHERE source_name='order_reviews')::numeric AS actual, 3::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'order_payments accepted' AS test, (SELECT count(*) FROM cleaned.order_payments)::numeric AS actual, 8::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'order_payments exceptions' AS test, (SELECT count(*) FROM cleaned.exceptions WHERE source_name='order_payments')::numeric AS actual, 1::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'State format' AS test, (SELECT count(*) FROM cleaned.customers WHERE state !~ '^[A-Z]{2}$' OR state IS NULL)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'City normalization' AS test, (SELECT count(*) FROM cleaned.customers WHERE city='Sao Paulo' AND zip_code_prefix='01054')::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'Unit conversion' AS test, (SELECT weight_g FROM cleaned.products WHERE product_id='p_103')::numeric AS actual, 400::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'Decimal comma' AS test, (SELECT price_brl FROM cleaned.products WHERE product_id='p_106')::numeric AS actual, 99.9::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'Freight repair' AS test, (SELECT freight_value FROM cleaned.order_items WHERE order_id='ord_1002')::numeric AS actual, 25::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'Chronology' AS test, (SELECT count(*) FROM cleaned.orders WHERE order_approved_at<order_purchase_timestamp OR order_delivered_customer_date<order_approved_at)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'Unknown installments' AS test, (SELECT count(*) FROM cleaned.order_payments WHERE payment_installments IS NULL)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'cleaned' AS layer, 'Rejected records' AS test, (SELECT count(*) FROM cleaned.exceptions)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'dim_customers symmetric difference' AS test, (WITH src AS (SELECT row_number() OVER (ORDER BY customer_id)::int AS customer_key, customer_id,customer_unique_id,city,state
FROM cleaned.customers
UNION ALL SELECT -1,'Unknown','Unknown','Unknown','Unknown'), dest AS (SELECT customer_key,customer_id,customer_unique_id,city,state FROM warehouse.dim_customers)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'dim_products symmetric difference' AS test, (WITH src AS (SELECT row_number() OVER (ORDER BY product_id)::int AS product_key, product_id,category_name AS product_category_name
FROM cleaned.products
UNION ALL SELECT -1,'Unknown','Unknown'), dest AS (SELECT product_key,product_id,product_category_name FROM warehouse.dim_products)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'dim_sellers symmetric difference' AS test, (WITH src AS (SELECT row_number() OVER (ORDER BY seller_id)::int AS seller_key, seller_id,seller_city,seller_state
FROM cleaned.sellers
UNION ALL SELECT -1,'Unknown','Unknown','Unknown'), dest AS (SELECT seller_key,seller_id,seller_city,seller_state FROM warehouse.dim_sellers)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'dim_date symmetric difference' AS test, (WITH src AS (WITH dates AS (
 SELECT order_purchase_timestamp::date AS dt FROM cleaned.orders
 UNION ALL SELECT review_creation_date::date FROM cleaned.order_reviews
), calendar AS (SELECT generate_series(min(dt)::timestamp,max(dt)::timestamp,interval '1 day')::date AS d FROM dates)
SELECT to_char(d,'YYYYMMDD')::int AS date_key,d AS full_date,extract(year from d)::int AS year,
 extract(quarter from d)::int AS quarter,extract(month from d)::int AS month,to_char(d,'FMMonth') AS month_name,
 extract(day from d)::int AS day,extract(isodow from d)::int AS day_of_week,to_char(d,'FMDay') AS day_name,
 extract(isodow from d)>5 AS is_weekend FROM calendar), dest AS (SELECT date_key,full_date,year,quarter,month,month_name,day,day_of_week,day_name,is_weekend FROM warehouse.dim_date)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'fact_order_items symmetric difference' AS test, (WITH src AS (SELECT x.order_id,x.order_item_id,coalesce(c.customer_key,-1) AS customer_key,
 coalesce(p.product_key,-1) AS product_key,coalesce(s.seller_key,-1) AS seller_key,
 x.price,x.freight_value,o.order_purchase_timestamp,d.date_key AS order_date_key
 FROM cleaned.order_items x
 JOIN cleaned.orders o USING(order_id)
 JOIN warehouse.dim_date d ON d.full_date=o.order_purchase_timestamp::date
 LEFT JOIN warehouse.dim_customers c ON c.customer_id=o.customer_id
 LEFT JOIN warehouse.dim_products p ON p.product_id=x.product_id
 LEFT JOIN warehouse.dim_sellers s ON s.seller_id=x.seller_id), dest AS (SELECT order_id,order_item_id,customer_key,product_key,seller_key,price,freight_value,order_purchase_timestamp,order_date_key FROM warehouse.fact_order_items)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'fact_payments symmetric difference' AS test, (WITH src AS (SELECT x.order_id,x.payment_sequential,coalesce(c.customer_key,-1) AS customer_key,
 d.date_key AS order_date_key,x.payment_type,x.payment_installments,x.payment_value
 FROM cleaned.order_payments x
 JOIN cleaned.orders o USING(order_id)
 JOIN warehouse.dim_date d ON d.full_date=o.order_purchase_timestamp::date
 LEFT JOIN warehouse.dim_customers c ON c.customer_id=o.customer_id), dest AS (SELECT order_id,payment_sequential,customer_key,order_date_key,payment_type,payment_installments,payment_value FROM warehouse.fact_payments)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'fact_reviews symmetric difference' AS test, (WITH src AS (SELECT x.review_id,x.order_id,coalesce(c.customer_key,-1) AS customer_key,d.date_key AS review_date_key,
 x.review_score,CASE WHEN x.review_score>=4 THEN 'Positive' WHEN x.review_score=3 THEN 'Neutral' ELSE 'Negative' END AS sentiment,
 x.review_comment_title,x.review_comment_message,x.review_creation_date
 FROM cleaned.order_reviews x
 JOIN cleaned.orders o USING(order_id)
 JOIN warehouse.dim_date d ON d.full_date=x.review_creation_date::date
 LEFT JOIN warehouse.dim_customers c ON c.customer_id=o.customer_id), dest AS (SELECT review_id,order_id,customer_key,review_date_key,review_score,sentiment,review_comment_title,review_comment_message,review_creation_date FROM warehouse.fact_reviews)
 SELECT count(*) FROM ((TABLE src EXCEPT ALL TABLE dest) UNION ALL (TABLE dest EXCEPT ALL TABLE src)) delta)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'dim_customers rows' AS test, (SELECT count(*) FROM warehouse.dim_customers)::numeric AS actual, 10::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'dim_products rows' AS test, (SELECT count(*) FROM warehouse.dim_products)::numeric AS actual, 10::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'dim_sellers rows' AS test, (SELECT count(*) FROM warehouse.dim_sellers)::numeric AS actual, 7::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'fact_order_items rows' AS test, (SELECT count(*) FROM warehouse.fact_order_items)::numeric AS actual, 7::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'fact_payments rows' AS test, (SELECT count(*) FROM warehouse.fact_payments)::numeric AS actual, 7::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'fact_reviews rows' AS test, (SELECT count(*) FROM warehouse.fact_reviews)::numeric AS actual, 3::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'Continuous calendar' AS test, (SELECT max(full_date)-min(full_date)+1-count(*) FROM warehouse.dim_date)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'Item grain' AS test, (SELECT count(*)-count(DISTINCT(order_id,order_item_id)) FROM warehouse.fact_order_items)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'Unknown products' AS test, (SELECT count(*) FROM warehouse.fact_order_items WHERE product_key=-1)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'warehouse' AS layer, 'Unknown customers in payments' AS test, (SELECT count(*) FROM warehouse.fact_payments WHERE customer_key=-1)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Sales total' AS test, (SELECT sum(total_order_item_value) FROM analytics.vw_sales_performance)::numeric AS actual, 3672.2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Payment total' AS test, (SELECT sum(payment_value) FROM analytics.vw_payment_analysis)::numeric AS actual, 3680.2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Review score sum' AS test, (SELECT sum(review_score) FROM analytics.vw_customer_reviews)::numeric AS actual, 10::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Orders with items' AS test, (SELECT count(DISTINCT order_id) FROM analytics.vw_sales_performance)::numeric AS actual, 5::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Excluded child rows' AS test, (SELECT count(*) FROM analytics.vw_unmatched_orders)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Unbalanced orders' AS test, (SELECT count(*) FROM analytics.vw_reconciliation WHERE difference<>0)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Matched orders' AS test, (SELECT count(*) FROM analytics.vw_reconciliation WHERE difference=0)::numeric AS actual, 4::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Order 1001 shortfall' AS test, (SELECT difference FROM analytics.vw_reconciliation WHERE order_id='ord_1001')::numeric AS actual, -10::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Order 1004 payment' AS test, (SELECT difference FROM analytics.vw_reconciliation WHERE order_id='ord_1004')::numeric AS actual, 18::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Excluded rows baseline' AS test, (SELECT count(*) FROM analytics.vw_unmatched_orders)::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics' AS layer, 'Net payment difference' AS test, (SELECT sum(difference) FROM analytics.vw_reconciliation)::numeric AS actual, 8::numeric AS expected, 'FAIL' AS severity
), results AS (SELECT layer,test,actual,expected, CASE WHEN actual IS NOT DISTINCT FROM expected THEN 'PASS' ELSE severity END AS status FROM checks)
SELECT *,count(*) FILTER(WHERE status='FAIL') OVER() AS failures,count(*) FILTER(WHERE status='WARN') OVER() AS warnings FROM results ORDER BY status DESC,layer,test;
