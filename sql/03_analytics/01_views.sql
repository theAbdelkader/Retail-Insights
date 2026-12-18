CREATE VIEW analytics_build.vw_customer_reviews AS
 SELECT fr.fact_review_key,
    fr.review_id,
    fr.order_id,
    fr.review_creation_date,
    d.full_date AS review_date,
    d.year AS review_year,
    d.month_name AS review_month_name,
    c.customer_id,
    c.city AS customer_city,
    c.state AS customer_state,
    fr.review_score,
    fr.sentiment,
    fr.review_comment_title,
    fr.review_comment_message
   FROM ((warehouse_build.fact_reviews fr
     LEFT JOIN warehouse_build.dim_date d ON ((fr.review_date_key = d.date_key)))
     LEFT JOIN warehouse_build.dim_customers c ON ((fr.customer_key = c.customer_key)));

CREATE VIEW analytics_build.vw_payment_analysis AS
 SELECT fp.fact_payment_key,
    fp.order_id,
    fp.payment_sequential,
    d.full_date AS payment_date,
    d.year AS payment_year,
    d.month_name AS payment_month_name,
    c.customer_id,
    c.city AS customer_city,
    c.state AS customer_state,
    fp.payment_type,
    fp.payment_installments,
    fp.payment_value
   FROM ((warehouse_build.fact_payments fp
     LEFT JOIN warehouse_build.dim_date d ON ((fp.order_date_key = d.date_key)))
     LEFT JOIN warehouse_build.dim_customers c ON ((fp.customer_key = c.customer_key)));

CREATE VIEW analytics_build.vw_sales_performance AS
 SELECT f.order_id,
    f.order_item_id,
    f.order_purchase_timestamp,
    d.full_date AS order_date,
    d.year AS order_year,
    d.quarter AS order_quarter,
    d.month AS order_month,
    d.month_name AS order_month_name,
    d.day_name AS order_day_name,
    d.is_weekend,
    c.customer_id,
    c.customer_unique_id,
    c.city AS customer_city,
    c.state AS customer_state,
    p.product_id,
    p.product_category_name,
    s.seller_id,
    s.seller_city,
    s.seller_state,
    f.price AS item_price,
    f.freight_value AS shipping_cost,
    (f.price + f.freight_value) AS total_order_item_value
   FROM ((((warehouse_build.fact_order_items f
     LEFT JOIN warehouse_build.dim_date d ON ((f.order_date_key = d.date_key)))
     LEFT JOIN warehouse_build.dim_customers c ON ((f.customer_key = c.customer_key)))
     LEFT JOIN warehouse_build.dim_products p ON ((f.product_key = p.product_key)))
     LEFT JOIN warehouse_build.dim_sellers s ON ((f.seller_key = s.seller_key)));

CREATE VIEW analytics_build.vw_unmatched_orders AS
 SELECT 'item'::text AS source_name,x.order_id,x.order_item_id AS line_number,x.price+x.freight_value AS amount
 FROM cleaned_build.order_items x LEFT JOIN cleaned_build.orders o USING(order_id) WHERE o.order_id IS NULL
 UNION ALL SELECT 'payment',x.order_id,x.payment_sequential,x.payment_value
 FROM cleaned_build.order_payments x LEFT JOIN cleaned_build.orders o USING(order_id) WHERE o.order_id IS NULL;
CREATE VIEW analytics_build.vw_reconciliation AS
 WITH sales AS (SELECT order_id,sum(total_order_item_value) gross FROM analytics_build.vw_sales_performance GROUP BY order_id),
 payments AS (SELECT order_id,sum(payment_value) paid FROM analytics_build.vw_payment_analysis GROUP BY order_id)
 SELECT order_id,gross,paid,coalesce(paid,0)-coalesce(gross,0) AS difference FROM sales FULL JOIN payments USING(order_id);
