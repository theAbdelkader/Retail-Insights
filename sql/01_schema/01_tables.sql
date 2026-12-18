CREATE SCHEMA cleaned_build;
CREATE SCHEMA warehouse_build;
CREATE SCHEMA analytics_build;
CREATE TABLE cleaned_build.exceptions(source_name text NOT NULL, record_id text, reason text NOT NULL);
CREATE TABLE cleaned_build.customers(customer_id text PRIMARY KEY,customer_unique_id text NOT NULL,zip_code_prefix varchar(5),city text,state varchar(2),created_at timestamp);
CREATE TABLE cleaned_build.sellers(seller_id text PRIMARY KEY,seller_zip_code_prefix varchar(5),seller_city text,seller_state varchar(2));
CREATE TABLE cleaned_build.products(product_id text PRIMARY KEY,category_name text NOT NULL,price_brl numeric(12,2) CHECK(price_brl>=0),weight_g integer CHECK(weight_g>0),dimensions_cm text);
CREATE TABLE cleaned_build.orders(order_id text PRIMARY KEY,customer_id text NOT NULL,order_status text NOT NULL,order_purchase_timestamp timestamp NOT NULL,order_approved_at timestamp,order_delivered_customer_date timestamp);
CREATE TABLE cleaned_build.order_items(order_id text,order_item_id int CHECK(order_item_id>0),product_id text NOT NULL,seller_id text NOT NULL,price numeric(12,2) NOT NULL CHECK(price>=0),freight_value numeric(12,2) NOT NULL CHECK(freight_value>=0),PRIMARY KEY(order_id,order_item_id));
CREATE TABLE cleaned_build.order_payments(order_id text,payment_sequential int CHECK(payment_sequential>0),payment_type text NOT NULL,payment_installments int CHECK(payment_installments>0),payment_value numeric(12,2) NOT NULL CHECK(payment_value>=0),PRIMARY KEY(order_id,payment_sequential));
CREATE TABLE cleaned_build.order_reviews(review_id text PRIMARY KEY,order_id text NOT NULL,review_score int NOT NULL CHECK(review_score BETWEEN 1 AND 5),review_comment_title text,review_comment_message text,review_creation_date timestamp NOT NULL);
CREATE TABLE warehouse_build.dim_customers (
    customer_key integer PRIMARY KEY,
    customer_id character varying(100) NOT NULL UNIQUE,
    customer_unique_id character varying(100),
    city character varying(100),
    state character varying(20)
);
CREATE TABLE warehouse_build.dim_products (
    product_key integer PRIMARY KEY,
    product_id character varying(50) NOT NULL UNIQUE,
    product_category_name character varying(100)
);
CREATE TABLE warehouse_build.dim_sellers (
    seller_key integer PRIMARY KEY,
    seller_id character varying(50) NOT NULL UNIQUE,
    seller_city character varying(100),
    seller_state character varying(20)
);
CREATE TABLE warehouse_build.dim_date (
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
CREATE TABLE warehouse_build.fact_order_items (
    fact_order_item_key integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id text NOT NULL,
    order_item_id integer NOT NULL,
    customer_key integer NOT NULL REFERENCES warehouse_build.dim_customers,
    product_key integer NOT NULL REFERENCES warehouse_build.dim_products,
    seller_key integer NOT NULL REFERENCES warehouse_build.dim_sellers,
    price numeric(12,2) NOT NULL,
    freight_value numeric(12,2) NOT NULL,
    order_purchase_timestamp timestamp without time zone NOT NULL,
    order_date_key integer NOT NULL REFERENCES warehouse_build.dim_date,
    UNIQUE (order_id,order_item_id)
);
CREATE TABLE warehouse_build.fact_payments (
    fact_payment_key integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id text NOT NULL,
    payment_sequential integer NOT NULL,
    customer_key integer NOT NULL REFERENCES warehouse_build.dim_customers,
    order_date_key integer NOT NULL REFERENCES warehouse_build.dim_date,
    payment_type character varying(50) NOT NULL,
    payment_installments integer,
    payment_value numeric(12,2) NOT NULL,
    UNIQUE (order_id,payment_sequential)
);
CREATE TABLE warehouse_build.fact_reviews (
    fact_review_key integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    review_id character varying(100) NOT NULL,
    order_id text NOT NULL,
    customer_key integer NOT NULL REFERENCES warehouse_build.dim_customers,
    review_date_key integer NOT NULL REFERENCES warehouse_build.dim_date,
    review_score integer NOT NULL,
    sentiment character varying(20) NOT NULL,
    review_comment_title text,
    review_comment_message text,
    review_creation_date timestamp without time zone NOT NULL,
    UNIQUE (review_id)
);
