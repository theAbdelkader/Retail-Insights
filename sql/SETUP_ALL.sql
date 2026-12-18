BEGIN;
 CREATE SCHEMA IF NOT EXISTS ops;
 CREATE TABLE IF NOT EXISTS ops.runs (
 run_id bigint generated always as identity primary key, started_at timestamptz default clock_timestamp(),
 finished_at timestamptz, status text not null check(status in ('running','failed','published')));
 CREATE UNIQUE INDEX IF NOT EXISTS single_run ON ops.runs(status) WHERE status='running';

CREATE SCHEMA cleaned;
CREATE SCHEMA warehouse;
CREATE SCHEMA analytics;
CREATE TABLE cleaned.exceptions(source_name text NOT NULL, record_id text, reason text NOT NULL);
CREATE TABLE cleaned.customers(customer_id text PRIMARY KEY,customer_unique_id text NOT NULL,zip_code_prefix varchar(5),city text,state varchar(2),created_at timestamp);
CREATE TABLE cleaned.sellers(seller_id text PRIMARY KEY,seller_zip_code_prefix varchar(5),seller_city text,seller_state varchar(2));
CREATE TABLE cleaned.products(product_id text PRIMARY KEY,category_name text NOT NULL,price_brl numeric(12,2) CHECK(price_brl>=0),weight_g integer CHECK(weight_g>0),dimensions_cm text);
CREATE TABLE cleaned.orders(order_id text PRIMARY KEY,customer_id text NOT NULL,order_status text NOT NULL,order_purchase_timestamp timestamp NOT NULL,order_approved_at timestamp,order_delivered_customer_date timestamp);
CREATE TABLE cleaned.order_items(order_id text,order_item_id int CHECK(order_item_id>0),product_id text NOT NULL,seller_id text NOT NULL,price numeric(12,2) NOT NULL CHECK(price>=0),freight_value numeric(12,2) NOT NULL CHECK(freight_value>=0),PRIMARY KEY(order_id,order_item_id));
CREATE TABLE cleaned.order_payments(order_id text,payment_sequential int CHECK(payment_sequential>0),payment_type text NOT NULL,payment_installments int CHECK(payment_installments>0),payment_value numeric(12,2) NOT NULL CHECK(payment_value>=0),PRIMARY KEY(order_id,payment_sequential));
CREATE TABLE cleaned.order_reviews(review_id text PRIMARY KEY,order_id text NOT NULL,review_score int NOT NULL CHECK(review_score BETWEEN 1 AND 5),review_comment_title text,review_comment_message text,review_creation_date timestamp NOT NULL);
CREATE TABLE warehouse.dim_customers (
    customer_key integer PRIMARY KEY,
    customer_id character varying(100) NOT NULL UNIQUE,
    customer_unique_id character varying(100),
    city character varying(100),
    state character varying(20)
);
CREATE TABLE warehouse.dim_products (
    product_key integer PRIMARY KEY,
    product_id character varying(50) NOT NULL UNIQUE,
    product_category_name character varying(100)
);
CREATE TABLE warehouse.dim_sellers (
    seller_key integer PRIMARY KEY,
    seller_id character varying(50) NOT NULL UNIQUE,
    seller_city character varying(100),
    seller_state character varying(20)
);
CREATE TABLE warehouse.dim_date (
    date_key integer PRIMARY KEY,
    full_date date NOT NULL UNIQUE,
    year integer,
    quarter integer,
    month integer,
    month_name character varying(20),
    day integer,
    day_of_week integer,
    day_name character varying(20),
    is_weekend boolean
);
CREATE TABLE warehouse.fact_order_items (
    fact_order_item_key integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id text NOT NULL,
    order_item_id integer NOT NULL,
    customer_key integer NOT NULL REFERENCES warehouse.dim_customers,
    product_key integer NOT NULL REFERENCES warehouse.dim_products,
    seller_key integer NOT NULL REFERENCES warehouse.dim_sellers,
    price numeric(12,2) NOT NULL,
    freight_value numeric(12,2) NOT NULL,
    order_purchase_timestamp timestamp without time zone NOT NULL,
    order_date_key integer NOT NULL REFERENCES warehouse.dim_date,
    UNIQUE (order_id,order_item_id)
);
CREATE TABLE warehouse.fact_payments (
    fact_payment_key integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id text NOT NULL,
    payment_sequential integer NOT NULL,
    customer_key integer NOT NULL REFERENCES warehouse.dim_customers,
    order_date_key integer NOT NULL REFERENCES warehouse.dim_date,
    payment_type character varying(50) NOT NULL,
    payment_installments integer,
    payment_value numeric(12,2) NOT NULL,
    UNIQUE (order_id,payment_sequential)
);
CREATE TABLE warehouse.fact_reviews (
    fact_review_key integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    review_id character varying(100) NOT NULL,
    order_id text NOT NULL,
    customer_key integer NOT NULL REFERENCES warehouse.dim_customers,
    review_date_key integer NOT NULL REFERENCES warehouse.dim_date,
    review_score integer NOT NULL,
    sentiment character varying(20) NOT NULL,
    review_comment_title text,
    review_comment_message text,
    review_creation_date timestamp without time zone NOT NULL,
    UNIQUE (review_id)
);
CREATE INDEX ON warehouse.fact_order_items(customer_key);
CREATE INDEX ON warehouse.fact_order_items(product_key);
CREATE INDEX ON warehouse.fact_order_items(seller_key);
CREATE INDEX ON warehouse.fact_order_items(order_date_key);
CREATE INDEX ON warehouse.fact_payments(customer_key);
CREATE INDEX ON warehouse.fact_payments(order_date_key);
CREATE INDEX ON warehouse.fact_reviews(customer_key);
CREATE INDEX ON warehouse.fact_reviews(review_date_key);
ANALYZE warehouse.dim_customers;
ANALYZE warehouse.dim_products;
ANALYZE warehouse.dim_sellers;
ANALYZE warehouse.dim_date;
ANALYZE warehouse.fact_order_items;
ANALYZE warehouse.fact_payments;
ANALYZE warehouse.fact_reviews;
CREATE VIEW analytics.vw_customer_reviews AS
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
   FROM ((warehouse.fact_reviews fr
     LEFT JOIN warehouse.dim_date d ON ((fr.review_date_key = d.date_key)))
     LEFT JOIN warehouse.dim_customers c ON ((fr.customer_key = c.customer_key)));

CREATE VIEW analytics.vw_payment_analysis AS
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
   FROM ((warehouse.fact_payments fp
     LEFT JOIN warehouse.dim_date d ON ((fp.order_date_key = d.date_key)))
     LEFT JOIN warehouse.dim_customers c ON ((fp.customer_key = c.customer_key)));

CREATE VIEW analytics.vw_sales_performance AS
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
   FROM ((((warehouse.fact_order_items f
     LEFT JOIN warehouse.dim_date d ON ((f.order_date_key = d.date_key)))
     LEFT JOIN warehouse.dim_customers c ON ((f.customer_key = c.customer_key)))
     LEFT JOIN warehouse.dim_products p ON ((f.product_key = p.product_key)))
     LEFT JOIN warehouse.dim_sellers s ON ((f.seller_key = s.seller_key)));

CREATE VIEW analytics.vw_unmatched_orders AS
 SELECT 'item'::text AS source_name,x.order_id,x.order_item_id AS line_number,x.price+x.freight_value AS amount
 FROM cleaned.order_items x LEFT JOIN cleaned.orders o USING(order_id) WHERE o.order_id IS NULL
 UNION ALL SELECT 'payment',x.order_id,x.payment_sequential,x.payment_value
 FROM cleaned.order_payments x LEFT JOIN cleaned.orders o USING(order_id) WHERE o.order_id IS NULL;
CREATE VIEW analytics.vw_reconciliation AS
 WITH sales AS (SELECT order_id,sum(total_order_item_value) gross FROM analytics.vw_sales_performance GROUP BY order_id),
 payments AS (SELECT order_id,sum(payment_value) paid FROM analytics.vw_payment_analysis GROUP BY order_id)
 SELECT order_id,gross,paid,coalesce(paid,0)-coalesce(gross,0) AS difference FROM sales FULL JOIN payments USING(order_id);
COMMIT;
